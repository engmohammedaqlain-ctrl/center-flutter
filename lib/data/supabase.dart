import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'user_message.dart';

/// إعدادات الاتصال بـ Supabase — المقابل لـ `lib/supabase.ts`.
///
/// النسخة المكتبية تقرأ العنوان والمفتاح من `.env` مع إمكانية تجاوزهما من
/// localStorage. تثبيتهما في الكود هنا كان يمنع أي تغيير بعد البناء.
class SupabaseConfig {
  static const defaultUrl = 'https://tmybbunguiurisdcvrqo.supabase.co';
  static const defaultKey = 'sb_publishable_TowjoMRcd5BJtaUqmCs6Sw_IHhVd3Jj';

  static const urlSettingKey = 'supabase_custom_url';
  static const keySettingKey = 'supabase_custom_key';

  static String url = defaultUrl;
  static String key = defaultKey;

  static void applyOverrides(Map<String, String> settings) {
    final u = settings[urlSettingKey]?.trim();
    final k = settings[keySettingKey]?.trim();
    url = (u == null || u.isEmpty) ? defaultUrl : u;
    key = (k == null || k.isEmpty) ? defaultKey : k;
  }

  static bool get isCustom => url != defaultUrl || key != defaultKey;

  /// ترويسات الهوية وحدها — لدوال السيرفر وللمخزن.
  ///
  /// بلا `Prefer`: هي ترويسة PostgREST لا معنى لها هناك، وبوابة الدوال تسمح
  /// بـ `authorization, x-client-info, apikey, content-type` فقط. إرسالها كان
  /// يجعل المتصفح يمنع الطلب في الفحص المسبق فيبدو انقطاعَ إنترنت.
  static Map<String, String> get authHeaders => {
        'apikey': key,
        // توكن الجلسة إن وُجد: هو ما تقرأ منه سياسات RLS دورَ صاحبه ومنشأته.
        // المفتاح المنشور وحده يعني زائراً بلا صلاحيات على القاعدة المحمية.
        'Authorization': 'Bearer ${SupabaseAuth.accessToken ?? key}',
        'Content-Type': 'application/json',
      };

  /// ترويسات قراءة وكتابة الجداول — `Prefer` تختصر رد PostgREST.
  static Map<String, String> get headers => {
        ...authHeaders,
        'Prefer': 'return=minimal',
      };
}

/// مهلة صمت الشبكة: طلبٌ لا يصل منه ولا إليه بايت خلالها يُعدّ منقطعاً.
///
/// ليست مهلة كلية — صفحة كبيرة على شبكة بطيئة تكتمل ما دامت البايتات تتدفق،
/// والطلب المعلّق يسقط بـ `TimeoutException` بدل أن يحبس المزامنة دقائق.
const cloudIdleTimeout = Duration(seconds: 25);

/// طلب إلى السحابة بمهلة صمت [idle]: انتظار الردّ يتسع بحجم الجسم المرفوع
/// (5KB/ث على الأقل)، ثم كل فجوة بين دفعات الرد لا تتجاوز [idle]. انقضاؤها
/// يغلق الاتصال فعلاً، فلا يبقى طلبٌ معلّق يستهلك شبكة ضعيفة في الخلفية.
Future<http.Response> cloudRequest(
  String method,
  Uri url, {
  Map<String, String>? headers,
  String? body,
  Duration idle = cloudIdleTimeout,
}) async {
  final request = http.Request(method, url);
  if (headers != null) request.headers.addAll(headers);
  if (body != null) request.body = body;
  final client = http.Client();
  try {
    final upload = Duration(milliseconds: request.contentLength ~/ 5);
    final streamed = await client.send(request).timeout(idle + upload);
    final bytes = await http.ByteStream(streamed.stream.timeout(idle)).toBytes();
    return http.Response.bytes(
      bytes,
      streamed.statusCode,
      request: request,
      headers: streamed.headers,
      isRedirect: streamed.isRedirect,
      persistentConnection: streamed.persistentConnection,
      reasonPhrase: streamed.reasonPhrase,
    );
  } finally {
    client.close();
  }
}

/// فحص سريع لوصول السحابة قبل المزامنة التلقائية. أي ردّ من الخادم — ولو رفضاً —
/// يعني أن الشبكة تعمل؛ الانقطاع وحده يُرجع `false`. بلا الفحص كانت كل محاولة
/// رفع أو سحب تدور حتى تنتهي مهلتها، فيبقى مؤشر المزامنة يدور بلا نهاية.
Future<bool> probeCloud({Duration timeout = const Duration(seconds: 4)}) async {
  try {
    await http.head(Uri.parse('${SupabaseConfig.url}/auth/v1/health')).timeout(timeout);
    return true;
  } catch (_) {
    return false;
  }
}

