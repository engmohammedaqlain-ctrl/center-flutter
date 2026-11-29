import 'package:flutter_test/flutter_test.dart';
import 'package:center_mobile/data/payroll_calc.dart';
import 'package:center_mobile/data/staff.dart';
import 'package:center_mobile/data/sync.dart';
import 'package:center_mobile/models/models.dart';

// نفس قواعد features/finance/salaryPayments.ts في الويب: راتب الشهر يُصرف على دفعات من
// حسابات مختلفة (400 على بنك فلسطين، ثم 300 على محفظته، ثم 500 نقداً).
const month = '2026-11';

TeacherPayout pay(
  String id,
  double amount, {
  String date = '2026-11-25',
  String type = 'salary',
  String start = '2026-11-01',
  bool cancelled = false,
  String paidTo = '',
  String teacherId = 't',
}) =>
    TeacherPayout(
      id: id,
      teacherId: teacherId,
      amount: amount,
      paymentDate: date,
      payoutType: type,
      periodStart: start,
      cancelled: cancelled,
      paidTo: paidTo,
    );

PayrollEntryRow entry({String payoutId = '', double? paid, String teacherId = 't'}) => PayrollEntryRow(
      id: payrollEntryId(teacherId, month),
      teacherId: teacherId,
      month: month,
      payoutId: payoutId,
      hasSnapshot: paid != null,
      paid: paid,
    );

