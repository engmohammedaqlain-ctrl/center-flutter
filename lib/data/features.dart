/// ميزات كل مدرسة — المقابل لـ `lib/features.ts` في الويب.
///
/// القيم في `tenants.features`؛ المفتاح الغائب يأخذ افتراضه، والمجهول يُتجاهل.
/// التبعية تُحسب عند القراءة ولا تُكتب.
library;

const featureKeys = <String>[
  'attendance',
  'evaluations',
  'moodle',
  'finance.expenses',
  'students.attachments',
  'portal.teacher',
  'portal.teacher.attendance',
  'portal.teacher.grades',
  'portal.teacher.moodle',
  'portal.student',
  'portal.parent',
  'portal.student.moodle',
  'portal.attendance',
  'portal.grades',
  'portal.finance',
  'portal.notes',
  'notify.absence',
  'notify.installments',
  'notify.payments',
  'notify.grades',
  'notify.messages',
  'timetable',
  'payroll.per_lesson',
  'divisions',
  'divisions.cash_box',
];

/// مفاتيح الاشتراك: يفعّلها المطور وحده من لوحته — `DEVELOPER_ONLY_FEATURES`.
const developerOnlyFeatures = ['timetable', 'payroll.per_lesson', 'divisions', 'divisions.cash_box'];

typedef FeatureState = Map<String, bool>;
typedef FeatureMap = Map<String, bool>;

enum FeatureGroup { modules, teacherPortal, familyPortal, administration }

class FeatureDef {
  const FeatureDef({
    required this.label,
    required this.description,
    required this.group,
    required this.defaultOn,
    this.requires = const [],
    this.requiresAny = const [],
  });

  final String label;
  final String description;
  final FeatureGroup group;
  final bool defaultOn;
  final List<String> requires;
  final List<String> requiresAny;
}

const featureGroups = <({FeatureGroup key, String label})>[
  (key: FeatureGroup.modules, label: 'الوحدات'),
  (key: FeatureGroup.teacherPortal, label: 'بوابة المعلم'),
  (key: FeatureGroup.familyPortal, label: 'بوابة الطالب وولي الأمر'),
  (key: FeatureGroup.administration, label: 'الإدارة'),
];

const _familyPortals = ['portal.student', 'portal.parent'];

