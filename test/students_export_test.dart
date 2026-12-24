import 'package:center_mobile/data/students_export.dart';
import 'package:center_mobile/data/xlsx_styled.dart';
import 'package:center_mobile/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// منقول من `students/__tests__/studentsExport.test.ts` (الويب 2.16.0).
Student student(String id, {String grade = 'الخامس', String section = 'أ', String status = 'active', double balance = 0}) =>
    Student.fromCloud({
      'id': id,
      'first_name': id,
      'last_name': '',
      'full_name': 'طالب $id',
      'grade_level': grade,
      'section': section,
      'status': status,
      'balance': balance,
      'national_id': '0401234567',
      'birth_date': '2015-03-09',
      'academic_year_id': 'y1',
    });

Classroom room(String id, String name, String grade) => Classroom.fromCloud({'id': id, 'name': name, 'grade_level': grade});

void main() {
  test('الأعمدة المالية لمن يرى المالية وحده', () {
    final all = studentExportHeaders(true);
    final plain = studentExportHeaders(false);
    expect(all.first, '#');
    expect(all, containsAll(['إجمالي الرسوم', 'المسدّد', 'الباقي', 'المتأخر']));
    expect(plain, isNot(contains('الباقي')));
    expect(plain.last, 'ملاحظات');
  });

  test('السطر: رقم ثم الاسم، والتاريخ يوم/شهر/سنة، والعام باسمه، والمالية من الأقساط', () {
    final s = student('a', balance: -150);
    final noPlan = student('b', balance: -40);
    final ctx = StudentExportContext(
      includeFinance: true,
      yearLabels: const {'y1': '2026-2027'},
      money: const {'a': (required: 1000, paid: 600, remaining: 400, due: 200)},
    );
    final rows = studentExportRows([s, noPlan], ctx);
    final h = studentExportHeaders(true);
    Object? cell(int row, String header) => rows[row][h.indexOf(header)];
    expect(rows[0][0], 1);
    expect(cell(0, 'اسم الطالب'), 'طالب a');
    expect(cell(0, 'تاريخ الميلاد'), '09/03/2015');
    expect(cell(0, 'العام الدراسي'), '2026-2027');
    expect(cell(0, 'الحالة'), 'نشط');
    expect(cell(0, 'الباقي'), 400);
    expect(cell(0, 'المتأخر'), 200);
    // بلا خطة أقساط: الذمة من الرصيد السالب
    expect(cell(1, 'إجمالي الرسوم'), '');
    expect(cell(1, 'الباقي'), 40);
  });

  test('أسماء الأوراق: 31 حرفاً بلا رموز ممنوعة، وفريدة بلا حساسية للأحرف', () {
    expect(sanitizeTabName('أ/ب:ج'), 'أ ب ج');
    expect(sanitizeTabName(''), 'كشف');
    expect(sanitizeTabName('History'), 'History ');
    expect(sanitizeTabName('x' * 40).length, 31);
    expect(uniqueTabNames(['أ', 'أ', 'A', 'a']), ['أ', 'أ (2)', 'A', 'a (2)']);
  });

  test('المدرسة: ورقة لكل شعبة بترتيب المراحل، والمكرر باسم المرحلة، ثم بلا شعبة والمؤرشفون', () {
    final rooms = [room('r6', 'أ', 'السادس'), room('r5', 'أ', 'الخامس'), room('r5b', 'ب', 'الخامس')];
    final students = [
      student('1', grade: 'الخامس', section: 'أ'),
      student('2', grade: 'الخامس', section: 'ب'),
      student('3', grade: 'السادس', section: 'أ'),
      student('4', grade: 'السابع', section: 'ج'),
      student('5', grade: 'الخامس', section: 'أ', status: 'archived'),
    ];
    List<Student> rosterOf(Classroom r) =>
        students.where((s) => s.gradeLevel == r.gradeLevel && s.section == r.name).toList();
    final sheets = schoolStudentSheets(students, rooms, rosterOf, const StudentExportContext(includeFinance: false));
    expect([for (final s in sheets) s.tab], ['الخامس أ', 'ب', 'السادس أ', unassignedTab, archivedTab]);
    expect(sheets.first.rows.length, 1); // المؤرشف ليس من طلاب الشعبة
    expect(sheets[3].rows.single[1], 'طالب 4');
    expect(sheets.last.rows.single[1], 'طالب 5');
    expect(sheets.first.details.last, '1 طالب');
    // الملف يُبنى: ورقة لكل جزء
    final bytes = styledXlsx(sheets, school: 'مدرسة');
    expect(bytes.length, greaterThan(1000));
  });
}