/// جلسة الدخول السحابية — المقابل لـ `lib/auth.ts`.
///
/// كلمة المرور لا تصل الجهاز ولا تُقارن فيه: السحابة تتحقق منها وتُصدر توكناً
/// يحمل في `app_metadata` دورَ صاحبه ومنشأته، وسياسات RLS تحكم به الوصول.
abstract final class SupabaseAuth {
  /// يطابق `LOGIN_EMAIL_DOMAIN` في النسخة المكتبية ودوال السيرفر.
  static const emailDomain = 'login.center-system.app';

  static String? accessToken;
  static String? refreshToken;
  static DateTime? expiresAt;

  /// `app_metadata`: الدور والمنشأة وحساب البوابة.
  static Map<String, dynamic> claims = const {};

  /// يُستدعى بعد كل تغيّر في الجلسة لتُحفظ على القرص — يضبطه المتجر.
  ///
  /// السحابة تُدوّر توكن التجديد مع كل تجديد: بقاء الجديد في الذاكرة وحدها كان
  /// يعني أن الإقلاع التالي يستعيد توكناً مستهلكاً، فيفشل التجديد ويُرفض كل طلب
  /// بـ «JWT expired» — والحذف يبقى عالقاً في الطابور — حتى يُعاد تسجيل الدخول.
  static Future<void> Function()? onSessionChanged;

  /// يُستدعى حين ترفض السحابة توكن التجديد نفسه: الجلسة انتهت فعلاً ولا سبيل
  /// إلا الدخول من جديد. انقطاع الشبكة ليس رفضاً فلا يُستدعى له.
  static Future<void> Function()? onSessionInvalid;

  static bool get signedIn => (accessToken ?? '').isNotEmpty;

  static String get role => '${claims['role'] ?? ''}';

  static String get tenantId => '${claims['tenant_id'] ?? ''}';

  static bool get isDeveloper => role == 'developer';

  /// توكن المطور بعد التحقق منه في إعدادات المطور — للذاكرة وحدها، لا يحلّ محل جلسة
  /// المنشأة. به وحده يُحذف سجل الحركات من السحابة في المسح الشامل.
  static String? developerToken;

  /// توكن يملك صلاحية المطور الآن: جلسته إن دخل المنشأة من لوحته، وإلا ما تحقق به.
  static String? get developerAccess => isDeveloper ? accessToken : developerToken;

  /// اسم المستخدم يصير بريداً داخلياً ثابت الصيغة لا تُرسل إليه رسالة.
  static String emailFor(String username) => '${username.trim().toLowerCase()}@$emailDomain';

  /// أحرف إنجليزية صغيرة وأرقام و`. _ -`، والبادئات المحجوزة لحسابات البوابات.
  static bool isValidUsername(String username) {
    final u = username.trim().toLowerCase();
    return RegExp(r'^[a-z0-9._-]{3,32}$').hasMatch(u) && !RegExp(r'^(student|teacher|parent|staff)-').hasMatch(u);
  }

  static void clear() {
    accessToken = null;
    refreshToken = null;
    expiresAt = null;
    claims = const {};
  }

  static void restore({String? access, String? refresh, DateTime? expiry, Map<String, dynamic>? savedClaims}) {
    accessToken = (access ?? '').isEmpty ? null : access;
    refreshToken = (refresh ?? '').isEmpty ? null : refresh;
    expiresAt = expiry;
    claims = savedClaims ?? const {};
  }

  /// اعتماد جلسة أعادتها السحابة (دخول برمز لمرة واحدة مثلاً).
  static void applySession(Map<String, dynamic> body) => _apply(body);

  static void _apply(Map<String, dynamic> body) {
    accessToken = '${body['access_token'] ?? ''}'.isEmpty ? null : '${body['access_token']}';
    refreshToken = '${body['refresh_token'] ?? ''}'.isEmpty ? null : '${body['refresh_token']}';
    final seconds = (body['expires_in'] as num?)?.toInt() ?? 3600;
    expiresAt = DateTime.now().add(Duration(seconds: seconds));
    final user = body['user'];
    claims = user is Map && user['app_metadata'] is Map
        ? Map<String, dynamic>.from(user['app_metadata'] as Map)
        : const {};
    unawaited(onSessionChanged?.call());
  }

