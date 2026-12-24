/// تصدير بيانات الطلاب إلى Excel — منقول من `students/studentsExport.ts` (الويب 2.16.0): شعبة واحدة
/// (ملف بورقة) أو المدرسة كلها (ورقة لكل شعبة).
///
/// بنّاء الأعمدة واحد للحالتين: كل حقول الطالب المخزنة بعناوين عربية، والمعرّفات أسماء، والتواريخ
/// منسّقة. رموز دخول البوابات خارج الملف عمداً (لها كشوفها)، والأعمدة المالية لمن يملك صلاحية المالية
/// وحده، ومجاميعها من الأقساط كملف الطالب (إجمالي الرسوم، المسدّد، الباقي، المتأخر).
library;

import 'dart:math' as math;

import '../models/models.dart';
import 'balance.dart';
import 'phone.dart';
import 'timetable_model.dart' show compareSchoolRooms;
import 'xlsx_styled.dart';

typedef StudentMoney = ({double required, double paid, double remaining, double due});

class StudentExportContext {
  const StudentExportContext({required this.includeFinance, this.yearLabels = const {}, this.money = const {}});

  /// الأعمدة المالية: لمن يملك صلاحية المالية.
  final bool includeFinance;

  /// اسم العام الدراسي بمعرّفه.
  final Map<String, String> yearLabels;

  /// مجاميع أقساط كل طالب له خطة؛ من لا خطة له تُحسب ذمته من رصيده.
  final Map<String, StudentMoney> money;
}

/// مجاميع الأقساط لكل طالب، بالحساب نفسه الذي يعرضه ملف الطالب — `moneyByStudent`.
Map<String, StudentMoney> moneyByStudent(Iterable<Installment> installments, [DateTime? today]) {
  final groups = <String, List<Installment>>{};
  for (final i in installments) {
    (groups[i.studentId] ??= []).add(i);
  }
  return {for (final e in groups.entries) e.key: summarizeInstallments(e.value, today)};
}

/// من لا خطة أقساط له: ذمته رصيده السالب كما تعرضه قائمة الطلاب.
double _owedNoPlan(Student s) => math.max(0, -s.balance);

String _dmy(String? iso) => iso != null && iso.length >= 10 ? iso.substring(0, 10).split('-').reversed.join('/') : '';

String _yesNo(bool v) => v ? 'نعم' : 'لا';

String _phone(String number, String prefix) => number.trim().isEmpty ? '' : formatPhoneDisplay(number, prefix);

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _planLabels = {'full': 'دفعة كاملة', 'installments': 'تقسيط'};
const _orphanLabels = {'father': 'يتيم الأب', 'mother': 'يتيم الأم', 'both': 'يتيم الأبوين'};

String _discountText(Student s) {
  final type = s.planDiscountType;
  if (type == null || type.isEmpty || s.planDiscountValue == 0) return '';
  return type == 'percentage' ? '${trimNum(s.planDiscountValue)}%' : trimNum(s.planDiscountValue);
}

typedef StudentExportColumn = ({String header, bool finance, Object Function(Student s, StudentExportContext c) value});

StudentExportColumn _c(String header, Object Function(Student s, StudentExportContext c) value, {bool finance = false}) =>
    (header: header, finance: finance, value: value);

