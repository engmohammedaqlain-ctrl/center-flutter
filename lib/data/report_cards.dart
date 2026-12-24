/// الشهادة المدرسية — المقابل لـ `ReportCardModal.tsx` و`classReportCards.ts` في الويب.
///
/// شهادة طالب، أو شهادات صف كامل دفعة واحدة (كل طالب في صفحة)، أو كشف نتائج الصف
/// بالترتيب. فصل لم تكتمل مكوّناته يُطبع بعلامته الحالية مع نجمة، فالشهادة صالحة
/// منتصف العام وآخره.
library;

import '../models/models.dart';
import 'school_calendar.dart';
import 'academic_matching.dart';
import 'subject_order.dart';
import 'attendance_days.dart';
import 'grading.dart';
import 'store.dart';

/// الفصل الأول وحده (شهادة منتصف العام) أو الفصلان ونتيجة السنة.
enum ReportCardTerms { term1, both }

class ReportCardStudent {
  const ReportCardStudent({
    required this.id,
    required this.studentName,
    this.gradeLevel = '',
    this.section = '',
    required this.rows,
    this.homeroomName = '',
    this.misses,
  });

  final String id;
  final String studentName;
  final String gradeLevel;
  final String section;
  final List<SubjectGradeSummary> rows;
  Iterable<SubjectGradeSummary> get countedRows => rows.where((r) => !r.excludeFromAverage);

  /// اسم مربي الشعبة تحت توقيعه.
  final String homeroomName;

  /// أيام الغياب والإذن في العام (`null` = لا يُطبع سطر الغياب).
  final List<({String date, String status})>? misses;
}

/// مواد الطالب بعلامة كل فصل ونتيجة السنة، بنظام علامات العام — `buildReportCardRows`.
/// درجات خارج العام المعروض لا تدخل، والمواد بترتيب المدرسة لها (ثابت: شهادات الصف تتطابق
/// موادها سطراً بسطر). [subjectOrder] رقم المادة في ترتيب المدرسة (`order_index`).
List<SubjectGradeSummary> buildReportCardRows(
  Iterable<Evaluation> evaluations,
  GradingSettings grading,
  String gradeLevel,
  String Function(String subjectId) subjectName, {
  AcademicYear? year,
  int? Function(String subjectId)? subjectOrder,
  bool Function(String subjectId)? excludeFromAverage,
}) {
  final inYear = evaluations.where((e) {
    final d = e.evaluationDate.length >= 10 ? e.evaluationDate.substring(0, 10) : e.evaluationDate;
    return year == null || d.isEmpty || (d.compareTo(year.startsOn) >= 0 && d.compareTo(year.endsOn) <= 0);
  });
  int? order(String id) => subjectOrder?.call(id);
  return subjectGradeSummaries(inYear, grading.scheme, subjectName, grading: grading, gradeLevel: gradeLevel, excludeFromAverage: excludeFromAverage)
    ..sort((a, b) => compareSubjects(a.subjectName, order(a.subjectId), b.subjectName, order(b.subjectId)));
}

/// علامة فصل للشهادة: المكتمل بعلامته، والجاري بعلامته الحالية ومعه نجمة.
({String text, bool partial, double? pct}) reportTermCell(TermGrade term) {
  if (term.components.isEmpty || term.currentAverage == null) return (text: '—', partial: false, pct: null);
  if (term.isComplete) {
    return (text: '${term.termScore.round()}', partial: false, pct: term.termScore / term.fullMark * 100);
  }
  return (text: '${(term.currentScore ?? 0).round()}*', partial: true, pct: term.currentAverage);
}

/// تقريب لخانتين عشريتين — `roundTwo` (الويب 2.16.1): 87.456 = 87.46.
double _roundTwo(double n) => (n * 100 + 1e-10).round() / 100;

double? _avg(Iterable<double> list) => list.isEmpty ? null : _roundTwo(list.reduce((a, b) => a + b) / list.length);

/// المعدل كما يُطبع: 87.45، 87.5، 87 — بلا أصفار زائدة كأرقام الويب.
String reportAvgText(num v) {
  final r = _roundTwo(v.toDouble());
  if (r == r.roundToDouble()) return '${r.round()}';
  final t = r.toStringAsFixed(2);
  return t.endsWith('0') ? t.substring(0, t.length - 1) : t;
}

/// مكوّن واحد تُطبع له الشهادة وحده (الشهري، النصفي...) — `ReportCardPart`: بفصله واسمه، فيطابق
/// نظيره في كل مادة ولو اختلف توزيعها.
typedef ReportCardPart = ({bool term2, String name});