  /// تجديد التوكن قبل انتهائه بدقيقة، فلا يُرفض طلب في منتصف العمل.
  ///
  /// الجلسة المستعادة من القرص قد تصل بلا تاريخ انتهاء — من إصدار أقدم لم يحفظه
  /// أو من قراءة فاشلة — فكان الطلب يُرسل بتوكن منتهٍ وتردّ القاعدة
  /// «JWT expired». المجهولة تُجدَّد احتياطاً ما دام معها توكن تجديد.
  static Future<void> ensureFresh() async {
    if (!signedIn) return;
    final expiry = expiresAt;
    if (expiry == null) {
      await refreshSession();
      return;
    }
    if (DateTime.now().isBefore(expiry.subtract(const Duration(minutes: 1)))) return;
    await refreshSession();
  }

  /// هل رُفض الطلب لانتهاء التوكن؟ — `PGRST303` من PostgREST، و401 من GoTrue.
  static bool isExpiredResponse(int status, String body) {
    if (status != 401 && status != 403) {
      return body.contains('PGRST303') || body.toLowerCase().contains('jwt expired');
    }
    return true;
  }

  /// تجديد الجلسة ثم إعادة المحاولة مرة واحدة حين يُرفض الطلب لانتهاء التوكن.
  ///
  /// جلسةٌ انتهت أثناء العمل — الجهاز نائم أو الرفع طويل — كانت تُسقط العملية
  /// وتُبقيها في الطابور بخطأ خام، فيظن المستخدم أن الحذف لا يعمل.
  static Future<T> withRetryOnExpiry<T>(Future<T> Function() send, {required bool Function(T) expired}) async {
    final first = await send();
    if (!expired(first) || !await refreshSession()) return first;
    return send();
  }

  /// هل رفضت السحابة توكن التجديد نفسه؟ — `invalid_grant` وما في معناه.
  ///
  /// التمييز مقصود: خطأ شبكة أو عطل مؤقت في السيرفر لا يُنهي جلسة صالحة.
  static bool _rejectsRefreshToken(int status, String body) {
    if (status >= 500) return false;
    final raw = body.toLowerCase();
    return raw.contains('invalid_grant') ||
        raw.contains('refresh_token_not_found') ||
        raw.contains('invalid refresh token') ||
        raw.contains('already used');
  }

  static Future<bool> refreshSession() async {
    final token = refreshToken;
    if (token == null) {
      await onSessionInvalid?.call();
      return false;
    }
    try {
      // كل طلب مزامنة ينتظر التجديد قبله: تجديدٌ معلّق كان يحبسها كلها
      final res = await cloudRequest(
        'POST',
        Uri.parse('${SupabaseConfig.url}/auth/v1/token?grant_type=refresh_token'),
        headers: {'apikey': SupabaseConfig.key, 'Content-Type': 'application/json'},
        body: jsonEncode({'refresh_token': token}),
      );
      if (res.statusCode >= 400) {
        // لا يُخرج المستخدم إلا حين ترفض السحابة التوكن نفسه صراحةً؛ عطلٌ مؤقت
        // أو ردٌّ بلا سبب تُعاد المحاولة بعده والجلسة كما هي
        if (_rejectsRefreshToken(res.statusCode, res.body)) await onSessionInvalid?.call();
        return false;
      }
      _apply(Map<String, dynamic>.from(jsonDecode(res.body) as Map));
      return signedIn;
    } catch (_) {
      // انقطاع شبكة: الجلسة تبقى كما هي حتى يعود الاتصال
      return false;
    }
  }
}

/// نتيجة محاولة دخول: مطالبات التوكن أو رسالة خطأ جاهزة للعرض.
typedef SignInResult = ({Map<String, dynamic>? claims, String? error});

const _invalidCredentials = 'اسم المستخدم أو كلمة المرور غير صحيحة';
const _offlineMessage = 'هذه العملية تحتاج اتصالاً بالإنترنت';

/// علامة تُرفق بخطأ انقطاع الشبكة في ردّ [supabaseInvoke]، وبخطأ السيرفر المؤقت
/// (5xx، أو 408، أو 429 «محاولات كثيرة»).
///
/// تعذّرُ الوصول إلى السيرفر ليس رفضاً لبيانات الدخول: الأول يُعالَج بالعمل من
/// نسخة الجهاز، والثاني يُنهي الجلسة. تمييزهما بنصّ الرسالة هشّ، فيُرفع علماً.
/// الرفض الصريح وحده (401، 403…) يُنهي الجلسة ويحذف تسجيل إشعارات الجهاز.
const kOfflineFlag = 'offline';