/// أعمدة الملف بترتيبها — `STUDENT_EXPORT_COLUMNS`. العمود الأول رقم السطر، والثاني الاسم.
final List<StudentExportColumn> studentExportColumns = [
  _c('اسم الطالب', (s, _) => s.fullName),
  _c('الجنس', (s, _) => s.gender),
  _c('هوية الطالب', (s, _) => s.nationalId),
  _c('تاريخ الميلاد', (s, _) => _dmy(s.birthDate)),
  _c('مكان الولادة', (s, _) => s.birthPlace),
  _c('الجنسية', (s, _) => s.nationality),
  _c('الصف', (s, _) => s.gradeLevel),
  _c('الشعبة', (s, _) => s.section),
  _c('العام الدراسي', (s, c) => c.yearLabels[s.academicYearId] ?? ''),
  _c('الحالة', (s, _) => studentStatusLabels[s.status] ?? s.status),
  _c('تاريخ التسجيل', (s, _) => _dmy(_iso(s.enrolledAt))),
  _c('المدرسة السابقة', (s, _) => s.previousSchool),
  _c('اسم المدرسة', (s, _) => s.schoolName),
  _c('المعدل', (s, _) => s.gpa),
  _c('جوال الطالب', (s, _) => _phone(s.phone, s.phonePrefix)),
  _c('البريد', (s, _) => s.email),
  _c('ولي الأمر', (s, _) => s.parentName),
  _c('صلة القرابة', (s, _) => s.relation),
  _c('هوية ولي الأمر', (s, _) => s.parentNationalId),
  _c('جوال ولي الأمر', (s, _) => _phone(s.parentPhone, s.parentPhonePrefix)),
  _c('جوال بديل', (s, _) => s.parentSecondaryPhone),
  _c('مهنة ولي الأمر', (s, _) => s.parentJob),
  _c('إقرار ولي الأمر', (s, _) => _yesNo(s.guardianDeclaration)),
  _c('الحي', (s, _) => s.neighborhood),
  _c('العنوان', (s, _) => s.detailedAddress),
  _c('المنطقة الأصلية', (s, _) => s.originalArea),
  _c('السكن', (s, _) => s.housingStatus),
  _c('الحالة الصحية', (s, _) => s.healthStatus),
  _c('المرض', (s, _) => s.medicalCondition),
  _c('اليتم', (s, _) => _orphanLabels[s.orphanStatus] ?? ''),
  _c('مصدر المعرفة', (s, _) => s.referralSource),
  _c('التقييم المبدئي', (s, _) => s.initialRating == 0 ? '' : s.initialRating),
  _c('إجمالي الرسوم', (s, c) => c.money[s.id]?.required ?? '', finance: true),
  _c('المسدّد', (s, c) => c.money[s.id]?.paid ?? '', finance: true),
  _c('الباقي', (s, c) => c.money[s.id]?.remaining ?? _owedNoPlan(s), finance: true),
  _c('المتأخر', (s, c) => c.money[s.id]?.due ?? _owedNoPlan(s), finance: true),
  _c('طريقة الدفع', (s, _) => _planLabels[s.paymentPlan] ?? '', finance: true),
  _c('حجز المقعد مسدّد', (s, _) => _yesNo(s.seatReservationPaid), finance: true),
  _c('حجز المقعد مخصوم', (s, _) => _yesNo(s.seatReservationDiscounted), finance: true),
  _c('خصم التفوق', (s, _) => s.academicDiscountApplied ? '${trimNum(s.academicDiscountRate)}%' : '', finance: true),
  _c('سبب الاستثناء', (s, _) => s.exceptionReason, finance: true),
  _c('خطة خاصة', (s, _) => _yesNo(s.usesCustomPlan), finance: true),
  _c('خصم الخطة', (s, _) => _discountText(s), finance: true),
  _c('سبب الخصم', (s, _) => s.planDiscountReason, finance: true),
  _c('الخصم من تاريخ', (s, _) => _dmy(s.planDiscountFrom), finance: true),
  _c('مستثنى من الحجب', (s, _) => _yesNo(s.unpaidHoldExempt), finance: true),
  _c('ملاحظات', (s, _) => s.notes),
];

Iterable<StudentExportColumn> _active(bool includeFinance) => studentExportColumns.where((c) => includeFinance || !c.finance);

List<String> studentExportHeaders(bool includeFinance) => ['#', for (final c in _active(includeFinance)) c.header];

List<List<Object?>> studentExportRows(List<Student> students, StudentExportContext ctx) {
  final cols = _active(ctx.includeFinance).toList();
  return [
    for (final (i, s) in students.indexed) [i + 1, for (final c in cols) c.value(s, ctx)],
  ];
}

/// ورقة واحدة: أسماء الطلاب بكل بياناتهم — `studentsSheet`.
StyledSheet studentsSheet(List<Student> students, StudentExportContext ctx,
        {required String title, required String tab, List<String> details = const []}) =>
    StyledSheet(
      title: title,
      tab: tab,
      details: [...details.where((d) => d.isNotEmpty), '${students.length} طالب'],
      headers: studentExportHeaders(ctx.includeFinance),
      rows: studentExportRows(students, ctx),
      landscape: true,
    );

