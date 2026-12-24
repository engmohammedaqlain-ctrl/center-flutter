/// الأقسام (ذكور، إناث، روضة…) ومالية كل قسم — منقول من الويب 2.16.2:
/// `lib/academic/divisionScope.ts` و`divisionViews.ts` و`finance/cashBox.ts` و`divisions/divisionsEdit.ts`.
///
/// ميزتان يفعّلهما المطور وحده لمدرسة بأقسام (`divisions` و`divisions.cash_box`)، مطفأتان افتراضياً.
/// الميزة مطفأة أو بلا أقسام = «الكل» دائماً، فكل دالة هنا تعيد مدخلها كما هو ولا يتغيّر شيء.
///
/// الأقسام في إعدادات المدرسة المتزامنة (`divisions`، والقسم الافتراضي لكل حساب `divisionDefaults`)،
/// وقسم الشعبة في عمودها (`rooms.division_id`). مطابقة الطالب بشعبته نصية كبقية التطبيق، فقسم
/// الطالب قسم شعبته. التصفية للعرض وحده: المزامنة والنسخ والترفيع على البيانات كاملة.
library;

import 'dart:math' as math;

import '../models/models.dart';
import 'academic_matching.dart';
import 'app_settings.dart';

/// قسم من المدرسة: له صفوفه وأيام عطلته — `Division`.
class Division {
  const Division({required this.id, required this.name, this.weekend = const []});

  /// ثابت لا يتغيّر بتغيّر الاسم.
  final String id;
  final String name;

  /// أيام عطلة القسم فوق عطلة المدرسة (ترقيم JavaScript، الأحد 0)؛ فارغة = عطلة المدرسة وحدها.
  final List<int> weekend;

  Map<String, dynamic> toMap() => {'id': id, 'name': name, if (weekend.isNotEmpty) 'weekend': weekend};
}

List<int> _cleanDays(Iterable<Object?> days) {
  final out = <int>{
    for (final d in days)
      if (d is num && d == d.roundToDouble() && d >= 0 && d <= 6) d.toInt(),
  }.toList()
    ..sort();
  return out;
}

/// بلا معرّف أو اسم يُسقط، والمعرّف المكرر يُسقط — `normalizeDivisions`.
List<Division> normalizeDivisions(Object? raw) {
  if (raw is! List) return const [];
  final ids = <String>{};
  final out = <Division>[];
  for (final d in raw) {
    if (d is! Map) continue;
    final id = d['id'] is String ? (d['id'] as String).trim() : '';
    final name = d['name'] is String ? (d['name'] as String).trim() : '';
    if (id.isEmpty || name.isEmpty || !ids.add(id)) continue;
    out.add(Division(id: id, name: name, weekend: d['weekend'] is List ? _cleanDays(d['weekend'] as List) : const []));
  }
  return out;
}

/// يبقى ما يشير إلى قسم موجود — `normalizeDivisionDefaults`.
Map<String, String> normalizeDivisionDefaults(Object? raw, List<Division> divisions) {
  if (raw is! Map) return const {};
  final ids = {for (final d in divisions) d.id};
  return {
    for (final e in raw.entries)
      if ('${e.key}'.isNotEmpty && e.value is String && ids.contains(e.value)) '${e.key}': e.value as String,
  };
}

extension DivisionSettings on AppSettings {
  /// أقسام المدرسة كما حُفظت، بلا النظر للميزة (تلك في `AppStore.divisions`).
  List<Division> get divisionList => normalizeDivisions(extra['divisions']);

  /// القسم الذي يفتح عليه كل حساب: معرّف المستخدم ← معرّف القسم.
  Map<String, String> get divisionDefaults => normalizeDivisionDefaults(extra['divisionDefaults'], divisionList);
}

// ═══ التصفية بالقسم ═════════════════════════════════════════════════════════

/// [divisionId] `null` = بلا تصفية. الشعبة بلا قسم تظهر تحت «الكل» وحده — `scopeRooms`.
List<Classroom> scopeRooms(List<Classroom> rooms, String? divisionId) =>
    divisionId == null ? rooms : rooms.where((r) => r.divisionId == divisionId).toList();

/// قسم الطالب من شعبته بمطابقة النص؛ بلا شعبة مطابقة أو شعبته بلا قسم = `null` — `divisionOfStudent`.
String? divisionOfStudent(Student student, List<Classroom> allRooms) {
  final matches = allRooms.where((r) => studentBelongsToRoom(student, r)).toList();
  // شعبة بمرحلتها أدق من شعبة بلا مرحلة تطابق الاسم وحده
  final best = matches.where((r) => r.gradeLevel.trim().isNotEmpty).firstOrNull ?? matches.firstOrNull;
  final id = best?.divisionId ?? '';
  return id.isEmpty ? null : id;
}