/// دخول الإدارة أو المطور — المقابل لـ `signInWithUsername`.
Future<SignInResult> supabaseSignIn(String username, String password) async {
  if (!SupabaseAuth.isValidUsername(username) || password.isEmpty) {
    return (claims: null, error: _invalidCredentials);
  }
  try {
    final res = await http.post(
      Uri.parse('${SupabaseConfig.url}/auth/v1/token?grant_type=password'),
      headers: {'apikey': SupabaseConfig.key, 'Content-Type': 'application/json'},
      body: jsonEncode({'email': SupabaseAuth.emailFor(username), 'password': password}),
    );
    if (res.statusCode >= 400) {
      final body = res.body.toLowerCase();
      if (res.statusCode == 429 || body.contains('rate limit')) {
        return (claims: null, error: 'محاولات كثيرة، انتظر دقائق ثم أعد المحاولة');
      }
      return (claims: null, error: _invalidCredentials);
    }
    SupabaseAuth._apply(Map<String, dynamic>.from(jsonDecode(res.body) as Map));
    if (!SupabaseAuth.signedIn) return (claims: null, error: _invalidCredentials);
    return (claims: SupabaseAuth.claims, error: null);
  } catch (_) {
    return (claims: null, error: _offlineMessage);
  }
}

/// التحقق من كلمة مرور حساب مطور دون استبدال جلسة المنشأة الحالية —
/// المقابل لـ `verifyDeveloper` / `checkPassword` على الويب.
Future<SignInResult> supabaseVerifyDeveloper(String username, String password) async {
  if (!SupabaseAuth.isValidUsername(username) || password.isEmpty) {
    return (claims: null, error: _invalidCredentials);
  }
  try {
    final res = await http.post(
      Uri.parse('${SupabaseConfig.url}/auth/v1/token?grant_type=password'),
      headers: {'apikey': SupabaseConfig.key, 'Content-Type': 'application/json'},
      body: jsonEncode({'email': SupabaseAuth.emailFor(username), 'password': password}),
    );
    if (res.statusCode >= 400) {
      final body = res.body.toLowerCase();
      if (res.statusCode == 429 || body.contains('rate limit')) {
        return (claims: null, error: 'محاولات كثيرة، انتظر دقائق ثم أعد المحاولة');
      }
      return (claims: null, error: _invalidCredentials);
    }
    final decoded = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    final user = decoded['user'];
    final meta = user is Map ? user['app_metadata'] : null;
    final claims = meta is Map ? Map<String, dynamic>.from(meta) : <String, dynamic>{};
    if ('${claims['role'] ?? ''}' != 'developer') {
      return (claims: null, error: 'هذا الحساب ليس حساب مطور');
    }
    // لا تُطبَّق الجلسة: جلسة المنشأة على الجهاز تبقى كما هي
    final token = '${decoded['access_token'] ?? ''}';
    SupabaseAuth.developerToken = token.isEmpty ? null : token;
    return (claims: claims, error: null);
  } catch (_) {
    return (claims: null, error: _offlineMessage);
  }
}

/// استدعاء دالة سيرفر (Edge Function) — `supabase.functions.invoke`.
///
/// يعيد جسم الرد، ويضع رسالة الخطأ التي تعيدها الدالة نفسها في `error` —
/// «رقم الهوية أو كلمة المرور غير صحيحة» لا «HTTP 401».
/// [anonymous] للدوال التي تُستدعى قبل تسجيل الدخول — دخول البوابات مثلاً.
/// إرسال توكن إدارة قديم معها يجعل بوابة الدوال ترفض الطلب قبل أن يصل الدالة.
Future<Map<String, dynamic>> supabaseInvoke(
  String function,
  Map<String, dynamic> body, {
  bool anonymous = false,
}) async {
  if (!anonymous) await SupabaseAuth.ensureFresh();
  try {
    final res = await http.post(
      Uri.parse('${SupabaseConfig.url}/functions/v1/$function'),
      headers: anonymous
          ? {
              'apikey': SupabaseConfig.key,
              'Authorization': 'Bearer ${SupabaseConfig.key}',
              'Content-Type': 'application/json',
            }
          : SupabaseConfig.authHeaders,
      body: jsonEncode(body),
    );
    final decoded = res.body.isEmpty ? null : _tryJson(res.body);
    final data = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
    if (res.statusCode >= 400 && data['error'] == null) {
      // السبب الحقيقي يُعرض: «تعذّر الاتصال» كان يُقال حتى لخطأ صريح من السيرفر
      final detail = data['message'] ?? data['msg'] ?? (res.body.length <= 120 ? res.body.trim() : '');
      data['error'] = 'تعذّر تنفيذ الطلب (${res.statusCode})${detail == '' ? '' : ': $detail'}';
    }
    final code = res.statusCode;
    if (code >= 500 || code == 408 || code == 429) data[kOfflineFlag] = true;
    // بوابة الدوال ترفض بـ401/403 قبل أن تصل الطلب إلى الدالة (مفتاح أو توكن عابر، أو إعادة تشغيل للتطبيق):
    // ليس رفضاً لهوية المستخدم، فلا تُتلف به جلسة محفوظة ولا حساب محفوظ. الرفض الحقيقي يأتي 200 بلا رمز دخول.
    if (anonymous && (code == 401 || code == 403)) data[kOfflineFlag] = true;
    return data;
  } on http.ClientException {
    return {'error': _offlineMessage, kOfflineFlag: true};
  } catch (e) {
    // السبب يُعرض كما هو بدل نسبته إلى الإنترنت، لكنه يبقى «بلا ردّ من السيرفر»:
    // لم يرفض أحدٌ بيانات الدخول، فلا تُتلف جلسة محفوظة لأجله
    return {'error': 'تعذّر تنفيذ الطلب: $e', kOfflineFlag: true};
  }
}

