import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_update.dart';
import '../data/perf_log.dart';
import '../data/push.dart';
import '../data/store.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_count.dart';
import '../widgets/widgets.dart';
import 'app_update_sheet.dart';
import 'staff_attendance_screen.dart';
import 'home_screen.dart';
import 'reports_screen.dart';
import 'classes_screen.dart';
import 'developer_settings_screen.dart';
import 'evaluations_screen.dart';
import 'finance_screen.dart';
import 'moodle_admin_screen.dart';
import 'timetable_screen.dart';
import 'notes_parts.dart';
import 'settings_screen.dart';
import 'students_screen.dart';
import 'sync_sheet.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

/// قسم يومي في الشريط السفلي — الإعدادات والدرجات في القائمة الجانبية.
class Section {
  const Section(
    this.id,
    this.title,
    this.label,
    this.icon,
    this.activeIcon,
    this.screen,
  );
  final String id;
  final String title;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget screen;
}

class _AppShellState extends State<AppShell> {
  String current = 'home';

  /// الأقسام التي مرّ بها المستخدم: زر الرجوع يعيده إليها بدل أن يُخرجه من التطبيق.
  final _history = <String>[];
  DateTime? _lastBack;

  void _go(String id) {
    if (id == current) return;
    setState(() {
      _history
        ..remove(current)
        ..add(current);
      current = id;
    });
  }

