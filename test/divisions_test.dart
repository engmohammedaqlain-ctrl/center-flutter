import 'package:center_mobile/data/dashboard_stats.dart';
import 'package:center_mobile/data/demo_data.dart';
import 'package:center_mobile/data/divisions.dart';
import 'package:center_mobile/data/features.dart';
import 'package:center_mobile/data/school_calendar.dart';
import 'package:center_mobile/data/store.dart';
import 'package:center_mobile/models/models.dart';
import 'package:center_mobile/screens/attendance_screen.dart' show divisionWeek;
import 'package:flutter_test/flutter_test.dart';

/// منقول من `divisionScope.test.ts` و`divisionViews.test.ts` و`cashBox.test.ts` و`divisions.test.ts`
/// (الويب 2.16.2): الأقسام ومالية كل قسم، مطفأتان افتراضياً.
const boys = Division(id: 'div_b', name: 'ذكور');
const girls = Division(id: 'div_g', name: 'إناث', weekend: [6]);

Classroom room(String id, String name, String grade, [String division = '']) =>
    Classroom(id: id, name: name, gradeLevel: grade, teacherId: '', divisionId: division);

Student student(String id, String grade, String section) => Student.fromCloud(
    {'id': id, 'first_name': id, 'last_name': '', 'full_name': id, 'grade_level': grade, 'section': section, 'status': 'active'});

final rooms = [room('r1', 'أ', 'السابع', 'div_b'), room('r2', 'ب', 'السابع', 'div_g'), room('r3', 'ج', 'السابع')];