/// فكّ JSON بلا رمي: بوابة الدوال قد تردّ نصاً أو HTML عند الأعطال.
Object? _tryJson(String body) {
  try {
    return jsonDecode(body);
  } catch (_) {
    return null;
  }
}

/// استبدال رمز الدخول لمرة واحدة بجلسة — `supabase.auth.verifyOtp`.
Future<bool> supabaseVerifyTokenHash(String tokenHash) async {
  try {
    final res = await http.post(
      Uri.parse('${SupabaseConfig.url}/auth/v1/verify'),
      headers: {'apikey': SupabaseConfig.key, 'Content-Type': 'application/json'},
      body: jsonEncode({'type': 'email', 'token_hash': tokenHash}),
    );
    if (res.statusCode >= 400) return false;
    SupabaseAuth.applySession(Map<String, dynamic>.from(jsonDecode(res.body) as Map));
    return SupabaseAuth.signedIn;
  } catch (_) {
    return false;
  }
}

/// إنهاء الجلسة على هذا الجهاز. تعذّر إبلاغ السحابة لا يمنع محو التوكن محلياً.
Future<void> supabaseSignOut() async {
  final token = SupabaseAuth.accessToken;
  SupabaseAuth.clear();
  if (token == null) return;
  try {
    await http.post(
      Uri.parse('${SupabaseConfig.url}/auth/v1/logout?scope=local'),
      headers: {'apikey': SupabaseConfig.key, 'Authorization': 'Bearer $token'},
    );
  } catch (_) {
    // دون اتصال: التوكن مُحي محلياً على أي حال
  }
}

/// استدعاء دالة في القاعدة — `supabase.rpc`. يعيد `null` عند الفشل.
Future<dynamic> supabaseRpc(String function, Map<String, dynamic> args) async {
  await SupabaseAuth.ensureFresh();
  try {
    final res = await http.post(
      Uri.parse('${SupabaseConfig.url}/rest/v1/rpc/$function'),
      headers: {...SupabaseConfig.headers, 'Prefer': 'return=representation'},
      body: jsonEncode(args),
    );
    if (res.statusCode >= 400) return null;
    return res.body.isEmpty ? null : jsonDecode(res.body);
  } catch (_) {
    return null;
  }
}

/// كـ [supabaseRpc] لكن الفشل يُرمى بجسم الرد بدل `null`، فلا يلتبس بجواب الدالة.
Future<dynamic> supabaseRpcOrThrow(String function, Map<String, dynamic> args) async {
  await SupabaseAuth.ensureFresh();
  final res = await http.post(
    Uri.parse('${SupabaseConfig.url}/rest/v1/rpc/$function'),
    headers: SupabaseConfig.headers,
    body: jsonEncode(args),
  );
  if (res.statusCode >= 400) throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  return res.body.isEmpty ? null : jsonDecode(res.body);
}

/// كـ [supabaseRpcOrThrow] بتوكن بعينه — لوحات المطور بجلسة تحقّقه. الرفض يُرمى.
Future<dynamic> supabaseRpcAs(String function, Map<String, dynamic> args, {required String token}) async {
  final res = await http.post(
    Uri.parse('${SupabaseConfig.url}/rest/v1/rpc/$function'),
    headers: {...SupabaseConfig.headers, 'Authorization': 'Bearer $token'},
    body: jsonEncode(args),
  );
  if (res.statusCode >= 400) throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  return res.body.isEmpty ? null : jsonDecode(res.body);
}