/// طلاب القسم: من يطابق شعبة من شعبه. الطالب بلا شعبة مطابقة تحت «الكل» وحده — `scopeStudents`.
List<Student> scopeStudents(List<Student> students, List<Classroom> allRooms, String? divisionId) {
  if (divisionId == null) return students;
  final rooms = allRooms.where((r) => r.divisionId == divisionId).toList();
  return students.where((s) => rooms.any((r) => studentBelongsToRoom(s, r))).toList();
}

/// عطلة القسم: عطلة المدرسة وفوقها أيام القسم. القسم يزيد أياماً ولا ينقص — `weekendFor`.
List<int> weekendFor(String? divisionId, List<int> school, List<Division> divisions) {
  final own = divisionId == null ? const <int>[] : (divisions.where((d) => d.id == divisionId).firstOrNull?.weekend ?? const []);
  if (own.isEmpty) return school;
  return ({...school, ...own}.toList()..sort());
}

/// عطلة نطاق من الشعب: قسم واحد = أيامه، وأكثر من قسم أو شعبة بلا قسم = عطلة المدرسة.
/// النطاق الفارغ يتبع القسم المعروض [active] — `weekendForRooms`.
List<int> weekendForRooms(List<Classroom> rooms, String? active, List<int> school, List<Division> divisions) {
  if (rooms.isEmpty) return weekendFor(active, school, divisions);
  final ids = {for (final r in rooms) r.divisionId.isEmpty ? null : r.divisionId};
  return ids.length == 1 ? weekendFor(ids.first, school, divisions) : school;
}

/// مجموعات القسم: من شعبها شعبة في القسم، فالمجموعة المشتركة بين قسمين تظهر في الاثنين.
/// مجموعة بلا شعب تتبع مرحلتها: تظهر إن كان للقسم شعبة في مرحلتها — `scopeGroups`.
List<Group> scopeGroups(List<Group> groups, List<Classroom> allRooms, String? divisionId) {
  if (divisionId == null) return groups;
  final rooms = scopeRooms(allRooms, divisionId);
  final ids = {for (final r in rooms) r.id};
  return groups.where((g) {
    final roomIds = g.allRoomIds;
    if (roomIds.isNotEmpty) return roomIds.any(ids.contains);
    return g.gradeLevel.trim().isNotEmpty && rooms.any((r) => isSameGrade(r.gradeLevel, g.gradeLevel));
  }).toList();
}

/// صفوف بطالب ومجموعة (علامة، اختبار): الطالب المعروف قسمه يُحكم به، فلا تظهر طالبة في قسم
/// الذكور من مادة مشتركة. الطالب بلا قسم معروف يتبع مجموعته — `scopeByStudent`.
List<R> scopeByStudent<R>(
  List<R> rows, {
  required String Function(R row) studentOf,
  required String Function(R row) groupOf,
  required List<Student> students,
  required List<Classroom> allRooms,
  required List<Group> groups,
  required String? divisionId,
}) {
  if (divisionId == null) return rows;
  final byId = {for (final s in students) s.id: s};
  final cache = <String, String?>{};
  String? of(String id) => cache.putIfAbsent(id, () {
        final s = byId[id];
        return s == null ? null : divisionOfStudent(s, allRooms);
      });
  final groupIds = {for (final g in scopeGroups(groups, allRooms, divisionId)) g.id};
  return rows.where((r) {
    final d = of(studentOf(r));
    if (d != null) return d == divisionId;
    final g = groupOf(r);
    return g.isNotEmpty && groupIds.contains(g);
  }).toList();
}

// ═══ مالية لكل قسم ══════════════════════════════════════════════════════════

/// دفتر قسم (`divisions.cash_box`): طرق الدفع مشتركة، وكل قسم يرى دفتره وحده. ما له طالب يتبع
/// قسم طالبه، وما بلا طالب (مصروف، دخل عام، أجر، تحويل) يتبع القسم المختوم عليه عند كتابته.
/// بلا ختم = تحت «الكل» وحده. كتاب السنين والإقفال والرواتب على كل الحركات دائماً.
/// `null` = لا تصفية (الميزة مطفأة أو «الكل»): القائمة نفسها تعود كما هي — `CashBoxScope`.
class CashBoxScope {
  CashBoxScope(this.divisionId, Iterable<String> studentIds) : studentIds = studentIds.toSet();

  final String divisionId;
  final Set<String> studentIds;

