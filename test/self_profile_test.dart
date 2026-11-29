import 'package:center_mobile/models/models.dart';
import 'package:center_mobile/screens/self_profile.dart';
import 'package:flutter_test/flutter_test.dart';

/// «ملفي» للطالب و«بياناتي» للمعلم — `StudentSelfModal` و`TeacherSelfModal` في الويب: للاطلاع
/// وحده، بلا المالية والملاحظات والحالة الصحية، وبلا الأجر.
void main() {
  test('الطالب يرى بياناته الشخصية وحدها، والفارغ لا يُعرض', () {
    final s = Student(
      id: 's',
      fullName: 'أحمد علي',
      gradeLevel: 'السابع',
      section: 'أ',
      phone: '0599000000',
      parentName: 'علي',
      parentPhone: '0598000000',
      balance: -300,
    )
      ..nationalId = '400000000'
      ..birthDate = '2013-04-09'
      ..relation = 'أب'
      ..notes = 'ملاحظة داخلية'
      ..healthStatus = 'ربو'
      ..medicalCondition = 'حساسية';
    final rows = studentSelfRows(s, classLine: 'السابع · أ');
    final labels = [for (final r in rows) r.$1];
    expect(labels, containsAll(['الاسم', 'رقم الهوية', 'الصف', 'تاريخ الميلاد', 'ولي الأمر', 'جوال ولي الأمر']));
    final values = [for (final r in rows) r.$2].join(' | ');
    expect(values, contains('09/04/2013'));
    expect(values, contains('علي (أب)'));
    for (final hidden in ['ملاحظة داخلية', 'ربو', 'حساسية', '300']) {
      expect(values, isNot(contains(hidden)), reason: hidden);
    }
  });

  test('المعلم: بياناته بمواده بأسمائها، بلا الأجر', () {
    final rows = teacherSelfRows(
      {
        'name': 'مهند هيكل',
        'job_title': 'معلم',
        'subject_ids': ['m1', 'm2'],
        'grade_levels': ['السابع', 'الثامن'],
        'weekly_periods': 18,
        'contract_start': '2026-08-20',
        'rate': 2600,
        'pay_profile': {'session_rate': 10},
      },
      (id) => {'m1': 'الرياضيات', 'm2': 'العلوم'}[id] ?? '',
    );
    final byLabel = {for (final r in rows) r.$1: r.$2};
    expect(byLabel['المواد'], 'الرياضيات، العلوم');
    expect(byLabel['المراحل'], 'السابع، الثامن');
    expect(byLabel['النصاب'], '18 حصة أسبوعياً');
    expect(byLabel['بداية العقد'], '20/08/2026');
    expect([for (final r in rows) r.$2].join(' '), isNot(contains('2600')));
  });
}