/// كـ [supabaseRpc] لكن يعيد سبب الفشل، أو `null` عند النجاح.
///
/// دالةٌ لا تُرجع شيئاً (`VOID`) يلتبس نجاحها بفشلها حين يكون `null` جواب
/// الحالتين — `set_admin_password` مثلاً.
Future<String?> supabaseRpcError(String function, Map<String, dynamic> args) async {
  await SupabaseAuth.ensureFresh();
  try {
    final res = await http.post(
      Uri.parse('${SupabaseConfig.url}/rest/v1/rpc/$function'),
      headers: SupabaseConfig.headers,
      body: jsonEncode(args),
    );
    if (res.statusCode < 400) return null;
    return describeCloudError(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  } on http.ClientException catch (_) {
    return userMessage(_offlineMessage);
  }
}

/// سبب رفض السحابة بكلام يُقرأ، من جسم رد PostgREST أو من استثناء يحمله.
String describeCloudError(Object error) => userMessage(error, 'تعذّر الحفظ في السحابة');

/// استعلام `select` عام على أي جدول.
Future<List<Map<String, dynamic>>?> supabaseSelect(
  String table, {
  Map<String, String> filters = const {},
  String columns = '*',
  String? order,
  int? limit,
  int? offset,
  Map<String, String> extraHeaders = const {},
}) async {
  await SupabaseAuth.ensureFresh();
  final params = <String, String>{'select': columns, ...filters};
  if (order != null) params['order'] = order;
  if (limit != null) params['limit'] = '$limit';
  if (offset != null) params['offset'] = '$offset';
  final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/$table').replace(queryParameters: params);
  try {
    final res = await cloudRequest('GET', uri, headers: {...SupabaseConfig.headers, ...extraHeaders});
    if (res.statusCode >= 400) return null;
    final data = jsonDecode(res.body);
    if (data is! List) return [];
    return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  } catch (_) {
    return null;
  }
}

/// حد Supabase للرد الواحد: ما بعده يُقطع بلا أي خطأ.
const cloudPageSize = 1000;

/// كل صفوف استعلام صفحةً صفحة بترتيب ثابت ([order]، حتى لا تُسقط الصفحات صفاً).
///
/// [supabaseSelect] وحده يقف عند 1000 صف بصمت: طلاب مراحل معلم يدرّس الخامس حتى الحادي
/// عشر هم المدرسة كلها، فكانت تُقطع ويظهر بعض شعبه بلا طلاب (المستر، 11/2026).
/// `null` عند فشل أي صفحة، فلا تُعرض نتيجة ناقصة كأنها كاملة.
Future<List<Map<String, dynamic>>?> supabaseSelectAll(
  String table, {
  Map<String, String> filters = const {},
  String columns = '*',
  String order = 'id',
}) async {
  final all = <Map<String, dynamic>>[];
  for (var offset = 0;; offset += cloudPageSize) {
    final page = await supabaseSelect(
      table,
      filters: filters,
      columns: columns,
      order: order,
      limit: cloudPageSize,
      offset: offset,
    );
    if (page == null) return null;
    all.addAll(page);
    if (page.length < cloudPageSize) return all;
  }
}

/// دالة تُرجع صفوفاً، كلها صفحةً صفحة كـ [supabaseSelectAll]. المعاملات في جسم POST
/// فلا حد لطولها. `null` عند فشل أي صفحة.
Future<List<Map<String, dynamic>>?> supabaseRpcAll(
  String function,
  Map<String, dynamic> args, {
  String order = 'id',
}) async {
  await SupabaseAuth.ensureFresh();
  final all = <Map<String, dynamic>>[];
  for (var offset = 0;; offset += cloudPageSize) {
    final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/rpc/$function').replace(
      queryParameters: {'order': order, 'limit': '$cloudPageSize', 'offset': '$offset'},
    );
    try {
      final res = await cloudRequest('POST', uri, headers: SupabaseConfig.authHeaders, body: jsonEncode(args));
      if (res.statusCode >= 400) return null;
      final data = jsonDecode(res.body);
      if (data is! List) return null;
      final page = data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      all.addAll(page);
      if (page.length < cloudPageSize) return all;
    } catch (_) {
      return null;
    }
  }
}

/// إدراج أو تحديث صفوف. [onConflict] يحدّد عمود التصالح حين يختلف المفتاح
/// الطبيعي عن `id` — مثل `attendance` وقيده على (الجلسة، الطالب).
Future<void> supabaseUpsert(
  String table,
  List<Map<String, dynamic>> rows, {
  String onConflict = 'id',
}) async {
  await SupabaseAuth.ensureFresh();
  final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/$table').replace(
    queryParameters: {'on_conflict': onConflict},
  );
  // دمجٌ بالمفتاح: إعادته بعد مهلةٍ وصل طلبها لا تكرّر صفاً
  final res = await cloudRequest(
    'POST',
    uri,
    headers: {
      ...SupabaseConfig.headers,
      'Prefer': 'resolution=merge-duplicates,return=minimal',
    },
    body: jsonEncode(rows),
  );
  if (res.statusCode >= 400) {
    throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  }
}

