package com.center.center_mobile

import android.annotation.SuppressLint
import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.webkit.JavascriptInterface
import android.webkit.RenderProcessGoneDetail
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.Toast
import android.window.OnBackInvokedDispatcher
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.webkit.WebViewAssetLoader
import androidx.webkit.WebViewCompat

/**
 * المختبر الافتراضي: موقعٌ مبنيّ داخل التطبيق (`assets/lab` — انظر `Docs/lab.md`) يُعرض
 * بملء الشاشة وبالعرض، وبلا شبكة إطلاقاً.
 *
 * شاشةٌ أصلية لا WebView داخل Flutter: التجارب رسمٌ متحرك، ودمجه بواجهة Flutter يبطئ الاثنين.
 * وفي عملية منفصلة (`:lab` في البيان): انهيار المختبر لا يُسقط التطبيق، وذاكرته تعود كلها
 * للجهاز بعد الخروج.
 */
class LabActivity : Activity() {

    private var web: WebView? = null

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        alive++
        mainHandler.removeCallbacksAndMessages(null)
        goFullscreen()

        val view = try {
            separateWebData()
            WebView(this)
        } catch (e: Exception) {
            // مكوّن WebView معطّل أو يُحدَّث الآن من المتجر
            Toast.makeText(this, "تعذّر فتح المختبر", Toast.LENGTH_SHORT).show()
            finish()
            return
        }
        web = view

        val root = FrameLayout(this)
        root.setBackgroundColor(BACKGROUND)
        view.setBackgroundColor(BACKGROUND)
        view.overScrollMode = View.OVER_SCROLL_NEVER
        root.addView(view, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        // لوحة المفاتيح (محادثة بنفوش) تضيّق المختبر بدل أن تغطيه
        ViewCompat.setOnApplyWindowInsetsListener(root) { v, insets ->
            v.setPadding(0, 0, 0, insets.getInsets(WindowInsetsCompat.Type.ime()).bottom)
            insets
        }
        setContentView(root)

        view.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            mediaPlaybackRequiresUserGesture = false
            allowFileAccess = false
            allowContentAccess = false
            // «خط كبير» في إعدادات الجوال يخرّب تخطيط التجارب
            textZoom = 100
        }
        view.addJavascriptInterface(Bridge(), "NoonLab")
        view.webViewClient = Client(this)
        if ((applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0) WebView.setWebContentsDebuggingEnabled(true)

        registerBack()
        val url = Uri.parse(HOME).buildUpon()
            .appendQueryParameter("student", intent.getStringExtra(EXTRA_STUDENT) ?: "")
            .appendQueryParameter("name", intent.getStringExtra(EXTRA_NAME) ?: "")
            .build()
        view.loadUrl(url.toString())
    }

    // ── الشاشة ────────────────────────────────────────────────────────────────

    private fun goFullscreen() {
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
        WindowCompat.setDecorFitsSystemWindows(window, false)
        hideBars()
    }

    private fun hideBars() {
        WindowInsetsControllerCompat(window, window.decorView).apply {
            systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            hide(WindowInsetsCompat.Type.systemBars())
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) hideBars()
    }

    override fun onPause() {
        // يوقف الصوت والرسم معاً
        web?.onPause()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        web?.onResume()
    }

    override fun onDestroy() {
        closeWeb()
        super.onDestroy()
        alive--
        // إنهاء العملية يعيد ذاكرتها كلها. بعد ثانيتين: ليكتمل حفظ ذاكرة بنفوش على القرص،
        // ولا يُنهى مختبرٌ أُعيد فتحه في الأثناء.
        if (isFinishing && runsAlone()) {
            mainHandler.postDelayed({ if (alive <= 0) Process.killProcess(Process.myPid()) }, 2000)
        }
    }

    private fun closeWeb() {
        val view = web ?: return
        web = null
        (view.parent as? ViewGroup)?.removeView(view)
        view.destroy()
    }

    // ── الرجوع: يغلق نافذة مفتوحة، ثم من التجربة إلى القائمة، ومنها إلى التطبيق ────

    private fun registerBack() {
        // أندرويد 16 لا يستدعي onBackPressed
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            onBackInvokedDispatcher.registerOnBackInvokedCallback(OnBackInvokedDispatcher.PRIORITY_DEFAULT) { goBack() }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() = goBack()

    /** المختبر يغلق ما فُتح فيه أو يعود لقائمته (`labBack` في src/noon.js)؛ فإن لم يبقَ شيء خرجنا. */
    private fun goBack() {
        val view = web ?: return finish()
        var answered = false
        view.evaluateJavascript("window.labBack ? labBack() : false") { handled ->
            if (!answered && handled != "true") finish()
            answered = true
        }
        // صفحة علقت: الرجوع لا يجوز أن يتعطّل معها
        view.postDelayed({
            if (!answered) {
                answered = true
                finish()
            }
        }, 1500)
    }

    /** ما يستدعيه المختبر من JavaScript: زر «رجوع لنون» وحده. */
    private inner class Bridge {
        @JavascriptInterface
        fun exit() = runOnUiThread { finish() }
    }

    private class Client(private val lab: LabActivity) : WebViewClient() {
        private val loader = WebViewAssetLoader.Builder()
            .addPathHandler("/assets/", WebViewAssetLoader.AssetsPathHandler(lab))
            .build()

        // يُستدعى على خيط الشبكة: ملفات المختبر من التطبيق، وما سواها مرفوض
        override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? {
            val url = request.url
            if (url.scheme != "https" && url.scheme != "http") return null
            val file = if (url.path.orEmpty().startsWith(ROOT)) loader.shouldInterceptRequest(url) else null
            return file ?: WebResourceResponse("text/plain", "utf-8", 404, "Not Found", emptyMap(), "".byteInputStream())
        }

        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean =
            request.url.host != HOST || !request.url.path.orEmpty().startsWith(ROOT)

        // ضاقت ذاكرة الجوال فأغلق النظام الصفحة: نخرج بهدوء بدل أن ينهار
        override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
            lab.closeWeb()
            lab.finish()
            return true
        }
    }

    companion object {
        private const val EXTRA_STUDENT = "student"
        private const val EXTRA_NAME = "name"
        private const val HOST = WebViewAssetLoader.DEFAULT_DOMAIN
        private const val ROOT = "/assets/lab/"
        private const val HOME = "https://$HOST${ROOT}index.html"
        private val BACKGROUND = Color.parseColor("#FAF6EE")

        private val mainHandler = Handler(Looper.getMainLooper())
        private var alive = 0

        /** يفتح المختبر؛ `false` إن لم يكن على الجوال مكوّن WebView. */
        fun open(context: Context, student: String, name: String): Boolean {
            if (WebViewCompat.getCurrentWebViewPackage(context) == null) return false
            context.startActivity(
                Intent(context, LabActivity::class.java)
                    .putExtra(EXTRA_STUDENT, student)
                    .putExtra(EXTRA_NAME, name),
            )
            return true
        }

        private fun processName(): String =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) Application.getProcessName() else ""

        /** قبل أندرويد 9 لا يُعرف اسم العملية: لا تُنهى، والنظام يستردّها حين يحتاج. */
        private fun runsAlone() = processName().endsWith(":lab")

        /** أندرويد 9+ يمنع عمليتين من مجلد WebView واحد: لعملية المختبر مجلدها. */
        private fun separateWebData() {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P || !runsAlone()) return
            try {
                WebView.setDataDirectorySuffix("lab")
            } catch (_: IllegalStateException) {
                // ضُبط من فتحة سابقة في العملية نفسها
            }
        }
    }
}