String reportPartKey(ReportCardPart p) => '${p.term2 ? 'term_2' : 'term_1'}|${p.name}';

String reportPartTermLabel(ReportCardPart p) => p.term2 ? 'الفصل الثاني' : 'الفصل الأول';

TermGrade _termOf(SubjectGradeSummary row, bool term2) => term2 ? row.term2 : row.term1;

/// المكوّنات التي رُصد لها شيء في هذه الشهادات، بترتيب نظام العلامات — `reportCardParts`.
List<ReportCardPart> reportCardParts(List<ReportCardStudent> cards) {
  final seen = <String, ReportCardPart>{};
  for (final term2 in const [false, true]) {
    for (final card in cards) {
      for (final row in card.rows) {
        for (final res in _termOf(row, term2).components) {
          final ReportCardPart p = (term2: term2, name: res.component.name.trim());
          if (p.name.isNotEmpty && res.achievedPercent != null) seen.putIfAbsent(reportPartKey(p), () => p);
        }
      }
    }
  }
  return [...seen.values];
}

String _oneDecimal(double n) {
  final r = (n * 10).round() / 10;
  return r == r.roundToDouble() ? '${r.round()}' : '$r';
}

/// علامة مكوّن في مادة من وزنه (نصفي وزنه 20 من 100 = من 20، ومادة من 150 = من 30) — `partCell`.
/// [max] `null` = المادة بلا هذا المكوّن.
({String text, double? max, double? pct}) reportPartCell(SubjectGradeSummary row, ReportCardPart part) {
  final term = _termOf(row, part.term2);
  final res = term.components.where((r) => r.component.name.trim() == part.name).firstOrNull;
  if (res == null) return (text: '—', max: null, pct: null);
  final weights = term.components.fold<double>(0, (s, r) => s + r.component.weight);
  final total = weights > 0 ? weights : 100;
  final max = ((res.component.weight / total) * row.fullMark * 10).round() / 10;
  if (res.exempt) return (text: 'معفى', max: max, pct: null);
  final pct = res.achievedPercent;
  if (pct == null) return (text: '—', max: max, pct: null);
  return (text: _oneDecimal(pct / 100 * max), max: max, pct: pct);
}

/// العلامة القصوى كما تُطبع (20، 6.7).
String reportPartMax(double max) => _oneDecimal(max);

String reportResultText(num? pct, double passPercent) => pct == null ? '—' : (pct >= passPercent ? 'ناجح' : 'راسب');

/// معدل الفصل الأول، والثاني، والسنة على الشهادة.
({double? t1, double? t2, double? year}) reportAverages(ReportCardStudent card) => (
      t1: _avg([for (final r in card.countedRows) if (reportTermCell(r.term1).pct case final p?) p]),
      t2: _avg([for (final r in card.countedRows) if (reportTermCell(r.term2).pct case final p?) p]),
      year: _avg([for (final r in card.countedRows) if (r.yearGrade?.percent case final p?) p]),
    );

/// معدل الشهادة: مكوّن واحد، أو الفصل الأول وحده، أو معدل السنة (مقرّب لخانتين عشريتين).
double? reportCardAverage(ReportCardStudent card, ReportCardTerms terms, {ReportCardPart? part}) {
  if (part != null) {
    return _avg([for (final r in card.countedRows) if (reportPartCell(r, part).pct case final p?) p]);
  }
  final a = reportAverages(card);
  return terms == ReportCardTerms.both ? a.year : a.t1;
}

/// الترتيب على الصف بالمعدل؛ المتساويان يأخذان الترتيب نفسه.
Map<String, int> reportClassRanks(List<ReportCardStudent> cards, ReportCardTerms terms, {ReportCardPart? part}) {
  final scored = [
    for (final c in cards)
      if (reportCardAverage(c, terms, part: part) case final avg?) (id: c.id, avg: avg),
  ]..sort((a, b) => b.avg.compareTo(a.avg));
  final ranks = <String, int>{};
  for (var i = 0; i < scored.length; i++) {
    ranks[scored[i].id] = i > 0 && scored[i - 1].avg == scored[i].avg ? ranks[scored[i - 1].id]! : i + 1;
  }
  return ranks;
}

/// فصل ثانٍ رُصد له شيء: بدونه الشهادة شهادة الفصل الأول.
bool reportHasTerm2(List<ReportCardStudent> cards) =>
    cards.any((c) => c.rows.any((r) => r.term2.currentAverage != null));