  bool _in(String studentId, String division) =>
      studentId.isNotEmpty ? studentIds.contains(studentId) : division == divisionId;
}

/// سندات القبض: سندات طلاب القسم، ودخله العام المختوم به — `boxPayments`.
List<Payment> boxPayments(List<Payment> list, CashBoxScope? scope) =>
    scope == null ? list : list.where((p) => scope._in(p.studentId, p.divisionId)).toList();

/// سندات الصرف والتحويلات المختومة بالقسم — `boxExpenses`.
List<Expense> boxExpenses(List<Expense> list, CashBoxScope? scope) =>
    scope == null ? list : list.where((e) => e.divisionId == scope.divisionId).toList();

/// أجور الموظفين المختومة بالقسم — `boxPayouts`.
List<TeacherPayout> boxPayouts(List<TeacherPayout> list, CashBoxScope? scope) =>
    scope == null ? list : list.where((p) => p.divisionId == scope.divisionId).toList();

/// الأقساط والخصومات: بطالبها — `boxStudentRows`.
List<Installment> boxInstallments(List<Installment> list, CashBoxScope? scope) =>
    scope == null ? list : list.where((i) => scope.studentIds.contains(i.studentId)).toList();

List<Student> boxStudents(List<Student> list, CashBoxScope? scope) =>
    scope == null ? list : list.where((s) => scope.studentIds.contains(s.id)).toList();

// ═══ تعديل الأقسام ══════════════════════════════════════════════════════════

/// أسباب رفض التعديل — `DIVISION_ERRORS`.
const divisionErrors = {
  'empty': 'اكتب اسم القسم',
  'duplicate': 'الاسم مستخدم',
  'in_use': 'القسم مستخدم في صفوف',
  'missing': 'القسم غير موجود',
  'all_off': 'يلزم يوم دوام واحد',
};

/// نتيجة تعديل: القائمة الجديدة، أو سبب الرفض (مفتاح في [divisionErrors]).
typedef DivisionEdit = ({List<Division>? list, String? error});

DivisionEdit _fail(String reason) => (list: null, error: reason);
DivisionEdit _ok(List<Division> list) => (list: list, error: null);

bool _sameName(String a, String b) => normalizeAcademicText(a) == normalizeAcademicText(b);

String newDivisionId([math.Random? random]) {
  final r = random ?? math.Random.secure();
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return 'div_${List.generate(10, (_) => chars[r.nextInt(chars.length)]).join()}';
}

DivisionEdit addDivision(List<Division> list, String name, {required String id}) {
  final clean = name.trim();
  if (clean.isEmpty) return _fail('empty');
  if (list.any((d) => _sameName(d.name, clean))) return _fail('duplicate');
  return _ok([...list, Division(id: id, name: clean)]);
}

DivisionEdit renameDivision(List<Division> list, String id, String name) {
  final clean = name.trim();
  if (clean.isEmpty) return _fail('empty');
  if (list.any((d) => d.id != id && _sameName(d.name, clean))) return _fail('duplicate');
  if (!list.any((d) => d.id == id)) return _fail('missing');
  return _ok([for (final d in list) d.id == id ? Division(id: d.id, name: clean, weekend: d.weekend) : d]);
}

/// أيام عطلة القسم الإضافية — `setDivisionWeekend`. لا تدخل فيها أيام عطلة المدرسة (تُطبَّق عليه
/// دائماً)، وفراغها يعني عطلة المدرسة وحدها. لا يُغلق الأسبوع كله.
DivisionEdit setDivisionWeekend(List<Division> list, String id, List<int> days, List<int> schoolWeekend) {
  final extra = _cleanDays(days).where((d) => !schoolWeekend.contains(d)).toList();
  if ({...schoolWeekend, ...extra}.length >= 7) return _fail('all_off');
  if (!list.any((d) => d.id == id)) return _fail('missing');
  return _ok([for (final d in list) d.id == id ? Division(id: d.id, name: d.name, weekend: extra) : d]);
}

/// أيام العطلة الإضافية للقسم، دون عطلة المدرسة الثابتة — `extraWeekend`.
List<int> extraWeekend(Division division, List<int> schoolWeekend) =>
    division.weekend.where((d) => !schoolWeekend.contains(d)).toList();

/// يمنع الحذف ما دامت شعبة (في أي عام) تستعمل القسم — `deleteDivision`.
DivisionEdit deleteDivision(List<Division> list, String id, Iterable<Classroom> allRooms) {
  if (allRooms.any((r) => r.divisionId == id)) return _fail('in_use');
  if (!list.any((d) => d.id == id)) return _fail('missing');
  return _ok([for (final d in list) if (d.id != id) d]);
}