Future<void> supabaseDelete(String table, Map<String, String> filters) async {
  final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/$table').replace(queryParameters: filters);
  final res = await cloudRequest('DELETE', uri, headers: SupabaseConfig.headers);
  if (res.statusCode >= 400) {
    throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  }
}

/// تعديل حقول بعينها في الصفوف المطابقة — `update().eq()` في النسخة المكتبية.
Future<void> supabaseUpdate(String table, Map<String, String> filters, Map<String, dynamic> patch) async {
  await SupabaseAuth.ensureFresh();
  final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/$table').replace(queryParameters: filters);
  final res = await cloudRequest('PATCH', uri, headers: SupabaseConfig.headers, body: jsonEncode(patch));
  if (res.statusCode >= 400) {
    throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  }
}

/// إدراج صفوف جديدة بلا دمج — لمن يملك صلاحية الإضافة وحدها (ولي الأمر يرسل
/// طلب دفع ولا يعدّله)، فالدمج يحتاج صلاحية التعديل أيضاً.
Future<void> supabaseInsert(String table, List<Map<String, dynamic>> rows) async {
  await SupabaseAuth.ensureFresh();
  final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/$table');
  final res = await http.post(uri, headers: SupabaseConfig.headers, body: jsonEncode(rows));
  if (res.statusCode >= 400) {
    throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  }
}

/// حذف الصفوف المطابقة بتوكن بعينه — المسح الشامل بصلاحية المطور. الرفض يُرمى.
Future<void> supabaseDeleteAs(String table, Map<String, String> filters, {String? token}) async {
  if (token == null) await SupabaseAuth.ensureFresh();
  final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/$table').replace(queryParameters: filters);
  final headers = {...SupabaseConfig.headers, if (token != null) 'Authorization': 'Bearer $token'};
  final res = await http.delete(uri, headers: headers);
  if (res.statusCode >= 400) {
    throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  }
}

/// كـ [supabaseUpdate] لكنه يعيد عدد الصفوف التي مسّها التعديل فعلاً.
///
/// الصلاحيات (RLS) لا ترفض التعديل بخطأ بل تتجاهل الصف بصمت: صفر صفوف يعني أن
/// شيئاً لم يُحفظ — `.select('id')` ثم `assertTouched` في الويب.
Future<int> supabaseUpdateTouched(String table, Map<String, String> filters, Map<String, dynamic> patch) async {
  await SupabaseAuth.ensureFresh();
  final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/$table').replace(queryParameters: {...filters, 'select': 'id'});
  final res = await http.patch(
    uri,
    headers: {...SupabaseConfig.authHeaders, 'Prefer': 'return=representation'},
    body: jsonEncode(patch),
  );
  if (res.statusCode >= 400) {
    throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  }
  return _rowCount(res.body);
}

/// كـ [supabaseDelete] لكنه يعيد عدد الصفوف المحذوفة فعلاً.
Future<int> supabaseDeleteTouched(String table, Map<String, String> filters) async {
  await SupabaseAuth.ensureFresh();
  final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/$table').replace(queryParameters: {...filters, 'select': 'id'});
  final res = await http.delete(uri, headers: {...SupabaseConfig.authHeaders, 'Prefer': 'return=representation'});
  if (res.statusCode >= 400) {
    throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  }
  return _rowCount(res.body);
}

int _rowCount(String body) {
  if (body.trim().isEmpty) return 0;
  final decoded = jsonDecode(body);
  return decoded is List ? decoded.length : 0;
}

// ── التخزين السحابي (Supabase Storage) ─────────────────────────────────────

/// الرابط العام لملف في حاوية عامة — `getPublicUrl`.
String storagePublicUrl(String bucket, String path) =>
    '${SupabaseConfig.url}/storage/v1/object/public/$bucket/$path';

/// رابط موقّت لملف في حاوية خاصة — `createSignedUrl`.
///
/// يُعيد `null` عند تعذّر التوقيع: رابط غير موقّع لن يفتح على أي حال، وحاوية
/// المواد الدراسية صارت خاصة فلا يقرأها إلا منتسبو المنشأة بجلساتهم.
Future<String?> storageSignedUrl(String bucket, String path, {int expiresIn = 3600}) async {
  await SupabaseAuth.ensureFresh();
  try {
    final uri = Uri.parse('${SupabaseConfig.url}/storage/v1/object/sign/$bucket/$path');
    final res = await http.post(uri, headers: SupabaseConfig.authHeaders, body: jsonEncode({'expiresIn': expiresIn}));
    if (res.statusCode >= 400) return null;
    final data = _tryJson(res.body);
    final signed = data is Map ? '${data['signedURL'] ?? data['signedUrl'] ?? ''}' : '';
    if (signed.isEmpty) return null;
    // الردّ مسار نسبي يبدأ بـ `/object/sign/...`
    return '${SupabaseConfig.url}/storage/v1${signed.startsWith('/') ? signed : '/$signed'}';
  } catch (_) {
    return null;
  }
}