/// شهادات صف أو شعبة — `loadClassReportCards`. الطالب بصفه وشعبته في العام المعروض،
/// ومن انسحب أو أُرشف لا شهادة له، ومن لا علامات له لا تُطبع له صفحة فارغة.
({List<ReportCardStudent> cards, List<String> skipped, String label}) loadClassReportCards(
  AppStore store, {
  String? roomId,
  String grade = '',
}) {
  final rooms = store.roomsInViewedYear;
  final room = roomId == null ? null : rooms.where((r) => r.id == roomId).firstOrNull;
  final gradeLevel = (room?.gradeLevel ?? grade).trim();
  final roomCache = <String, Classroom?>{};
  Classroom? roomOf(Student s) => roomCache.putIfAbsent(
        s.id,
        () => s.section.trim().isEmpty ? null : rooms.where((r) => studentBelongsToRoom(s, r)).firstOrNull,
      );

  // الشعبة تُطلب بعينها؛ الصف كله يُحصر بطلاب القسم المعروض
  final inScope = (room != null ? store.studentsInViewedYear : store.studentsInDivision).where((s) {
    if (s.status == 'withdrawn' || s.status == 'archived') return false;
    if (room != null) return roomOf(s)?.id == room.id;
    return gradeLevel.isNotEmpty && s.gradeLevel.trim().isNotEmpty && isSameGrade(s.gradeLevel, gradeLevel);
  }).toList();

  // الحضور والعلامات مجمّعة بالطالب مرة واحدة: المرور على كل الحضور وتحويل كل العلامات
  // لكل طالب كان يضاعف كلفة شهادات الصف بعدد طلابه
  final ids = {for (final s in inScope) s.id};
  final marksOf = <String, List<AttendanceMark>>{};
  for (final a in store.attendance) {
    if (ids.contains(a.studentId)) marksOf.putIfAbsent(a.studentId, () => []).add(a);
  }
  final evalsOf = <String, List<Evaluation>>{};
  for (final e in store.evaluations) {
    if (ids.contains(e.studentId)) evalsOf.putIfAbsent(e.studentId, () => []).add(e);
  }
  final prepared = (marks: marksOf, evaluations: evalsOf, sessionById: sessionMap(store.sessions));

  final cards = [for (final s in inScope) studentReportCard(store, s, room: roomOf(s), prepared: prepared)];
  return (
    cards: [for (final c in cards) if (c.rows.isNotEmpty) c],
    skipped: [for (final c in cards) if (c.rows.isEmpty) c.studentName],
    label: [gradeLevel, room?.name ?? ''].where((x) => x.isNotEmpty).join(' - '),
  );
}

/// شهادة طالب واحد بمربي شعبته وغيابه في العام المعروض.
///
/// [prepared] الحضور والعلامات مجمّعة بالطالب وخريطة الجلسات — يمرّرها من يطبع صفاً كاملاً.
ReportCardStudent studentReportCard(
  AppStore store,
  Student s, {
  Classroom? room,
  ({
    Map<String, List<AttendanceMark>> marks,
    Map<String, List<Evaluation>> evaluations,
    Map<String, ClassSession> sessionById,
  })? prepared,
}) {
  final year = store.viewedAcademicYear;
  final homeroom = room ??
      (s.section.trim().isEmpty ? null : store.roomsInViewedYear.where((r) => studentBelongsToRoom(s, r)).firstOrNull);
  final marks = prepared?.marks[s.id] ?? (prepared != null ? const <AttendanceMark>[] : store.attendance.where((a) => a.studentId == s.id));
  final misses = [
    for (final d in dailyAttendance(marks, store.sessions, calendar: store.settings.calendar, sessionById: prepared?.sessionById))
      if (d.status != 'present' &&
          (year == null || (d.date.compareTo(year.startsOn) >= 0 && d.date.compareTo(year.endsOn) <= 0)))
        d,
  ];
  return ReportCardStudent(
    id: s.id,
    studentName: s.fullName,
    gradeLevel: s.gradeLevel,
    section: s.section,
    homeroomName: homeroom == null || homeroom.teacherId.isEmpty ? '' : (store.teacherById(homeroom.teacherId)?.name ?? ''),
    misses: misses,
    rows: buildReportCardRows(
      prepared?.evaluations[s.id] ?? (prepared != null ? const <Evaluation>[] : store.evaluations.where((e) => e.studentId == s.id)),
      store.gradingForViewedYear,
      s.gradeLevel,
      (id) => store.subjectById(id)?.name ?? 'مادة',
      year: year,
      subjectOrder: (id) => store.subjectById(id)?.orderIndex,
      excludeFromAverage: (id) => store.subjectById(id)?.excludeFromAverage ?? false,
    ),
  );
}