const features = <String, FeatureDef>{
  'attendance': FeatureDef(
    label: 'الحضور',
    description: 'قسم الحضور، وإحصاءاته في ملف الطالب',
    group: FeatureGroup.modules,
    defaultOn: true,
  ),
  'evaluations': FeatureDef(
    label: 'العلامات',
    description: 'قسم العلامات ونظامها',
    group: FeatureGroup.modules,
    defaultOn: true,
  ),
  'moodle': FeatureDef(
    label: 'المودل',
    description: 'الوحدات والملفات والواجبات',
    group: FeatureGroup.modules,
    defaultOn: true,
  ),
  'finance.expenses': FeatureDef(
    label: 'المصروفات والرواتب',
    description: 'سندات صرف المصروفات ورواتب المعلمين',
    group: FeatureGroup.administration,
    defaultOn: true,
  ),
  'students.attachments': FeatureDef(
    label: 'مرفقات الطلاب',
    description: 'صورة الهوية وشهادة الميلاد',
    group: FeatureGroup.administration,
    defaultOn: false,
  ),
  'portal.teacher': FeatureDef(
    label: 'بوابة المعلم',
    description: 'دخول المعلم برقم الهوية وكلمة المرور',
    group: FeatureGroup.teacherPortal,
    defaultOn: true,
  ),
  'portal.teacher.attendance': FeatureDef(
    label: 'رصد الحضور',
    description: 'يرصد حضور شعبه',
    group: FeatureGroup.teacherPortal,
    defaultOn: true,
    requires: ['portal.teacher', 'attendance'],
  ),
  'portal.teacher.grades': FeatureDef(
    label: 'رصد العلامات',
    description: 'يرصد علامات طلابه',
    group: FeatureGroup.teacherPortal,
    defaultOn: true,
    requires: ['portal.teacher', 'evaluations'],
  ),
  'portal.teacher.moodle': FeatureDef(
    label: 'محتوى المودل',
    description: 'يضيف الوحدات والملفات والواجبات',
    group: FeatureGroup.teacherPortal,
    defaultOn: true,
    requires: ['portal.teacher', 'moodle'],
  ),
  'portal.student': FeatureDef(
    label: 'بوابة الطالب',
    description: 'دخول الطالب برقم هويته',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
  ),
  'portal.parent': FeatureDef(
    label: 'بوابة ولي الأمر',
    description: 'دخول ولي الأمر ومتابعة أبنائه',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
  ),
  'portal.student.moodle': FeatureDef(
    label: 'مودل الطالب',
    description: 'تبويب المودل في بوابة الطالب',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
    requires: ['portal.student', 'moodle'],
  ),
  'portal.attendance': FeatureDef(
    label: 'الحضور',
    description: 'سجل الحضور',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
    requires: ['attendance'],
    requiresAny: _familyPortals,
  ),
  'portal.grades': FeatureDef(
    label: 'العلامات',
    description: 'العلامات والنتائج',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
    requires: ['evaluations'],
    requiresAny: _familyPortals,
  ),
  'portal.finance': FeatureDef(
    label: 'الرسوم',
    description: 'الأقساط والسندات',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
    requiresAny: _familyPortals,
  ),
  'portal.notes': FeatureDef(
    label: 'الرسائل',
    description: 'رسائل المعلم والإدارة للأسرة',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
    requiresAny: _familyPortals,
  ),
  'notify.absence': FeatureDef(
    label: 'إشعار الغياب',
    description: 'إشعار جوال لولي الأمر يوم غياب ابنه',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
    requires: ['portal.parent'],
  ),
  'notify.installments': FeatureDef(
    label: 'تذكير الأقساط',
    description: 'إشعار جوال أسبوعي بالمبلغ المتأخر',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
    requires: ['portal.parent'],
  ),
  'notify.payments': FeatureDef(
    label: 'إشعار الدفعات',
    description: 'إشعار جوال بكل دفعة وبقبول الحوالة أو رفضها',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
    requires: ['portal.parent'],
  ),
  'timetable': FeatureDef(
    label: 'الجداول',
    description: 'الجدول الأسبوعي والاحتياط، و«جدولي» في بوابة المعلم',
    group: FeatureGroup.modules,
    defaultOn: false,
  ),
  // تغيّران سلوك الشاشات والمالية: يفعّلهما المطور عمداً لمدرسة بأقسام (lib/data/divisions.dart)
  'divisions': FeatureDef(
    label: 'الأقسام',
    description: 'تقسيم المدرسة إلى أقسام لكل منها صفوفها وأيام دوامها',
    group: FeatureGroup.administration,
    defaultOn: false,
  ),
  'divisions.cash_box': FeatureDef(
    label: 'مالية لكل قسم',
    description: 'كل قسم يرى دفتره: سندات طلابه وما سُجّل فيه، ورصيد كل طريقة منه',
    group: FeatureGroup.administration,
    defaultOn: false,
    requires: ['divisions'],
  ),
  'payroll.per_lesson': FeatureDef(
    label: 'معلم الحصة',
    description: 'عدد حصص كل يوم بدل الحضور والغياب لمن أجره بالحصة',
    group: FeatureGroup.administration,
    defaultOn: false,
    requires: ['finance.expenses'],
  ),
  'notify.grades': FeatureDef(
    label: 'إشعار العلامات',
    description: 'إشعار جوال لولي الأمر حين تُنشر علامات جديدة لابنه',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
    requires: ['portal.parent', 'portal.grades'],
  ),
  'notify.messages': FeatureDef(
    label: 'إشعار الرسائل',
    description: 'إشعار جوال برسائل المدرسة والمعلم وإعلاناتها',
    group: FeatureGroup.familyPortal,
    defaultOn: true,
    requires: ['portal.notes'],
    requiresAny: _familyPortals,
  ),
};

/// ما تغيّر في الاختيارات بين نسختين، سطر لكل مفتاح — `describeFeatureChanges`.
List<String> describeFeatureChanges(Object? before, Object? after) {
  final a = selectedFeatures(before);
  final b = selectedFeatures(after);
  return [
    for (final key in featureKeys)
      if (a[key] != b[key]) '${b[key] == true ? 'تفعيل' : 'تعطيل'}: ${features[key]!.label}',
  ];
}