  /// الرجوع: القائمة الجانبية تُغلق، ثم القسم السابق، ثم الرئيسية، ثم ضغطة ثانية خلال
  /// ثانيتين تُخرج. كان يُخرج من التطبيق من أي قسم.
  void _back(AppStore store) {
    final scaffold = _scaffoldKey.currentState;
    if (scaffold?.isDrawerOpen ?? false) {
      scaffold!.closeDrawer();
      return;
    }
    while (_history.isNotEmpty) {
      final prev = _history.removeLast();
      if (prev != current && store.canOpenSection(prev)) {
        setState(() => current = prev);
        return;
      }
    }
    if (current != 'home') {
      setState(() => current = 'home');
      return;
    }
    final now = DateTime.now();
    if (_lastBack != null && now.difference(_lastBack!) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    showAppSnack(context, 'اضغط رجوع مرة أخرى للخروج');
  }
  final _homeActive = ValueNotifier<bool>(true);
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _wasOffline = false;
  var _financePrefetchStarted = false;
  Timer? _prefetchFallback;

  @override
  void initState() {
    super.initState();
    // جداول المالية تُحمَّل في الخلفية بعد أن تنتهي الرئيسية من أرقامها (onFirstStats)،
    // وإن لم تُبلغ (لا رئيسية لهذا المستخدم أو تعذّر حسابها) فبعد مهلة
    _prefetchFallback = Timer(const Duration(seconds: 15), () => _prefetchFinance(delay: Duration.zero));
    // جهاز المدير تصله الحوالات وطلبات الموافقة؛ الخادم يرفض تسجيل بقية الأدوار
    _pushSubs = [
      ParentPush.instance.opened.listen(_openNotice),
      ParentPush.instance.received.listen(_showNotice),
    ];
    unawaited(ParentPush.instance.register());
  }

  List<StreamSubscription<PushNotice>> _pushSubs = const [];

  @override
  void dispose() {
    _prefetchFallback?.cancel();
    for (final sub in _pushSubs) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }

  /// طلب موافقة لُمس: المالية، وفيها الطلبات المعلقة. رد ولي أمر على ملاحظة
  /// الإدارة: محادثة الطالب، بما كتبه معلموه والإدارة.
  void _openNotice(PushNotice notice) {
    if (!mounted) return;
    if (notice.kind == 'note_reply' && notice.studentId.isNotEmpty) {
      final name = StoreScope.of(context).studentById(notice.studentId)?.fullName ?? '';
      // لمسة فتحت التطبيق تصل والشل يُبنى: الصفحة بعد أول إطار
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SchoolChatPage(
              studentId: notice.studentId,
              title: name.isEmpty ? 'رسائل الطالب' : name,
              showAuthor: true,
            ),
          ),
        ));
      });
      WidgetsBinding.instance.scheduleFrame();
      return;
    }
    if (notice.kind != 'approval') return;
    if (StoreScope.of(context).canOpenSection('finance')) _go('finance');
  }

  /// وصل والتطبيق مفتوح: أندرويد لا يعرضه، فيظهر هنا.
  void _showNotice(PushNotice notice) {
    if (!mounted || notice.body.isEmpty) return;
    showAppSnack(context, notice.body);
  }

  /// تحميل المالية مسبقاً بعد أن تستقر الرئيسية لا مع فتحها: كان يبدأ بعد 600ms
  /// فيحسب المستحقات متصلةً في اللحظة نفسها التي تحسب فيها الرئيسية أرقامها،
  /// فتتقطع الدوّارة ثوانيَ على جوال قديم. [delay] انتظار خمول بعد جاهزية الرئيسية.
  void _prefetchFinance({Duration delay = const Duration(milliseconds: 1500)}) {
    _prefetchFallback?.cancel();
    if (_financePrefetchStarted || !mounted) return;
    _financePrefetchStarted = true;
    unawaited(() async {
      await Future<void>.delayed(delay);
      if (!mounted) return;
      final store = StoreScope.of(context);
      if (!store.canOpenSection('finance')) return;
      PerfLog.mark('بدء تحميل المالية مسبقاً');
      await store.ensureTables(const [
        'payments',
        'installments',
        'expenses',
        'teacher_payouts',
      ]);
      if (!mounted) return;
      // المستحقات تُحسب هنا بالخلفية مقطّعةً، فتفتح المالية جاهزة بلا انتظار
      await yieldUi(2);
      if (!mounted) return;
      await store.dueItemsYielding();
      if (!mounted) return;
      store.expenses;
      store.teacherPayouts;
      PerfLog.mark('انتهى تحميل المالية مسبقاً');
    }());
  }

  /// الأقسام اليومية فقط — بقية الإدارة من القائمة الجانبية.
  /// الترتيب: طلاب → صفوف → حضور → مالية.
  List<Section> _sections(AppStore store) {
    final all = [
      Section(
        'home',
        'الرئيسية',
        'الرئيسية',
        Icons.space_dashboard_outlined,
        Icons.space_dashboard_rounded,
        HomeScreen(
          onSection: (id) {
            if (store.canOpenSection(id)) _go(id);
          },
          onReport: (id) => openReport(context, id),
          active: _homeActive,
          onFirstStats: _prefetchFinance,
        ),
      ),
      const Section(
        'students',
        'الطلاب',
        'الطلاب',
        Icons.people_alt_outlined,
        Icons.people_alt_rounded,
        StudentsScreen(),
      ),
      const Section(
        'classes',
        'الصفوف',
        'الصفوف',
        Icons.school_outlined,
        Icons.school_rounded,
        ClassesScreen(),
      ),
      const Section(
        'attendance',
        'الحضور',
        'الحضور',
        Icons.event_available_outlined,
        Icons.event_available_rounded,
        AttendanceHub(),
      ),
      const Section(
        'finance',
        'المالية',
        'المالية',
        Icons.payments_outlined,
        Icons.payments_rounded,
        FinanceScreen(),
      ),
    ];
    final allowed = all.where((s) => store.canOpenSection(s.id)).toList();
    return allowed.isEmpty ? [all.first] : allowed;
  }

  void _openSettings(String? tab) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => Material(
          color: AppColors.bg,
          child: SettingsScreen(initialTab: tab),
        ),
      ),
    );
  }

  void _openPage(Widget page) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => Material(
          color: AppColors.bg,
          child: page,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        // تنبيه واحد عند انقطاع الاتصال وعند عودته — لا مؤشر يدور بلا نهاية
        if (store.offline != _wasOffline) {
          _wasOffline = store.offline;
          final offline = store.offline;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            showAppSnack(context, offline ? 'لا يوجد اتصال بالإنترنت' : 'عاد الاتصال', error: offline);
          });
        }
        // قائمة بلا بنود لا تُفتح — التحديث يخص الجهاز فيبقى ظاهراً لكل الأدوار
        final hasMenu = store.canOpenSection('settings') ||
            reportGroups(store).isNotEmpty ||
            (store.isFeatureOn('evaluations') && store.can('evaluations')) ||
            (store.isFeatureOn('moodle') && store.can('moodle')) ||
            (store.isFeatureOn('timetable') && store.can('timetable')) ||
            store.isMasterAdmin ||
            AppUpdater.instance.supported;
        final sections = _sections(store);
        var index = sections.indexWhere((s) => s.id == current);
        if (index < 0) index = 0;
        final homeShown = sections[index].id == 'home';
        if (_homeActive.value != homeShown) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _homeActive.value = homeShown);
        }

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back(store);
          },
          child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.bg,
          drawer: !hasMenu
              ? null
              : _SideMenu(
            store: store,
            onClose: () => Navigator.of(context).maybePop(),
            onOpenEvaluations: () {
              Navigator.of(context).pop();
              _openPage(const EvaluationsScreen());
            },
            onOpenMoodle: () {
              Navigator.of(context).pop();
              _openPage(const MoodleAdminScreen());
            },
            onOpenTimetable: () {
              Navigator.of(context).pop();
              _openPage(const TimetableScreen());
            },
            onOpenReports: () {
              Navigator.of(context).pop();
              _openPage(Scaffold(
                backgroundColor: AppColors.bg,
                appBar: AppBar(titleSpacing: 0, title: const Text('التقارير')),
                body: Material(color: AppColors.bg, child: const ReportsScreen()),
              ));
            },
            onOpenSettings: (tab) {
              Navigator.of(context).pop();
              _openSettings(tab);
            },
            onOpenDeveloper: () {
              Navigator.of(context).pop();
              _openPage(const DeveloperSettingsScreen());
            },
            onLogout: () async {
              Navigator.of(context).pop();
              if (!context.mounted) return;
              await adminLogout(context, store);
            },
          ),
          body: Column(
            children: [
              _Header(
                title: sections[index].title,
                onOpenMenu: hasMenu ? () => _scaffoldKey.currentState?.openDrawer() : null,
                onLogout: hasMenu
                    ? null
                    : () async {
                        await adminLogout(context, store);
                      },
              ),
              Expanded(
                child: IndexedStack(
                  index: index,
                  children: [
                    for (var i = 0; i < sections.length; i++)
                      _FrozenWhenHidden(
                        visible: i == index,
                        child: sections[i].screen,
                      ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const UpdateStatusStrip(),
              _BottomNav(
                sections: sections,
                index: index,
                onSelect: (i) => _go(sections[i].id),
                dueCount: store.can('finance') ? store.dueItemsBadgeCount : 0,
              ),
            ],
          ),
          ),
        );
      },
    );
  }
}