void main() {
  test('الميزتان للمطور وحده ومطفأتان افتراضياً، والمالية تحتاج الأقسام', () {
    expect(developerOnlyFeatures, containsAll(['divisions', 'divisions.cash_box']));
    expect(features['divisions']!.defaultOn, isFalse);
    expect(features['divisions.cash_box']!.defaultOn, isFalse);
    expect(resolveFeatures({'divisions.cash_box': true})['divisions.cash_box'], isFalse);
    expect(resolveFeatures({'divisions': true, 'divisions.cash_box': true})['divisions.cash_box'], isTrue);
  });

  test('قراءة الأقسام: بلا معرّف أو اسم أو المكرر يُسقط، والافتراضي لقسم موجود وحده', () {
    final list = normalizeDivisions([
      {'id': 'div_b', 'name': ' ذكور '},
      {'id': 'div_b', 'name': 'مكرر'},
      {'id': '', 'name': 'بلا معرّف'},
      {'id': 'div_g', 'name': 'إناث', 'weekend': [6, 6, 9, 'x']},
      'خطأ',
    ]);
    expect([for (final d in list) d.name], ['ذكور', 'إناث']);
    expect(list.last.weekend, [6]);
    expect(normalizeDivisionDefaults({'u1': 'div_g', 'u2': 'div_gone', 'u3': 5}, list), {'u1': 'div_g'});
  });

  test('التصفية: الشعبة بلا قسم والطالب بلا شعبة تحت «الكل» وحده', () {
    expect(identical(scopeRooms(rooms, null), rooms), isTrue);
    expect([for (final r in scopeRooms(rooms, 'div_g')) r.id], ['r2']);
    final students = [student('s1', 'السابع', 'أ'), student('s2', 'السابع', 'ب'), student('s3', 'السابع', 'ج'), student('s4', 'الثامن', 'د')];
    expect(identical(scopeStudents(students, rooms, null), students), isTrue);
    expect([for (final s in scopeStudents(students, rooms, 'div_b')) s.id], ['s1']);
    expect(divisionOfStudent(students[1], rooms), 'div_g');
    expect(divisionOfStudent(students[2], rooms), isNull);
    expect(divisionOfStudent(students[3], rooms), isNull);
  });

  test('العطلة: القسم يزيد على عطلة المدرسة ولا ينقص، ونطاق بأكثر من قسم بعطلة المدرسة', () {
    expect(weekendFor('div_g', [5], [boys, girls]), [5, 6]);
    expect(weekendFor('div_b', [5], [boys, girls]), [5]);
    expect(weekendFor(null, [5], [boys, girls]), [5]);
    expect(weekendForRooms([rooms[1]], null, [5], [boys, girls]), [5, 6]);
    expect(weekendForRooms([rooms[0], rooms[1]], null, [5], [boys, girls]), [5]);
    expect(weekendForRooms(const [], 'div_g', [5], [boys, girls]), [5, 6]);
  });

  test('المجموعات والعلامات: المشتركة بين قسمين في الاثنين، والطالب المعروف قسمه يُحكم به', () {
    final groups = [
      Group(id: 'g1', name: 'رياضيات', subjectId: 'm', teacherId: '', roomIds: ['r1', 'r2']),
      Group(id: 'g2', name: 'علوم', subjectId: 'sc', teacherId: '', roomIds: ['r1']),
      Group(id: 'g3', name: 'فن', subjectId: 'a', teacherId: '', gradeLevel: 'السابع'),
    ];
    expect([for (final g in scopeGroups(groups, rooms, 'div_g')) g.id], ['g1', 'g3']);
    final students = [student('s1', 'السابع', 'أ'), student('s2', 'السابع', 'ب'), student('x', 'التاسع', 'ز')];
    final rows = [('s1', 'g1'), ('s2', 'g1'), ('x', 'g1'), ('x', 'g2')];
    final shown = scopeByStudent(rows,
        studentOf: (r) => r.$1, groupOf: (r) => r.$2, students: students, allRooms: rooms, groups: groups, divisionId: 'div_g');
    expect(shown, [('s2', 'g1'), ('x', 'g1')]);
  });

  test('تعديل الأقسام: الاسم مطلوب وفريد، والعطلة لا تُغلق الأسبوع، والحذف ممنوع لقسم في شعبة', () {
    expect(addDivision([boys], ' ', id: 'n').error, 'empty');
    expect(addDivision([boys], 'ذكور', id: 'n').error, 'duplicate');
    expect(addDivision([boys], 'روضة', id: 'div_k').list!.last.name, 'روضة');
    expect(renameDivision([boys, girls], 'div_g', 'ذكور').error, 'duplicate');
    expect(renameDivision([boys, girls], 'div_g', 'بنات').list!.last.name, 'بنات');
    expect(renameDivision([boys], 'div_x', 'بنات').error, 'missing');
    // أيام المدرسة لا تُكتب للقسم، والأسبوع لا يُغلق
    expect(setDivisionWeekend([girls], 'div_g', [5, 6, 4], [5]).list!.single.weekend, [4, 6]);
    expect(setDivisionWeekend([girls], 'div_g', [0, 1, 2, 3, 4, 6], [5]).error, 'all_off');
    expect(deleteDivision([boys, girls], 'div_b', rooms).error, 'in_use');
    expect(deleteDivision([boys, girls, const Division(id: 'div_k', name: 'روضة')], 'div_k', rooms).list!.length, 2);
    expect(newDivisionId(), startsWith('div_'));
  });

  group('مالية القسم', () {
    Payment pay(String id, {String student = '', String division = '', double amount = 100, String method = 'cash'}) =>
        Payment(id: id, receiptNumber: id, studentId: student, amount: amount, method: method, date: DateTime(2026, 10, 1), divisionId: division);
    Expense exp(String id, {String division = ''}) =>
        Expense(id: id, category: 'x', description: '', amount: 50, expenseDate: '2026-10-02', method: 'cash', divisionId: division);
    final girlsBox = CashBoxScope('div_g', ['s_g']);
    final payments = [
      pay('p1', student: 's_g'),
      pay('p2', student: 's_b'),
      pay('p3', division: 'div_g'),
      pay('p4', division: 'div_b'),
      pay('p5'),
      // ختم قسم آخر على سند طالب لا يُخرجه من قسم طالبه
      pay('p6', student: 's_g', division: 'div_b'),
    ];

    test('سندات طلابه والمختوم بقسمه، وما بلا طالب ولا قسم تحت «الكل» وحده', () {
      expect([for (final p in boxPayments(payments, girlsBox)) p.id], ['p1', 'p3', 'p6']);
      expect([for (final e in boxExpenses([exp('e1', division: 'div_g'), exp('e2'), exp('e3', division: 'div_b')], girlsBox)) e.id], ['e1']);
      expect(identical(boxPayments(payments, null), payments), isTrue);
    });
  });

  group('المتجر', () {
    AppStore store() {
      final s = AppStore.forTesting();
      injectDemoData(s);
      s.currentTenant = s.tenants.first;
      s.pendingSyncs.clear();
      return s;
    }

    test('الميزة مطفأة: لا أقسام ولا تصفية ولا ختم', () async {
      final s = store();
      await s.saveDivisionEdit((l) => addDivision(l, 'ذكور', id: 'div_b'));
      expect(s.divisions, isEmpty);
      expect(s.activeDivisionId, isNull);
      expect(s.roomsInDivision.length, s.roomsInViewedYear.length);
      expect(s.divisionStamp, isNull);
      expect(s.activeCashBox, isNull);
    });

    test('القسم المعروض: الافتراضي للحساب، و«الكل» الصريح يغلبه، وقسم محذوف = «الكل»', () async {
      final s = store();
      s.deviceUserId ??= s.users.first.id;
      expect(s.currentUserId, isNotEmpty);
      s.currentTenant!.features = {'divisions': true, 'divisions.cash_box': true};
      await s.saveDivisionEdit((l) => addDivision(l, 'ذكور', id: 'div_b'));
      await s.saveDivisionEdit((l) => addDivision(l, 'إناث', id: 'div_g'));
      expect([for (final d in s.divisions) d.name], ['ذكور', 'إناث']);
      expect(s.activeDivisionId, isNull);
      await s.setDivisionDefault(s.currentUserId, 'div_g');
      expect(s.activeDivisionId, 'div_g');
      expect(s.divisionStamp, 'div_g');
      s.setActiveDivision(null);
      expect(s.activeDivisionId, isNull);
      s.setActiveDivision('div_b');
      expect(s.activeDivisionId, 'div_b');
      // لا شعبة في القسم: لا طلاب ولا صفوف
      expect(s.roomsInDivision, isEmpty);
      expect(s.studentsInDivision, isEmpty);
      await s.saveDivisionEdit((l) => deleteDivision(l, 'div_b', s.rooms));
      expect(s.activeDivisionId, isNull);
      expect(s.divisionDefaults.values, contains('div_g'));
    });

    test('المصروف والدخل العام يُختمان بالقسم المعروض، وسند الطالب لا يُختم', () async {
      final s = store();
      s.currentTenant!.features = {'divisions': true, 'divisions.cash_box': true};
      await s.saveDivisionEdit((l) => addDivision(l, 'إناث', id: 'div_g'));
      s.setActiveDivision('div_g');
      final e = s.addExpense(category: 'قرطاسية', description: 'ورق', amount: 20, expenseDate: '2026-10-02', method: 'cash');
      expect(s.expenses.firstWhere((x) => x.id == e.id).divisionId, 'div_g');
      s.setActiveDivision(null);
      final e2 = s.addExpense(category: 'قرطاسية', description: 'ورق', amount: 20, expenseDate: '2026-10-02', method: 'cash');
      expect(s.expenses.firstWhere((x) => x.id == e2.id).divisionId, '');
    });

    test('دفتر القسم في المالية: بلا قسم القوائم نفسها، ومع القسم سندات طلابه والمختوم به وحده', () async {
      final s = store();
      expect(identical(s.boxPaymentList, s.payments), isTrue);
      expect(identical(s.boxInstallmentList, s.installments), isTrue);
      s.currentTenant!.features = {'divisions': true, 'divisions.cash_box': true};
      await s.saveDivisionEdit((l) => addDivision(l, 'إناث', id: 'div_g'));
      final r = s.roomsInViewedYear.first;
      s.upsertRoom(r, divisionId: 'div_g');
      s.setActiveDivision('div_g');
      final ids = {for (final st in s.studentsOf(r)) st.id};
      expect(ids, isNotEmpty);
      expect(s.activeCashBox!.studentIds, containsAll(ids));
      expect(s.boxPaymentList.every((p) => p.studentId.isEmpty ? p.divisionId == 'div_g' : s.activeCashBox!.studentIds.contains(p.studentId)), isTrue);
      expect(s.boxInstallmentList.every((i) => s.activeCashBox!.studentIds.contains(i.studentId)), isTrue);
      // «القسط الجاي» لطلاب القسم وحدهم
      final day = DateTime(2000);
      final inBox = s.projectRemainingYear(today: day);
      s.setActiveDivision(null);
      expect(s.projectRemainingYear(today: day), greaterThan(inBox), reason: 'المدرسة كلها أكبر من قسم فيه شعبة');
      s.setActiveDivision('div_g');
      expect(s.projectRemainingYear(today: day), inBox);
      // «الكل»: كل الحركات من جديد
      s.setActiveDivision(null);
      expect(identical(s.boxPaymentList, s.payments), isTrue);
    });

    test('الحضور: أسبوع الشعبة بلا أيام عطلة قسمها، والشعبة بلا قسم أسبوعها كما هو', () async {
      final s = store();
      s.currentTenant!.features = {'divisions': true};
      await s.saveDivisionEdit((l) => addDivision(l, 'إناث', id: 'div_g'));
      await s.saveDivisionEdit((l) => setDivisionWeekend(l, 'div_g', [4], s.settings.weekend)); // الخميس
      final week = AppStore.schoolWeek();
      final girlsRoom = room('rg', 'ب', 'السابع', 'div_g');
      final days = divisionWeek(s, girlsRoom, week);
      expect(days.length, week.length - 1);
      expect(days.any((d) => d.date.weekday == DateTime.thursday), isFalse);
      expect(identical(divisionWeek(s, room('rx', 'ج', 'السابع'), week), week), isTrue);
      s.currentTenant!.features = {};
      expect(identical(divisionWeek(s, girlsRoom, week), week), isTrue);
    });

    test('اللوحة بقسم: أرقام الطلاب للقسم والمالية للمدرسة', () {
      final s = store();
      DashboardStats build(List<Student> students) => buildDashboard(
            today: '2026-10-05',
            students: students,
            rooms: s.roomsInViewedYear,
            sessions: const [],
            attendance: const [],
            installments: s.installments,
            payments: s.payments,
            calendar: const [],
          );
      final full = build(s.students);
      final own = build(s.students.take(1).toList());
      final merged = withSchoolFinance(own, full);
      expect(merged.activeStudents, own.activeStudents);
      expect(merged.overdueTotal, full.overdueTotal);
      expect(merged.debtors, full.debtors);
    });
  });
}
