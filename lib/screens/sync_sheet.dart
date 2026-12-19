import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_update.dart';
import '../data/permissions.dart';
import '../data/store.dart';
import '../data/sync.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_count.dart';
import '../widgets/widgets.dart';
import 'app_update_sheet.dart';
import 'evaluations_screen.dart';
import 'moodle_admin_screen.dart';

const _sheetBg = Colors.white;
const _sheetPanel = Colors.white;

/// غلاف موحّد للأوراق السفلية — خلفية بيضاء وحدود خفيفة ومقبض سحب.
Future<T?> _lightSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    isScrollControlled: true,
    builder: (ctx) => Container(
      decoration: BoxDecoration(
        color: _sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Corner.sheet)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.85),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 46,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: AppColors.lineStrong,
                    borderRadius: BorderRadius.all(Radius.circular(2)),
                  ),
                ),
                Flexible(child: builder(ctx)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// القائمة السريعة — مطابقة لـ Action Bottom Sheet في `MobileHeader`:
/// هوية الجهاز، ثم المزامنة السحابية، ثم تسجيل الخروج.
Future<void> showActionSheet(BuildContext context, AppStore store) {
  return _lightSheet(context, (ctx) {
    final updates = AppUpdater.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([store, updates]),
      builder: (ctx, _) {
        final me = store.deviceUser;
        // الجهاز بلا هوية مثبَّتة يعمل بصلاحية المدير
        final isAdmin = me == null || normalizeRole(me.role) == 'admin';
        final name = me?.name ?? 'جهاز الإدارة';
        final updateReady = updates.action != UpdateAction.none && updates.release != null;

        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // هوية المنشأة والجهاز
              Row(
                children: [
                  InstitutionBadge(logo: store.institutionLogo, size: 42, radius: 12, onDark: false),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          store.institutionName.isEmpty ? appName : store.institutionName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppColors.heading, fontWeight: FontWeight.w600, fontSize: 12.5),
                        ),
                        const SizedBox(height: 5),
                        _identityChip(isAdmin: isAdmin, name: name),
                      ],
                    ),
                  ),
                  PressableScale(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(Corner.box),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Icon(Icons.close, size: 16, color: AppColors.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(color: AppColors.line, height: 1),
              const SizedBox(height: 14),

              _syncPanel(ctx, store),
              const SizedBox(height: 12),

              // الدرجات والتقييمات: قسم قائم بذاته في سطح المكتب، وشريط الهاتف
              // السفلي خمسة أقسام ثابتة كما في MobileBottomNav، فمدخله هنا.
              if (store.features.enableEvaluations && store.can('evaluations')) ...[
                _menuTile(
                  icon: Icons.workspace_premium_outlined,
                  iconColor: AppColors.accent,
                  label: 'العلامات',
                  trailing: 'فتح',
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const EvaluationsScreen()),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
              if (store.can('moodle')) ...[
                _menuTile(
                  icon: Icons.menu_book_outlined,
                  iconColor: AppColors.amber,
                  label: 'المودل',
                  trailing: 'فتح',
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MoodleAdminScreen()),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
              // لكل الأدوار: التحديث يخص الجهاز لا صلاحية المستخدم
              if (updates.supported) ...[
                _menuTile(
                  icon: Icons.system_update_outlined,
                  iconColor: updateReady ? AppColors.success : AppColors.info,
                  label: 'تحديثات التطبيق',
                  trailing: updateReady
                      ? 'متاح ${updates.release!.versionName}'
                      : switch (updates.patchPhase) {
                          PatchPhase.downloading => 'جارِ تحميل تحديث',
                          PatchPhase.ready => 'تحديث جاهز',
                          PatchPhase.none => updates.installedName.isEmpty ? null : 'الإصدار ${updates.installedName}',
                        },
                  trailingColor: updateReady || updates.patchPhase != PatchPhase.none ? AppColors.success : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    unawaited(showUpdateSheet(context));
                  },
                ),
                const SizedBox(height: 8),
              ],
              _menuTile(
                icon: Icons.logout,
                iconColor: AppColors.danger,
                label: 'تسجيل الخروج من النظام',
                danger: true,
                onTap: () async {
                  Navigator.pop(ctx);
                  await adminLogout(context, store);
                },
              ),
            ],
          ),
        );
      },
    );
  });
}