/// امتداد الملف من نوعه — مطابق لـ `extensionForMime`.
String storageExtensionForMime(String mime) => switch (mime.trim().toLowerCase()) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      'application/pdf' => 'pdf',
      _ => 'jpg',
    };

/// فكّ `data:<نوع>;base64,<بيانات>` إلى بايتات ونوع، أو `null` لغير ذلك.
({List<int> bytes, String mime})? decodeDataUrl(String value) {
  if (!value.startsWith('data:')) return null;
  final comma = value.indexOf(',');
  if (comma < 0) return null;
  final header = value.substring(5, comma);
  if (!header.contains('base64')) return null;
  final mime = header.split(';').first.trim();
  try {
    return (bytes: base64Decode(value.substring(comma + 1)), mime: mime.isEmpty ? 'image/jpeg' : mime);
  } catch (_) {
    return null;
  }
}

/// تنزيل ملف من حاوية خاصة — `storage.download`. يُعيد `null` عند التعذّر.
Future<({List<int> bytes, String mime})?> storageDownload(String bucket, String path) async {
  await SupabaseAuth.ensureFresh();
  try {
    final uri = Uri.parse('${SupabaseConfig.url}/storage/v1/object/$bucket/$path');
    final res = await http.get(uri, headers: SupabaseConfig.authHeaders);
    if (res.statusCode >= 400) return null;
    return (bytes: res.bodyBytes, mime: res.headers['content-type'] ?? 'image/jpeg');
  } catch (_) {
    return null;
  }
}

/// رفع ملف إلى حاوية. يُعيد الرابط العام، ويرمي عند الرفض.
Future<String> storageUpload(
  String bucket,
  String path,
  List<int> bytes,
  String contentType, {
  bool upsert = false,
}) async {
  // الحاويات صارت خاصة وسياسات الكتابة فيها `TO authenticated`: المفتاح المنشور
  // وحده يُرفض، فيمرّ الرفع بتوكن صاحب الجلسة
  await SupabaseAuth.ensureFresh();
  final uri = Uri.parse('${SupabaseConfig.url}/storage/v1/object/$bucket/$path');
  final res = await http.post(
    uri,
    headers: {
      'apikey': SupabaseConfig.key,
      'Authorization': 'Bearer ${SupabaseAuth.accessToken ?? SupabaseConfig.key}',
      'Content-Type': contentType,
      // سنة كاملة: الملف لا يتغيّر بعد رفعه، اسمه فريد بالوقت
      'cache-control': 'max-age=31536000',
      // ملف الطالب يُستبدل بنسخته الجديدة، وملف المادة اسمه فريد فلا يُدهس
      'x-upsert': '$upsert',
    },
    body: bytes,
  );
  if (res.statusCode >= 400) {
    throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  }
  return storagePublicUrl(bucket, path);
}

/// محتوى مجلد في حاوية — `storage.list`. المجلد الفرعي بلا `id`.
Future<List<({String name, bool isFolder})>> storageList(String bucket, String prefix, {String? token}) async {
  if (token == null) await SupabaseAuth.ensureFresh();
  final headers = {...SupabaseConfig.authHeaders, if (token != null) 'Authorization': 'Bearer $token'};
  final res = await http.post(
    Uri.parse('${SupabaseConfig.url}/storage/v1/object/list/$bucket'),
    headers: headers,
    body: jsonEncode({'prefix': prefix, 'limit': 1000, 'offset': 0}),
  );
  if (res.statusCode >= 400) {
    throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
  }
  final decoded = jsonDecode(res.body);
  return [
    if (decoded is List)
      for (final e in decoded)
        if (e is Map && '${e['name'] ?? ''}'.isNotEmpty) (name: '${e['name']}', isFolder: e['id'] == null),
  ];
}

/// حذف ملفات من حاوية. الفشل لا يوقف حذف السجل نفسه، فيُبتلع.
Future<void> storageRemove(String bucket, List<String> paths, {String? token}) async {
  if (paths.isEmpty) return;
  try {
    final uri = Uri.parse('${SupabaseConfig.url}/storage/v1/object/$bucket');
    final headers = {...SupabaseConfig.authHeaders, if (token != null) 'Authorization': 'Bearer $token'};
    await http.delete(uri, headers: headers, body: jsonEncode({'prefixes': paths}));
  } catch (_) {
    // ملف يتيم في التخزين أهون من سجل لا يُحذف
  }
}
