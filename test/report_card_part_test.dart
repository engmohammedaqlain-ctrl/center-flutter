import 'package:center_mobile/data/grading.dart';
import 'package:center_mobile/data/report_cards.dart';
import 'package:center_mobile/data/reports_data.dart' show studentAverage;
import 'package:center_mobile/models/models.dart';
import 'package:flutter_test/flutter_test.dart' hide Evaluation;

/// منقول من `evaluations/__tests__/reportCardPart.test.ts`: شهادة مكوّن واحد (الشهري أو النصفي)
/// بعلامته من وزنه.
const scheme = GradingScheme(term1: [
  GradingComponent(id: 'q', name: 'نصفي', weight: 20),
  GradingComponent(id: 'm1', name: 'شهري 1', weight: 10),
  GradingComponent(id: 'f', name: 'نهائي', weight: 70),
]);

SubjectGradeSummary row(List<({String component, double score, double max})> evals, {double fullMark = 100}) {
  final list = [
    for (final (i, e) in evals.indexed)
      Evaluation(id: 'e$i', studentId: 's', title: '', score: e.score, maxScore: e.max, term: 'term_1', componentId: e.component, subjectId: 'math'),
  ];
  final term1 = computeTermGrade(list, scheme, 'term_1', fullMark: fullMark);
  final term2 = computeTermGrade(const [], scheme, 'term_2', fullMark: fullMark);
  return SubjectGradeSummary(
    subjectId: 'math',
    subjectName: 'رياضيات',
    term1: term1,
    term2: term2,
    fullMark: fullMark,
    yearGrade: computeYearGrade(term1, term2, fullMark: fullMark),
  );
}

const ReportCardPart mid = (term2: false, name: 'نصفي');
const ReportCardPart monthly = (term2: false, name: 'شهري 1');

void main() {
  test('تبقى العلامة المستثناة ظاهرة ولا تدخل في المعدل أو الترتيب', () {
    final subject = SubjectItem.fromCloud({'id': 'extra', 'name': 'القرآن'});
    expect(subject.excludeFromAverage, isFalse);
    subject.excludeFromAverage = true;
    expect(SubjectItem.fromCloud(subject.toCloud()).excludeFromAverage, isTrue);
    final rows = buildReportCardRows([
      for (final id in ['math', 'extra'])
        for (final comp in ['q', 'm1', 'f'])
          Evaluation(id: '$id-$comp', studentId: 's', title: '', score: id == 'math' ? 80 : 10,
              maxScore: 100, term: 'term_1', componentId: comp, subjectId: id),
    ], const GradingSettings(scheme: scheme), '', (id) => id, excludeFromAverage: (id) => id == subject.id);
    ReportCardStudent card(String id, List<SubjectGradeSummary> list) =>
        ReportCardStudent(id: id, studentName: id, gradeLevel: '', section: '', rows: list, homeroomName: '');
    final student = card('a', rows);
    final extra = rows.singleWhere((r) => r.excludeFromAverage);
    expect(reportPartCell(extra, mid).pct, 10);
    expect(reportCardAverage(student, ReportCardTerms.term1), 80);
    expect(reportCardAverage(student, ReportCardTerms.both), 80);
    expect(reportCardAverage(student, ReportCardTerms.term1, part: mid), 80);
    expect(studentAverage(student, 'term_1'), 80);
    final only = card('b', [extra]);
    expect(reportCardAverage(only, ReportCardTerms.term1), isNull);
    expect(studentAverage(only, 'year'), isNull);
    expect(reportClassRanks([student, only], ReportCardTerms.term1), {'a': 1});
  });

  test('العلامة من وزن المكوّن: نصفي 30/40 بوزن 20 = 15 من 20', () {
    expect(reportPartCell(row([(component: 'q', score: 30, max: 40)]), mid), (text: '15', max: 20.0, pct: 75.0));
  });

  test('مادة من 150: شهري وزنه 10 = من 15', () {
    final cell = reportPartCell(row([(component: 'm1', score: 7, max: 10)], fullMark: 150), monthly);
    expect(cell.max, 15);
    expect(cell.text, '10.5');
  });

  test('مكوّن لم يُرصد: شرطة، ومادة بلا المكوّن: بلا علامة قصوى', () {
    final r = row([(component: 'q', score: 30, max: 40)]);
    expect(reportPartCell(r, monthly), (text: '—', max: 10.0, pct: null));
    expect(reportPartCell(r, (term2: false, name: 'غير موجود')).max, isNull);
  });

  test('قائمة المكوّنات: المرصود وحده، والمعدل والترتيب بالمكوّن', () {
    final a = ReportCardStudent(id: 'a', studentName: 'أ', gradeLevel: '', section: '', rows: [row([(component: 'q', score: 30, max: 40)])], homeroomName: '');
    final b = ReportCardStudent(id: 'b', studentName: 'ب', gradeLevel: '', section: '', rows: [row([(component: 'q', score: 36, max: 40)])], homeroomName: '');
    expect(reportCardParts([a]), [mid]);
    expect(reportCardAverage(a, ReportCardTerms.both, part: mid), 75);
    expect(reportClassRanks([a, b], ReportCardTerms.both, part: mid), {'b': 1, 'a': 2});
  });

  test('المعدل مقرّب لخانتين عشريتين، ويُطبع بلا أصفار زائدة (الويب 2.16.1)', () {
    SubjectGradeSummary scored(String id, double score) {
      final list = [
        for (final comp in ['q', 'm1', 'f'])
          Evaluation(id: '$id-$comp', studentId: 's', title: '', score: score, maxScore: 100, term: 'term_1', componentId: comp, subjectId: id),
      ];
      final term1 = computeTermGrade(list, scheme, 'term_1', fullMark: 100);
      final term2 = computeTermGrade(const [], scheme, 'term_2', fullMark: 100);
      return SubjectGradeSummary(subjectId: id, subjectName: id, term1: term1, term2: term2, fullMark: 100,
          yearGrade: computeYearGrade(term1, term2, fullMark: 100));
    }

    ReportCardStudent card(String id, List<double> scores) => ReportCardStudent(id: id, studentName: id, gradeLevel: '', section: '',
        rows: [for (final (i, s) in scores.indexed) scored('s$i', s)], homeroomName: '');
    // (90 + 85 + 80.5) / 3 = 85.1666… = 85.17
    final a = card('a', [90, 85, 80.5]);
    expect(reportCardAverage(a, ReportCardTerms.term1), 85.17);
    // 85.17 و85 كانا بالتقريب القديم 85 و85: ترتيب واحد. الآن يتقدم الأعلى.
    final b = card('b', [85, 85]);
    expect(reportClassRanks([a, b], ReportCardTerms.term1), {'a': 1, 'b': 2});
    expect(reportAvgText(85.17), '85.17');
    expect(reportAvgText(85.5), '85.5');
    expect(reportAvgText(85.0), '85');
    expect(reportAvgText(85.005), '85.01');
  });
}