Widget _identityChip({required bool isAdmin, required String name}) {
  final fg = isAdmin ? const Color(0xFF6B21A8) : const Color(0xFF166534);
  final bg = isAdmin ? const Color(0xFFF3E8FF) : AppColors.successSoft;
  final border = isAdmin ? const Color(0xFFE9D5FF) : AppColors.successBorder;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(Corner.box),
      border: Border.all(color: border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(isAdmin ? Icons.verified_user : Icons.check_circle, size: 11, color: fg),
        const SizedBox(width: 4),
        Text(name, style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

Widget _syncPanel(BuildContext ctx, AppStore store) {
  return Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: _sheetPanel,
      borderRadius: BorderRadius.circular(Corner.box),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.cloud_outlined, size: 15, color: AppColors.accent),
            const SizedBox(width: 6),
            Text(
              'المزامنة السحابية المباشرة',
              style: TextStyle(
                color: AppColors.heading,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (store.realtimeConnected)
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(color: Color(0xFF34D399), shape: BoxShape.circle),
              ),
          ],
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: _syncButton(
                ctx,
                store,
                push: true,
                count: store.pendingPush,
                color: AppColors.amber,
                icon: Icons.arrow_upward,
                label: 'رفع',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _syncButton(
                ctx,
                store,
                push: false,
                count: store.pendingPull,
                color: AppColors.accent,
                icon: Icons.arrow_downward,
                label: 'سحب',
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _syncButton(
  BuildContext ctx,
  AppStore store, {
  required bool push,
  required int count,
  required Color color,
  required IconData icon,
  required String label,
}) {
  final on = count > 0;
  const idle = AppColors.muted;
  return PressableScale(
    onTap: store.sync.isSyncing
        ? null
        : () {
            Navigator.pop(ctx);
            openSyncSheet(ctx, store, push: push);
          },
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? color : Colors.white,
        borderRadius: BorderRadius.circular(Corner.box),
        border: Border.all(color: on ? color : AppColors.line),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: on ? Colors.white : idle),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: on ? Colors.white : idle,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          AnimatedCount(
            count,
            style: TextStyle(
              color: on ? Colors.white : idle,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _menuTile({
  required IconData icon,
  required Color iconColor,
  required String label,
  String? trailing,
  Color? trailingColor,
  bool danger = false,
  VoidCallback? onTap,
}) {
  return PressableScale(
    scale: 0.98,
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: danger ? const Color(0xFFFEF2F2) : Colors.white,
        borderRadius: BorderRadius.circular(Corner.box),
        border: Border.all(
          color: danger ? AppColors.dangerBorder : AppColors.line,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(Corner.box),
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: danger ? AppColors.danger : AppColors.heading,
                fontSize: 12,
                fontWeight: danger ? FontWeight.w600 : FontWeight.w600,
              ),
            ),
          ),
          if (trailing != null)
            Text(
              trailing,
              style: TextStyle(
                color: trailingColor ?? AppColors.faint,
                fontSize: 11,
                fontWeight: trailingColor == null ? FontWeight.normal : FontWeight.w600,
              ),
            ),
        ],
      ),
    ),
  );
}

/// ورقة تأكيد الرفع أو السحب — مطابقة لـ `SyncConfirmModal` في Center.
///
/// تُفتح فوراً وتفحص بداخلها. كان الفحص يسبق الفتح — وهو جولة كاملة على كل
/// الجداول — فتبقى الشاشة بلا استجابة حتى ينتهي، ويبدو الزر معطّلاً.
Future<void> openSyncSheet(BuildContext context, AppStore store, {required bool push}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    isScrollControlled: true,
    builder: (ctx) => _SyncConfirm(store: store, push: push),
  );
}

class _SyncConfirm extends StatefulWidget {
  const _SyncConfirm({required this.store, required this.push});

  final AppStore store;
  final bool push;

  @override
  State<_SyncConfirm> createState() => _SyncConfirmState();
}

class _SyncConfirmState extends State<_SyncConfirm> {
  bool loading = true;
  bool running = false;
  SyncResult? result;
  String? lastPullAt;

  int total = 0;
  List<SyncRow> rows = const [];
  List<PendingSummaryItem> items = const [];

  bool get _push => widget.push;
  Color get _accent => _push ? AppColors.amber : AppColors.accent;
  IconData get _icon => _push ? Icons.arrow_upward : Icons.arrow_downward;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// حصر ما سيجري. الرفع محلي وفوري؛ السحب يسأل السحابة.
  Future<void> _load() async {
    setState(() => loading = true);
    final sync = widget.store.sync;

    if (_push) {
      final summary = sync.getPendingSummary();
      if (!mounted) return;
      setState(() {
        total = summary.total;
        rows = summary.rows;
        items = summary.items;
        loading = false;
      });
      return;
    }

    lastPullAt = await sync.getLastPullAt();
    if (!await widget.store.checkOnline()) {
      if (!mounted) return;
      setState(() {
        loading = false;
        result = SyncResult(success: false, message: 'لا يوجد اتصال بالإنترنت');
      });
      return;
    }
    final remote = await sync.checkRemoteChanges();
    if (!mounted) return;
    setState(() {
      total = remote.total;
      rows = remote.rows;
      items = remote.items;
      loading = false;
    });
  }

  Future<void> _run() async {
    setState(() {
      running = true;
      result = null;
    });
    HapticFeedback.mediumImpact();

    if (!await widget.store.checkOnline()) {
      if (!mounted) return;
      setState(() {
        running = false;
        result = SyncResult(success: false, message: 'لا يوجد اتصال بالإنترنت');
      });
      return;
    }

    final res = _push ? await widget.store.sync.push() : await widget.store.sync.pull(forceHeal: true);
    if (!mounted) return;

    setState(() {
      running = false;
      result = res;
      total = _push ? widget.store.pendingPush : widget.store.pendingPull;
    });
    HapticFeedback.lightImpact();

    if (res.success) {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = result != null && result!.success;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(Corner.sheet)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // شريط تمييز علوي بلون العملية، كما في النسخة المكتبية
              Container(height: 3, color: _accent),
              _header(),
              if (result != null) _resultBanner(),
              Flexible(child: _body(done)),
              _footer(done),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Icon(_icon, size: 17, color: _accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _push ? 'رفع التعديلات إلى السحابة' : 'سحب التعديلات من السحابة',
              style: AppText.cardTitle,
            ),
          ),
          PressableScale(
            onTap: running ? null : () => Navigator.pop(context),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.close, size: 17, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultBanner() {
    final ok = result!.success;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: ok ? const Color(0xFFF0FDF4) : const Color(0xFFFFFAF9),
        border: Border(bottom: BorderSide(color: ok ? AppColors.successBorder : AppColors.dangerBorder)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.check_circle_outline : Icons.warning_amber_rounded,
            size: 16,
            color: ok ? const Color(0xFF166534) : const Color(0xFFBA1A1A),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              result!.message,
              style: TextStyle(
                color: ok ? const Color(0xFF166534) : const Color(0xFFBA1A1A),
                fontSize: 11.5,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(bool done) {
    if (loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: _accent),
            ),
            const SizedBox(width: 10),
            Text(
              _push ? 'جارٍ حصر التعديلات…' : 'جارٍ فحص السحابة…',
              style: AppText.muted,
            ),
          ],
        ),
      );
    }

    if (total == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, size: 34, color: AppColors.success),
            const SizedBox(height: 10),
            Text(
              _push
                  ? 'لا تعديلات بانتظار الرفع'
                  : 'لا توجد تعديلات جديدة في السحابة. بياناتك محدَّثة.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFF334155), height: 1.7),
            ),
          ],
        ),
      );
    }

    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      children: [
        // الملخّص: كم عملية ولأي جدول
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: AppColors.bg,
            border: const Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_push ? 'سيُرفع' : 'سيُسحب'}: $total عملية',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.heading),
              ),
              const SizedBox(height: 8),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${row.action.isEmpty ? '' : '${actionLabelsAr[row.action] ?? row.action} '}'
                          '${tableLabelsAr[row.table] ?? row.table}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155)),
                        ),
                      ),
                      Text(
                        '${row.count}',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: _accent),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // التفصيل: كل عملية باسم سجلها
        for (var i = 0; i < items.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 20,
                  child: Text('${i + 1}', style: const TextStyle(fontSize: 11.5, color: AppColors.faint)),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: items[i].action.isEmpty
                              ? 'تحديث'
                              : actionLabelsAr[items[i].action] ?? items[i].action,
                          style: TextStyle(fontWeight: FontWeight.w600, color: _accent),
                        ),
                        TextSpan(
                          text: ' · ${tableLabelsAr[items[i].table] ?? items[i].table} · ',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                        TextSpan(
                          text: items[i].label,
                          style: const TextStyle(color: AppColors.text),
                        ),
                      ],
                    ),
                    style: const TextStyle(fontSize: 11.5, height: 1.6),
                  ),
                ),
              ],
            ),
          ),
        if (total > items.length)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text(
              'و${total - items.length} عملية أخرى…',
              textAlign: TextAlign.center,
              style: AppText.label,
            ),
          ),
      ],
    );
  }

  Widget _footer(bool done) {
    final disabled = loading || running || total == 0 || done;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _push
                  ? 'تعديلات هذا الجهاز التي لم تصل السحابة'
                  : lastPullAt == null
                      ? 'لم يُنفَّذ سحب على هذا الجهاز بعد'
                      : 'آخر سحب: ${_when(lastPullAt!)}',
              maxLines: 2,
              style: const TextStyle(fontSize: 10.5, color: AppColors.muted, height: 1.4),
            ),
          ),
          const SizedBox(width: 8),
          GhostButton(
            label: done ? 'تم' : 'إغلاق',
            onPressed: running ? null : () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
          PressableScale(
            onTap: disabled ? null : _run,
            child: Opacity(
              opacity: disabled ? 0.5 : 1,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: done ? AppColors.success : _accent),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (running)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    else
                      Icon(done ? Icons.check : _icon, size: 15, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      running
                          ? (_push ? 'جارٍ الرفع…' : 'جارٍ السحب…')
                          : done
                              ? 'اكتملت'
                              : '${_push ? 'تأكيد رفع' : 'تأكيد سحب'} $total',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _when(String iso) {
    final at = DateTime.tryParse(iso)?.toLocal();
    if (at == null) return iso;
    final h = at.hour.toString().padLeft(2, '0');
    final m = at.minute.toString().padLeft(2, '0');
    return '${formatDate(at)} · $h:$m';
  }
}

/// خروج الإدارة — `logoutFlow.confirmLogout`: يُرفع ما لم يُرفع قبل الخروج.
///
/// لكل موظف حسابه، والطابور على الجهاز لا على الحساب: ما يبقى فيه يُرفع مع دخول من
/// يليه على الجهاز، فيُرفض إن لم يملك صلاحيته. يُحاول الرفع أولاً، ويُنبَّه بما تعذّر.
Future<void> adminLogout(BuildContext context, AppStore store) async {
  if (!await confirmLogout(context)) return;
  var pending = store.pendingPush;
  if (pending > 0) {
    try {
      await runBusyOp(context, () async {
        await store.flush();
        await store.sync.push(refreshRemote: false);
      });
    } catch (_) {}
    pending = store.pendingPush;
  }
  if (pending > 0) {
    if (!context.mounted) return;
    final ok = await confirmSheet(
      context,
      title: 'تسجيل الخروج',
      message: '$pending تعديلاً لم يُرفع بعد. يُرفع عند الدخول التالي على هذا الجهاز.',
      confirmLabel: 'خروج',
    );
    if (!ok) return;
  }
  await store.logout();
}