/// قائمة جانبية: تفتح من اليمين (بداية الشاشة في RTL) وزر القائمة معها.
class _SideMenu extends StatelessWidget {
  const _SideMenu({
    required this.store,
    required this.onClose,
    required this.onOpenEvaluations,
    required this.onOpenMoodle,
    required this.onOpenTimetable,
    required this.onOpenReports,
    required this.onOpenSettings,
    required this.onOpenDeveloper,
    required this.onLogout,
  });

  final AppStore store;
  final VoidCallback onClose;
  final VoidCallback onOpenEvaluations;
  final VoidCallback onOpenMoodle;
  final VoidCallback onOpenTimetable;
  final VoidCallback onOpenReports;
  final ValueChanged<String?> onOpenSettings;
  final VoidCallback onOpenDeveloper;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final name = store.institutionName.trim().isEmpty ? 'إدارة المدارس' : store.institutionName.trim();
    final me = store.deviceUser;
    final role = me?.name.trim().isNotEmpty == true ? me!.name : store.roleName;
    final top = MediaQuery.paddingOf(context).top;
    // اختصار المدرسة على الشاشة الرئيسية: لحساب مدرسة باسمها، لا للمطور

    Widget sectionLabel(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
          child: Text(
            text,
            style: TextStyle(
              fontFamily: AppText.family,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: AppColors.faint,
            ),
          ),
        );