/// اسم ورقة Excel: 31 حرفاً كحد أقصى، بلا الرموز الممنوعة، وبلا فاصلة عليا في طرفيه — `sanitizeTabName`.
String sanitizeTabName(String name, [String fallback = 'كشف']) {
  var clean = name.replaceAll(RegExp(r'[\\/*?:\[\]]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (clean.length > 31) clean = clean.substring(0, 31);
  clean = clean.replaceAll(RegExp(r"^'+|'+$"), '').trim();
  // «History» اسم محجوز في Excel
  return clean.isEmpty ? fallback : (clean.toLowerCase() == 'history' ? '$clean ' : clean);
}

/// أسماء أوراق فريدة بترتيبها: Excel يعدّ الأسماء بلا حساسية لحالة الأحرف، والمكرر يأخذ (2) و(3)
/// ضمن 31 حرفاً — `uniqueTabNames`.
List<String> uniqueTabNames(List<String> names, [String fallback = 'كشف']) {
  final used = <String>{};
  return [
    for (final raw in names)
      () {
        final base = sanitizeTabName(raw, fallback);
        var name = base;
        for (var n = 2; used.contains(name.toLowerCase()); n++) {
          final suffix = ' ($n)';
          final cut = base.length > 31 - suffix.length ? base.substring(0, 31 - suffix.length).trimRight() : base;
          name = '$cut$suffix';
        }
        used.add(name.toLowerCase());
        return name;
      }(),
  ];
}

const unassignedTab = 'بدون شعبة';
const archivedTab = 'مؤرشفون';

/// أوراق المدرسة كلها — `schoolStudentSheets`: ورقة لكل شعبة بترتيب المراحل، ثم «بدون شعبة»
/// و«مؤرشفون» إن وُجد فيهما طلاب. [rosterOf] طلاب الشعبة كقائمة الصفوف (`studentsOf`)، والمؤرشف
/// ليس من طلاب أي شعبة.
List<StyledSheet> schoolStudentSheets(
  List<Student> students,
  List<Classroom> rooms,
  List<Student> Function(Classroom room) rosterOf,
  StudentExportContext ctx,
) {
  final ordered = [...rooms]..sort(compareSchoolRooms);
  final placed = <String>{};
  final byRoom = <String, List<Student>>{};
  for (final r in ordered) {
    final list = rosterOf(r).where((s) => s.status != 'archived').toList();
    byRoom[r.id] = list;
    placed.addAll(list.map((s) => s.id));
  }
  final archived = students.where((s) => s.status == 'archived').toList();
  final unassigned = students.where((s) => s.status != 'archived' && !placed.contains(s.id)).toList();

  // شعبتان بالاسم نفسه في مرحلتين: يُسبق الاسم بالمرحلة، وما بقي مكرراً يُرقَّم
  final nameCount = <String, int>{};
  for (final r in ordered) {
    nameCount[r.name.trim()] = (nameCount[r.name.trim()] ?? 0) + 1;
  }
  final parts = <({String tab, String title, List<String> details, List<Student> list})>[
    for (final r in ordered)
      (
        tab: (nameCount[r.name.trim()] ?? 0) > 1 && r.gradeLevel.trim().isNotEmpty ? '${r.gradeLevel.trim()} ${r.name}' : r.name,
        title: 'بيانات طلاب ${r.name}',
        details: [if (r.gradeLevel.trim().isNotEmpty) 'الصف: ${r.gradeLevel.trim()}'],
        list: byRoom[r.id]!,
      ),
    if (unassigned.isNotEmpty) (tab: unassignedTab, title: 'طلاب بلا شعبة', details: const [], list: unassigned),
    if (archived.isNotEmpty) (tab: archivedTab, title: 'الطلاب المؤرشفون', details: const [], list: archived),
  ];
  final tabs = uniqueTabNames([for (final p in parts) p.tab]);
  return [
    for (final (i, p) in parts.indexed) studentsSheet(p.list, ctx, title: p.title, tab: tabs[i], details: p.details),
  ];
}

/// ورقة شعبة واحدة باسمها — `downloadSectionStudents`.
StyledSheet sectionStudentsSheet(Classroom room, List<Student> students, StudentExportContext ctx) => studentsSheet(
      students,
      ctx,
      title: 'بيانات طلاب ${room.name}',
      tab: sanitizeTabName(room.name),
      details: [if (room.gradeLevel.trim().isNotEmpty) 'الصف: ${room.gradeLevel.trim()}'],
    );