void main() {
  group('دفعات راتب الشهر', () {
    test('الدفعات القائمة للشهر وحده، بلا السلف والملغاة، الأقدم أولاً', () {
      final list = salaryPaymentsOf([
        pay('b', 300, date: '2026-11-28'),
        pay('a', 400, date: '2026-11-25'),
        pay('x', 500, cancelled: true),
        pay('adv', 200, type: 'advance'),
        pay('oct', 900, start: '2026-10-01'),
      ], month);
      expect(list.map((p) => p.id), ['a', 'b']);
    });

    test('لم يُصرف شيء: مفتوح', () {
      expect(salaryMonthState(null, const []), (status: 'open', paid: 0.0));
    });

    test('دفعتان من 1200: دفعات جارية بما صُرف', () {
      expect(salaryMonthState(entry(payoutId: 'b'), [pay('a', 400), pay('b', 300)]), (status: 'partial', paid: 700.0));
    });

    test('الدفعات بلغت الصافي فثُبّت: مكتمل', () {
      expect(salaryMonthState(entry(payoutId: 'c', paid: 1200), [pay('a', 400), pay('b', 300), pay('c', 500)]).status, 'paid');
    });

    test('إلغاء دفعة من شهر مكتمل يعيده دفعات جارية بباقيه', () {
      // أُلغيت دفعة الـ 300، وسطر الشهر ما زال يحمل الأخيرة
      expect(salaryMonthState(entry(payoutId: 'c', paid: 1200), [pay('a', 400), pay('c', 500)]), (status: 'partial', paid: 900.0));
    });

    test('سلفة أكلت الراتب كله: مكتمل بلا سند', () {
      expect(salaryMonthState(entry(paid: 0), const []).status, 'paid');
    });

    test('إصدار قديم ألغى الدفعة المربوطة وفكّ الربط: يبقى الشهر دفعات جارية بما بقي', () {
      expect(salaryMonthState(entry(), [pay('a', 400)]), (status: 'partial', paid: 400.0));
    });

    test('راتب صُرف قبل الكشف المفصّل بلا سطر شهر: كما صُرف', () {
      expect(salaryMonthState(null, [pay('old', 1100)]), (status: 'legacy', paid: 1100.0));
    });

    test('سند الراتب الوحيد كما كان قبل الدفعات: مكتمل', () {
      expect(salaryMonthState(entry(payoutId: 'one', paid: 1200), [pay('one', 1200)]).status, 'paid');
    });
  });

  group('الصرف مرة واحدة', () {
    test('الدفعات الجارية لا تمنع دفعة جديدة، والمكتمل والقديم يمنعان', () {
      // دفعة 400 من 1200: الباقي مفتوح
      expect(alreadyPaid([pay('a', 400)], [entry(payoutId: 'a')], month, teacherId: 't'), false);
      // اكتمل بالدفعات
      expect(alreadyPaid([pay('a', 400), pay('b', 800)], [entry(payoutId: 'b', paid: 1200)], month, teacherId: 't'), true);
      // سند راتب قديم بلا سطر
      expect(alreadyPaid([pay('old', 1100)], const [], month), true);
    });

    test('سطر الشهر من نسخة الموظف التي صُرف منها', () {
      // نسخة السنة الماضية (t0) صرفت راتب الشهر كاملاً؛ سطر النسخة الجديدة (t) بلا صرف
      final entries = [entry(teacherId: 't'), entry(teacherId: 't0', payoutId: 'a', paid: 1200)];
      expect(monthEntryOf(entries, 't', month)?.teacherId, 't0');
      expect(alreadyPaid([pay('a', 1200, teacherId: 't0')], entries, month, teacherId: 't'), true);
      // سطره هو مقدَّم متى صُرف منه
      expect(monthEntryOf([entry(teacherId: 't0'), entry(teacherId: 't', payoutId: 'b')], 't', month)?.teacherId, 't');
    });
  });

  group('إلغاء دفعة', () {
    test('يعود الشهر دفعات جارية بآخر دفعة باقية', () {
      final all = [pay('a', 400), pay('b', 300, date: '2026-11-27'), pay('c', 500, date: '2026-11-28')];
      expect(reopenAfterCancel(all[2], all), (month: month, keepPayoutId: 'b'));
      expect(reopenAfterCancel(all[0], all), (month: month, keepPayoutId: 'c'));
    });

    test('آخر دفعة تُلغى: الشهر مفتوح', () {
      final only = pay('a', 400);
      expect(reopenAfterCancel(only, [only]), (month: month, keepPayoutId: null));
    });

    test('دفعات موظف آخر لا تُحسب، والسلفة ليست راتباً', () {
      final mine = pay('a', 400);
      expect(reopenAfterCancel(mine, [mine, pay('z', 900, teacherId: 'other')]), (month: month, keepPayoutId: null));
      expect(reopenAfterCancel(pay('adv', 200, type: 'advance'), const []), isNull);
    });
  });

  group('حسابات استلام الموظف', () {
    test('ما استلم عليه من قبل، الأحدث أولاً بلا تكرار ولا ملغى', () {
      final accounts = receivingAccounts([
        pay('1', 1, paidTo: 'بنك فلسطين', date: '2026-10-25'),
        pay('2', 1, paidTo: 'محفظة جوال باي', date: '2026-11-25'),
        pay('3', 1, paidTo: 'بنك فلسطين', date: '2026-11-20'),
        pay('4', 1, paidTo: 'بال باي', date: '2026-11-27', cancelled: true),
        pay('5', 1, date: '2026-11-28'),
      ]);
      expect(accounts, ['محفظة جوال باي', 'بنك فلسطين']);
    });

    test('ملاحظة السند: الشهر، ورقم الدفعة من الثانية، وإلى أين', () {
      expect(paymentNote('11/2026', 1, 'بنك فلسطين'), 'راتب 11/2026 · إلى: بنك فلسطين');
      expect(paymentNote('11/2026', 2, 'نقداً'), 'راتب 11/2026 · دفعة 2 · إلى: نقداً');
      expect(paymentNote('11/2026', 1, null), 'راتب 11/2026');
    });
  });

  group('«إلى» في السحابة', () {
    test('يُرفع ويُسحب مع السند', () {
      final p = pay('a', 400, paidTo: 'بنك فلسطين');
      expect(p.toCloud()['paid_to'], 'بنك فلسطين');
      expect(TeacherPayout.fromCloud(p.toCloud()).paidTo, 'بنك فلسطين');
      expect(pay('b', 1).toCloud()['paid_to'], isNull);
      expect(tableAllowedColumns['teacher_payouts'], contains('paid_to'));
    });
  });
}