    Widget item({
      required IconData icon,
      required String label,
      required VoidCallback onTap,
      Color? color,
      String? badge,
    }) {
      return ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: (color ?? AppColors.heading).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(Corner.box),
          ),
          child: Icon(icon, size: 18, color: color ?? AppColors.heading),
        ),
        title: Text(
          label,
          style: TextStyle(
            fontFamily: AppText.family,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            color: AppColors.text,
          ),
        ),
        trailing: badge == null
            ? const AppChevron(size: 22)
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(Corner.box),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontFamily: AppText.family,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.amber,
                  ),
                ),
              ),
        onTap: onTap,
      );
    }

    final canSettings = store.canOpenSection('settings');
    final showAcademic = (store.isFeatureOn('evaluations') && store.can('evaluations')) ||
        (store.isFeatureOn('moodle') && store.can('moodle')) ||
        (store.isFeatureOn('timetable') && store.can('timetable'));

    return Drawer(
      backgroundColor: Colors.white,
      width: MediaQuery.sizeOf(context).width * 0.82,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(16, top + 16, 20, 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [AppColors.navy, AppColors.navyMid],
              ),
            ),
            child: Row(
              children: [
                InstitutionBadge(logo: store.institutionLogo, size: 44, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppText.family,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        role,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppText.family,
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onClose,
                  icon: Icon(Icons.close_rounded, color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                if (reportGroups(store).isNotEmpty) ...[
                  sectionLabel('نظرة عامة'),
                  item(
                    icon: Icons.insights_rounded,
                    label: 'التقارير',
                    color: AppColors.amber,
                    onTap: onOpenReports,
                  ),
                ],
                if (showAcademic) ...[
                  sectionLabel('الأكاديمي'),
                  if (store.isFeatureOn('evaluations') && store.can('evaluations'))
                    item(
                      icon: Icons.workspace_premium_rounded,
                      label: 'العلامات',
                      color: AppColors.amber,
                      onTap: onOpenEvaluations,
                    ),
                  if (store.isFeatureOn('moodle') && store.can('moodle'))
                    item(
                      icon: Icons.auto_stories_rounded,
                      label: 'المودل',
                      color: AppColors.amber,
                      onTap: onOpenMoodle,
                    ),
                  if (store.isFeatureOn('timetable') && store.can('timetable'))
                    item(
                      icon: Icons.calendar_view_week_rounded,
                      label: 'الجداول',
                      color: AppColors.amber,
                      onTap: onOpenTimetable,
                    ),
                ],
                if (canSettings) ...[
                  sectionLabel('إدارة المدرسة'),
                  item(
                    icon: Icons.badge_outlined,
                    label: 'المعلمون',
                    onTap: () => onOpenSettings('teachers'),
                  ),
                  item(
                    icon: Icons.menu_book_rounded,
                    label: 'المواد',
                    onTap: () => onOpenSettings('subjects'),
                  ),
                  if (store.isFeatureOn('evaluations'))
                    item(
                      icon: Icons.grid_view_rounded,
                      label: 'نظام العلامات',
                      onTap: () => onOpenSettings('grading'),
                    ),
                  item(
                    icon: Icons.notifications_none_rounded,
                    label: 'المتابعة',
                    onTap: () => onOpenSettings('followup'),
                  ),
                  item(
                    icon: Icons.calendar_month_rounded,
                    label: 'الأعوام الدراسية',
                    onTap: () => onOpenSettings('academic_years'),
                  ),
                  item(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'المراحل والرسوم',
                    onTap: () => onOpenSettings('grade_fees'),
                  ),
                  item(
                    icon: Icons.credit_card_rounded,
                    label: 'وسائل الدفع',
                    onTap: () => onOpenSettings('payment_methods'),
                  ),
                  if (store.can('settings.users'))
                    item(
                      icon: Icons.manage_accounts_rounded,
                      label: 'المستخدمون',
                      onTap: () => onOpenSettings('users'),
                    ),
                  if (store.can('settings.backup'))
                    item(
                      icon: Icons.cloud_sync_rounded,
                      label: 'البيانات والنسخ',
                      onTap: () => onOpenSettings('backup'),
                    ),
                ],
                if (store.isMasterAdmin) ...[
                  sectionLabel('المنصة'),
                  item(
                    icon: Icons.developer_mode_rounded,
                    label: 'إعدادات المطور',
                    color: AppColors.amber,
                    onTap: onOpenDeveloper,
                  ),
                ],
                if (AppUpdater.instance.supported) sectionLabel('التطبيق'),
                if (AppUpdater.instance.supported) ...[
                  ListenableBuilder(
                    listenable: AppUpdater.instance,
                    builder: (context, _) {
                      final u = AppUpdater.instance;
                      final ready = u.action != UpdateAction.none && u.release != null;
                      return item(
                        icon: Icons.system_update_outlined,
                        label: 'تحديثات التطبيق',
                        color: ready ? AppColors.amber : AppColors.heading,
                        badge: ready
                            ? (u.release!.versionName.isEmpty ? 'متاح' : u.release!.versionName)
                            : null,
                        onTap: () {
                          onClose();
                          unawaited(showUpdateSheet(context));
                        },
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.line),
          SafeArea(
            top: false,
            child: ListTile(
              leading: Icon(Icons.logout_rounded, color: AppColors.danger),
              title: Text(
                'تسجيل الخروج',
                style: TextStyle(
                  fontFamily: AppText.family,
                  fontWeight: FontWeight.w700,
                  color: AppColors.danger,
                  fontSize: 13.5,
                ),
              ),
              onTap: onLogout,
            ),
          ),
        ],
      ),
    );
  }
}

/// ترويسة: زر القائمة على اليمين مع فتح الـ Drawer من اليمين (RTL صحيح).
class _Header extends StatelessWidget {
  const _Header({required this.title, this.onOpenMenu, this.onLogout});
  final String title;

  /// `null` حين لا تحمل القائمة الجانبية شيئاً لهذا المستخدم.
  final VoidCallback? onOpenMenu;

  /// يظهر بدل زر القائمة حين تُخفى، فيبقى الخروج في متناول اليد.
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final name = store.institutionName.trim().isEmpty ? 'إدارة المدارس' : store.institutionName.trim();

    return Container(
      padding: EdgeInsets.fromLTRB(8, top + 10, 8, 12),
      color: AppColors.navy,
      child: Row(
        children: [
          // قائمة بلا خلفية مربّعة — الأيقونة وحدها لا تسرق مساحة الترويسة
          if (onOpenMenu != null)
            Tooltip(
              message: 'القائمة',
              child: PressableScale(
                onTap: onOpenMenu,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.menu_rounded,
                    size: 28,
                    color: Colors.white.withValues(alpha: 0.95),
                  ),
                ),
              ),
            )
          else if (onLogout != null)
            Tooltip(
              message: 'تسجيل الخروج',
              child: PressableScale(
                onTap: onLogout,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.logout_rounded,
                    size: 22,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: 8),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppText.family,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  // القسم المعروض بجانب اسم المدرسة، كالعام في الهيدر
                  store.activeDivision == null ? name : '$name · ${store.activeDivision!.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppText.family,
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          // تبديل القسم بجوار العام: لا يظهر إلا والميزة فاعلة وفيها قسم — `DivisionSwitcher`
          if (store.divisionsEnabled)
            _HeaderIconButton(
              tooltip: store.activeDivision?.name ?? 'كل الأقسام',
              icon: Icons.layers_outlined,
              onTap: () => _showDivisionPicker(context, store),
            ),
          _HeaderIconButton(
            tooltip: store.viewedAcademicYear?.label ?? 'العام الدراسي',
            icon: Icons.calendar_today_rounded,
            onTap: store.academicYears.isEmpty ? null : () => _showYearPicker(context, store),
          ),
          _SyncIcon(store: store),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = PressableScale(
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(icon, size: 20, color: Colors.white.withValues(alpha: onTap == null ? 0.35 : 0.9)),
      ),
    );
    if (tooltip == null) return btn;
    return Tooltip(message: tooltip!, child: btn);
  }
}

/// «الكل» ثم أسماء الأقسام — `divisionOptions`.
Future<void> _showDivisionPicker(BuildContext context, AppStore store) {
  final options = <(String?, String)>[(null, 'الكل'), for (final d in store.divisions) (d.id, d.name)];
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('عرض قسم', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.heading)),
            const SizedBox(height: 8),
            for (final (id, label) in options)
              ListTile(
                dense: true,
                leading: Icon(
                  store.activeDivisionId == id ? Icons.check_circle : Icons.circle_outlined,
                  color: store.activeDivisionId == id ? AppColors.success : AppColors.muted,
                  size: 20,
                ),
                title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                onTap: () {
                  store.setActiveDivision(id);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _showYearPicker(BuildContext context, AppStore store) {
  final years = [...store.academicYears]
    ..sort((a, b) => b.startsOn.compareTo(a.startsOn));
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'عرض عام دراسي',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AppColors.heading,
              ),
            ),
            const SizedBox(height: 8),
            for (final year in years)
              RadioListTile<String>(
                dense: true,
                value: year.id,
                groupValue: store.viewedAcademicYearId,
                activeColor: AppColors.amber,
                title: Text(
                  year.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                subtitle: Text(
                  year.isCurrent
                      ? 'عام التشغيل الحالي'
                      : (year.status == 'closed' ? 'مغلق' : 'مفتوح'),
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                  ),
                ),
                onChanged: (id) {
                  if (id != null) store.viewedAcademicYearId = id;
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    ),
  );
}

/// مزامنة: أيقونة هادئة عند السكون، وشارة ملونة فقط حين يوجد رفع/سحب معلّق.
class _SyncIcon extends StatelessWidget {
  const _SyncIcon({required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final push = store.pendingPush;
    final pull = store.pendingPull;
    final busy = store.sync.isSyncing && !store.offline;

    // بلا اتصال: سحابة مشطوبة ثابتة، وما ينتظر الرفع يبقى عدده ظاهراً عليها
    if (store.offline) {
      return _HeaderIconButton(
        tooltip: push > 0 ? 'لا يوجد اتصال · $push بانتظار الرفع' : 'لا يوجد اتصال',
        icon: Icons.cloud_off_outlined,
        onTap: () => openSyncSheet(context, store, push: push > 0),
      );
    }

    if (push > 0) {
      return _SyncActionBadge(
        color: AppColors.amber,
        icon: Icons.arrow_upward_rounded,
        count: push,
        busy: busy,
        onTap: () => openSyncSheet(context, store, push: true),
      );
    }
    if (pull > 0) {
      return _SyncActionBadge(
        color: AppColors.accent,
        icon: Icons.arrow_downward_rounded,
        count: pull,
        busy: busy,
        onTap: () => openSyncSheet(context, store, push: false),
      );
    }

    final known = store.sync.remoteStateKnown;
    return _HeaderIconButton(
      tooltip: known ? 'متزامن' : 'مزامنة',
      icon: known ? Icons.cloud_done_outlined : Icons.cloud_outlined,
      onTap: () => openSyncSheet(context, store, push: false),
    );
  }
}

class _SyncActionBadge extends StatelessWidget {
  const _SyncActionBadge({
    required this.color,
    required this.icon,
    required this.count,
    required this.busy,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final int count;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PulsingBadge(
      trigger: count,
      child: PressableScale(
        onTap: busy ? null : onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(Corner.field),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 1.8, color: Colors.white),
                )
              else
                Icon(icon, size: 14, color: Colors.white),
              const SizedBox(width: 4),
              AnimatedCount(
                count,
                style: const TextStyle(
                  fontFamily: AppText.family,
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شريط التنقّل السفلي — أسلوب Jira: أيقونة + تسمية بفواصل بينها، والنشط بلون
/// الإجراءات في الثيم كبقية عناصر الواجهة التفاعلية.
class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.sections,
    required this.index,
    required this.onSelect,
    required this.dueCount,
  });

  final List<Section> sections;
  final int index;
  final ValueChanged<int> onSelect;
  final int dueCount;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.only(top: 4, bottom: bottom > 0 ? bottom : 4),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < sections.length; i++) ...[
            // فاصل رفيع بين كل قسمين
            if (i > 0) Container(width: 1, height: 28, color: AppColors.line),
            Expanded(
              child: _NavItem(
                section: sections[i],
                active: index == i,
                badge: sections[i].id == 'finance' ? dueCount : 0,
                onTap: () => onSelect(i),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.section,
    required this.active,
    required this.badge,
    required this.onTap,
  });

  final Section section;
  final bool active;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      scale: 0.96,
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(
                  width: 30,
                  height: 30,
                  child: Icon(
                    active ? section.activeIcon : section.icon,
                    size: 24,
                    color: active ? AppColors.amber : AppColors.faint,
                  ),
                ),
                if (badge > 0)
                  Positioned(
                    left: -6,
                    top: -4,
                    child: PulsingBadge(
                      trigger: badge,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        constraints: const BoxConstraints(minWidth: 16),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(Corner.chip),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                        child: Text(
                          '$badge',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: AppText.family,
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              section.label,
              style: TextStyle(
                fontFamily: AppText.family,
                fontSize: 10.5,
                height: 1.1,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.amber : AppColors.faint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// يُجمّد الشاشة المخفية بدل إعادة بنائها، ولا يبني تبويباً لم يُفتح بعد.
///
/// `IndexedStack` يُبقي الأقسام في الشجرة؛ بناء الكل عند الإقلاع كان يشغّل
/// `TableGate` للحضور والمالية معاً فيثقل القرص ويفشل التحميل أحياناً.
/// التبويب يُبنى أول زيارة فقط، ثم يُجمَّد عند الإخفاء.
class _FrozenWhenHidden extends StatefulWidget {
  const _FrozenWhenHidden({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  State<_FrozenWhenHidden> createState() => _FrozenWhenHiddenState();
}

class _FrozenWhenHiddenState extends State<_FrozenWhenHidden> {
  Widget? _frozen;
  var _visited = false;
  _StoreGate? _gate;

  @override
  void didUpdateWidget(_FrozenWhenHidden old) {
    super.didUpdateWidget(old);
    if (old.visible == widget.visible) return;
    if (!widget.visible) {
      _gate?.open = false;
    } else {
      // الفتح بعد الإطار: إخطار ما فات أثناء البناء يعيد بناء أبناءٍ يُبنون الآن
      WidgetsBinding.instance.addPostFrameCallback((_) => _gate?.reopen());
    }
  }

  @override
  void dispose() {
    _gate?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible && !_visited) return const SizedBox.shrink();
    final Widget child;
    if (widget.visible) {
      _visited = true;
      _frozen = null;
      child = widget.child;
    } else {
      // إخفاء بعد زيارة: نحتفظ بآخر شجرة دون إعادة بناء، وتتوقف حركاتها ومؤشراتها
      child = _frozen ??= widget.child;
    }
    final store = context.getInheritedWidgetOfExactType<StoreScope>()?.store;
    if (store == null) return TickerMode(enabled: widget.visible, child: child);
    // القسم المخفي لا يسمع إخطارات المخزن (مزامنة، تقدّم، رصد على جهاز آخر)
    // فلا يعيد بناء قائمة لا يراها أحد؛ ويُبنى مرة واحدة عند ظهوره إن فاته شيء
    final gate = _gate ??= _StoreGate(store);
    return TickerMode(
      enabled: widget.visible,
      child: StoreScope(store: store, notifier: gate, child: child),
    );
  }
}

/// يمرّر إخطارات المخزن ما دام القسم ظاهراً، ويحفظ أن شيئاً فات وهو مخفي.
class _StoreGate extends ChangeNotifier {
  _StoreGate(this._source) {
    _source.addListener(_onSource);
  }

  final Listenable _source;
  bool open = true;
  bool _missed = false;

  void _onSource() {
    if (open) {
      notifyListeners();
    } else {
      _missed = true;
    }
  }

  void reopen() {
    open = true;
    if (!_missed) return;
    _missed = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _source.removeListener(_onSource);
    super.dispose();
  }
}