/// إشعارات الجوال لولي الأمر: يفحصها الخادم مع `portal.parent` قبل أن يبعث.
const pushFeatures = ['notify.absence', 'notify.installments', 'notify.payments'];

/// أقسام الإدارة المرتبطة بميزة.
const sectionFeature = <String, String>{
  'attendance': 'attendance',
  'evaluations': 'evaluations',
  'moodle': 'moodle',
  'timetable': 'timetable',
};

bool isFeatureKey(String key) => featureKeys.contains(key);

/// القيم المخزنة المعروفة وحدها، بلا تبعيات.
FeatureMap normalizeFeatures(Object? raw) {
  final out = <String, bool>{};
  if (raw is! Map) return out;
  for (final e in raw.entries) {
    final key = '${e.key}';
    final value = e.value;
    if (isFeatureKey(key) && value is bool) out[key] = value;
  }
  return out;
}

/// القيمة المختارة للمفتاح (المخزنة أو الافتراضية) دون تبعياته.
FeatureState selectedFeatures(Object? raw) {
  final stored = normalizeFeatures(raw);
  return {
    for (final key in featureKeys) key: stored[key] ?? features[key]!.defaultOn,
  };
}

/// الحالة الفعلية: المفتاح مختار وكل ما يعتمد عليه فعّال.
FeatureState resolveFeatures(Object? raw) {
  final selected = selectedFeatures(raw);
  final out = <String, bool>{};
  bool visit(String key) {
    if (out.containsKey(key)) return out[key]!;
    final def = features[key]!;
    final on = selected[key]! &&
        def.requires.every(visit) &&
        (def.requiresAny.isEmpty || def.requiresAny.any(visit));
    out[key] = on;
    return on;
  }

  for (final key in featureKeys) {
    visit(key);
  }
  return out;
}

List<String> featureBlockers(String key, Object? raw) {
  final state = resolveFeatures(raw);
  final def = features[key];
  if (def == null) return const [];
  final blockers = def.requires.where((dep) => !(state[dep] ?? false)).toList();
  if (def.requiresAny.isNotEmpty && !def.requiresAny.any((dep) => state[dep] ?? false)) {
    blockers.addAll(def.requiresAny);
  }
  return blockers;
}

List<String> teacherPortalTabs(FeatureState state) {
  final tabs = <String>[];
  if (state['portal.teacher.attendance'] == true) tabs.add('attendance');
  if (state['portal.teacher.grades'] == true) tabs.add('evaluations');
  if (state['portal.teacher.moodle'] == true) tabs.add('moodle');
  if (state['portal.teacher'] == true && state['portal.notes'] == true) tabs.add('notes');
  return tabs;
}

List<String> familyPortalTabs(FeatureState state, {required bool isParent}) {
  final tabs = <String>[];
  if (!isParent && state['portal.student.moodle'] == true) tabs.add('moodle');
  tabs.add('subjects');
  if (state['portal.attendance'] == true) tabs.add('attendance');
  if (state['portal.grades'] == true) tabs.add('evaluations');
  if (state['portal.finance'] == true) tabs.add('financial');
  return tabs;
}

List<String> featureWarnings(Object? raw) {
  final state = resolveFeatures(raw);
  final warnings = <String>[];
  if (state['portal.teacher'] == true && teacherPortalTabs(state).isEmpty) {
    warnings.add('بوابة المعلم بلا أقسام مفعّلة');
  }
  return warnings;
}

/// حدود الاشتراك: عدد صحيح موجب فقط؛ سواه = بلا حد.
class TenantLimits {
  const TenantLimits({this.maxStudents, this.maxStorageMb});

  final int? maxStudents;
  final int? maxStorageMb;

  Map<String, dynamic> toMap() => {
        if (maxStudents != null) 'max_students': maxStudents,
        if (maxStorageMb != null) 'max_storage_mb': maxStorageMb,
      };
}

TenantLimits normalizeLimits(Object? raw) {
  final value = raw is Map ? raw : const {};
  int? positive(Object? v) {
    final n = v is num ? v.toInt() : int.tryParse('$v');
    if (n == null || n <= 0) return null;
    return n;
  }

  return TenantLimits(
    maxStudents: positive(value['max_students']),
    maxStorageMb: positive(value['max_storage_mb']),
  );
}
