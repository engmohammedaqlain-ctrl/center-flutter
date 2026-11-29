import 'dart:convert';

import 'package:center_mobile/data/demo_data.dart';
import 'package:center_mobile/data/store.dart';
import 'package:center_mobile/data/supabase.dart';
import 'package:center_mobile/data/sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// سجل هوية المنشأة يُرفع منه ما غيّره الجهاز وحده — `identityPatch` في الويب.
///
/// السجل واحد يجمع الاسم والشعار والألوان والإعدادات. جهاز لم يسحب بعد اسماً غيّره المطور
/// كان يرفع السجل كاملاً عند تعديل إعداد واحد، فيعيد الاسم القديم فوق الجديد (مدرسة المستر
/// 11/2026: عاد اسمها «حسام الدلو»).
AppStore _store() {
  SharedPreferences.setMockInitialValues({});
  final s = AppStore.forTesting();
  injectDemoData(s);
  s.currentTenant = s.tenants.first;
  // آخر ما سحبه هذا الجهاز: الاسم القديم، والمطور غيّره في السحابة بعدها
  s.institutionName = 'حسام الدلو';
  s.extraCloud['institution_settings'] = [
    {
      'id': s.tenantId,
      'institution_type': 'school',
      'institution_name': 'حسام الدلو',
      'logo': null,
      'colors': <String, dynamic>{},
      'settings': <String, dynamic>{},
      'updated_at': '2026-11-20T10:00:00.000Z',
    },
  ];
  s.pendingSyncs.clear();
  return s;
}

Map<String, dynamic> _pending(AppStore s) =>
    s.pendingSyncs.firstWhere((p) => p.tableName == 'institution_settings').payload!;

void main() {
  tearDown(SupabaseAuth.clear);

  test('تعديل إعداد يرفع الإعدادات وحدها، بلا الاسم والشعار والألوان', () async {
    final s = _store();
    await s.setSeatReservationFee(75);

    final payload = _pending(s);
    expect(payload.keys.toSet(), {'id', 'settings', 'updated_at'});
    expect((payload['settings'] as Map)['seat_fee'], 75.0);
    // والسجل المحلي يبقى كاملاً كما يُعرض
    final row = s.extraCloud['institution_settings']!.single;
    expect(row['institution_name'], 'حسام الدلو');
  });

  test('إعداد داخل كائن الألوان يرفع الألوان وحدها', () async {
    final s = _store();
    await s.saveFeatures(enableExpenses: false);
    expect(_pending(s).keys.toSet(), {'id', 'colors', 'updated_at'});
  });

  test('تغيير الاسم يرفعه، وتعديلان متتاليان يُدمجان في رفع واحد', () async {
    final s = _store();
    await s.saveInstitution(name: 'مدرسة المستر');
    await s.setSeatReservationFee(20);

    final payload = _pending(s);
    expect(payload['institution_name'], 'مدرسة المستر');
    expect(payload.keys.toSet(), {'id', 'institution_name', 'settings', 'updated_at'});
    expect(payload.containsKey('logo'), isFalse);
  });

  test('الحمولة الجزئية: الأجزاء المطلوبة وحدها مع المعرّف والختم', () {
    final row = {'id': 't', 'institution_name': 'س', 'logo': 'x', 'colors': {}, 'settings': {}, 'updated_at': 'u'};
    expect(institutionPatch(row, {'settings'}), {'id': 't', 'settings': {}, 'updated_at': 'u'});
  });

  test('الرفع على سجل الهوية تعديلٌ بحقوله لا السجل كاملاً، ولو لم يتغير في السحابة', () async {
    final s = _store();
    // التعديل قبل الشبكة: الدمج الخلفي مع السحابة لا يخرج من الاختبار
    await s.setSeatReservationFee(75);
    s.networkEnabled = true;
    SupabaseAuth.restore(
      access: 'token',
      refresh: 'refresh',
      expiry: DateTime.now().add(const Duration(hours: 1)),
      savedClaims: {'role': 'tenant_admin', 'tenant_id': s.currentTenant!.id},
    );

    final seen = <http.Request>[];
    await http.runWithClient(
      () => s.sync.pushPendingChanges(s.tenantId!),
      () => MockClient((request) async {
        seen.add(request);
        return http.Response(request.method == 'PATCH' ? '' : '[]', request.method == 'PATCH' ? 204 : 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );

    final writes = [for (final r in seen) if (r.url.path.endsWith('/institution_settings') && r.method != 'GET') r];
    expect(writes.map((r) => r.method), ['PATCH']);
    final body = jsonDecode(writes.single.body) as Map;
    expect(body.containsKey('institution_name'), isFalse, reason: 'الاسم القديم لا يعود فوق الجديد');
    expect(body.containsKey('logo'), isFalse);
    expect((body['settings'] as Map)['seat_fee'], 75.0);
    expect(s.pendingSyncs.where((p) => p.tableName == 'institution_settings'), isEmpty);
  });
}
