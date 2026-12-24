import 'package:center_mobile/data/app_settings.dart';
import 'package:center_mobile/data/demo_data.dart';
import 'package:center_mobile/data/grade_publish.dart';
import 'package:center_mobile/data/permissions.dart';
import 'package:center_mobile/data/store.dart';
import 'package:center_mobile/data/sync.dart';
import 'package:center_mobile/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// حجب العلامات والمودل عن غير المسدد، والاستثناء في ملف الطالب — 20261203_moodle_hide_unpaid.sql.
void main() {
  AppStore store() {
    final s = AppStore.forTesting();
    injectDemoData(s);
    s.currentTenant = s.tenants.first;
    s.pendingSyncs.clear();
    return s;
  }

  test('خيارا المدرسة: الفارغ = لا حجب', () {
    expect(const AppSettings().gradesHideUnpaid, isFalse);
    expect(const AppSettings().moodleHideUnpaid, isFalse);
    expect(const AppSettings(extra: {'moodle_hide_unpaid': true}).moodleHideUnpaid, isTrue);
  });

  test('الاستثناء يُرفع ويُسحب مع الطالب', () {
    final s = store();
    final st = s.students.first;
    expect(st.unpaidHoldExempt, isFalse);
    s.setUnpaidHoldExempt(st.id, true);
    final payload = s.pendingSyncs.firstWhere((p) => p.tableName == 'students' && p.recordId == st.id).payload!;
    expect(payload['unpaid_hold_exempt'], isTrue);
    expect(Student.fromCloud(payload).unpaidHoldExempt, isTrue);
    expect(tableAllowedColumns['students'], contains('unpaid_hold_exempt'));
  });

  test('قرار مالي: لمن يملك الخصم والإعفاء وحده', () async {
    final s = store();
    final clerk = s.users.firstWhere((u) => u.role == 'receptionist');
    await s.setDeviceIdentity(clerk, '');
    expect(roles['receptionist']!.sections, isNot(contains('finance.discount')));
    expect(s.can('finance.discount'), isFalse);
    expect(() => s.setUnpaidHoldExempt(s.students.first.id, true), throwsA(isA<StoreException>()));
  });

  test('مهلة المودل: بلا قيمة 14، والمحفوظ بين 0 و90 (الويب 2.16.0)', () {
    expect(const AppSettings().moodleHoldGraceDays, 14);
    expect(const AppSettings(extra: {'moodle_hold_grace_days': 0}).moodleHoldGraceDays, 0);
    expect(const AppSettings(extra: {'moodle_hold_grace_days': 30}).moodleHoldGraceDays, 30);
    expect(const AppSettings(extra: {'moodle_hold_grace_days': 500}).moodleHoldGraceDays, 90);
    expect(const AppSettings(extra: {'moodle_hold_grace_days': 'x'}).moodleHoldGraceDays, 14);
    // الخانة: الفارغ لا يُحفظ (لا يعني حجباً فورياً)
    expect(parseMoodleGraceDays(''), isNull);
    expect(parseMoodleGraceDays('abc'), isNull);
    expect(parseMoodleGraceDays('-3'), isNull);
    expect(parseMoodleGraceDays('0'), 0);
    expect(parseMoodleGraceDays('7.6'), 8);
    expect(parseMoodleGraceDays('120'), 90);
  });
}
