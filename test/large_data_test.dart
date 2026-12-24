import 'dart:convert';

import 'package:center_mobile/data/demo_data.dart';
import 'package:center_mobile/data/store.dart';
import 'package:center_mobile/data/supabase.dart';
import 'package:center_mobile/data/sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'persistence_test.dart' show FakeDisk;

/// ما يبقي التطبيق سريعاً مهما كبرت بيانات المدرسة: لا إعادة سحب بلا داعٍ، ولا بناء
/// فهرس لكل سجل غائب، ولا جدول يضيع بعد إعادة الفتح.
MockClient _cloud({List<Map<String, dynamic>> deleted = const [], List<Uri>? seen}) => MockClient((request) async {
      seen?.add(request.url);
      final rows = request.url.pathSegments.last == 'deleted_records' ? deleted : const <Map<String, dynamic>>[];
      return http.Response(jsonEncode(rows), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });

void _signIn(AppStore store) => SupabaseAuth.restore(
      access: 'token',
      refresh: 'refresh',
      expiry: DateTime.now().add(const Duration(hours: 1)),
      savedClaims: {'role': 'tenant_admin', 'tenant_id': store.currentTenant!.id},
    );

AppStore _store() {
  SharedPreferences.setMockInitialValues({});
  final store = AppStore.forTesting()..networkEnabled = true;
  injectDemoData(store);
  store.currentTenant = store.tenants.first;
  _signIn(store);
  return store;
}

Map<String, dynamic> _gone(String table, String id, String tenantId, String at) =>
    {'table_name': table, 'record_id': id, 'deleted_at': at, 'tenant_id': tenantId};

void main() {
  tearDown(SupabaseAuth.clear);

  group('تحديث أضاف أعمدة', () {
    test('بصمة إصدار 2.12 المنشور معروفة بقيمتها', () {
      // محسوبة من `main` قبل الأعمدة الجديدة: لو تغيّرت أعاد كل جهاز سحب المدرسة كلها
      expect(singleSignatureBefore, '6a9553f9');
    });

    test('يعيد جلب الجداول التي تغيّرت وحدها', () {
      const five = {'subjects', 'rooms', 'payments', 'teacher_payouts', 'expenses'};
      expect(tablesWithNewColumns(null, singleSignatureBefore), five);
      expect(tablesWithNewColumns(null, pullColumnsSignature), isEmpty);
      expect(tablesWithNewColumns(tableColumnSignatures, null), isEmpty);
      expect(tablesWithNewColumns({...tableColumnSignatures, 'rooms': 'x'}, null), {'rooms'});
      expect(tablesWithNewColumns(null, 'x'), isNull, reason: 'إصدار غير معروف: تُعاد كلها');
      expect(tablesWithNewColumns(null, null), isNull);
    });

    test('ومؤشر باقي الجداول والمحذوفات يبقى', () async {
      final store = _store();
      final tenantId = store.currentTenant!.id;
      const at = '2026-09-13T10:00:00Z';
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(store.sync.columnsSignatureKey(tenantId), singleSignatureBefore);
      for (final t in ['rooms', 'students', deletesCursor]) {
        await prefs.setString(store.sync.cursorKey(tenantId, t), at);
      }
      await http.runWithClient(() => store.sync.pullFromCloud(tenantId), () => _cloud());
      expect(prefs.getString(store.sync.cursorKey(tenantId, 'rooms')), isNull);
      expect(prefs.getString(store.sync.cursorKey(tenantId, 'students')), at);
      expect(prefs.getString(store.sync.cursorKey(tenantId, deletesCursor)), at);
    });
  });

  group('سجل المحذوفات', () {
    test('جهاز فارغ لا ينزّل القديم منه', () async {
      final tenant = _store().currentTenant!;
      final store = AppStore.forTesting()
        ..networkEnabled = true
        ..currentTenant = tenant;
      _signIn(store);
      final seen = <Uri>[];
      const last = '2026-09-13T11:00:00Z';
      await http.runWithClient(
        () => store.sync.pullFromCloud(tenant.id),
        () => _cloud(deleted: [_gone('rooms', 'old', tenant.id, last)], seen: seen),
      );
      final asked = seen.where((u) => u.pathSegments.last == 'deleted_records').toList();
      expect(asked.first.queryParameters['order'], 'deleted_at.desc');
      expect(asked.skip(1).every((u) => u.queryParameters.toString().contains('deleted_at')), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(store.sync.cursorKey(tenant.id, deletesCursor)), last);
    });

    test('يحذف من جدول لم يُفتح بعد', () async {
      final store = _store();
      final tenantId = store.currentTenant!.id;
      store.payments.clear();
      store.loadedTables.remove('payments');
      store.rememberServerStamps('payments', {'p1': '2026-09-13T10:00:00Z'});
      await http.runWithClient(
        () => store.sync.pullFromCloud(tenantId),
        () => _cloud(deleted: [_gone('payments', 'p1', tenantId, '2026-09-13T11:00:00Z')]),
      );
      expect(store.serverStamp('payments', 'p1'), isNull);
    });

    test('آلاف المعرّفات الغائبة لا تبني الفهرس لكل واحد', () {
      final store = _store();
      final one = {'id': 'e0', 'student_id': 's'};
      final rows = [for (var i = 0; i < 30000; i++) {...one, 'id': 'e$i'}];
      store.extraCloud['student_evaluations'] = rows;
      expect(store.recordOf('student_evaluations', 'e29999'), isNotNull);

      final watch = Stopwatch()..start();
      for (var i = 0; i < 5000; i++) {
        expect(store.recordOf('student_evaluations', 'missing$i'), isNull);
      }
      expect(watch.elapsedMilliseconds, lessThan(1500), reason: 'كانت دقائق ببناء الفهرس لكل معرّف');

      rows.add({...one, 'id': 'new'});
      expect(store.recordOf('student_evaluations', 'new'), isNotNull, reason: 'سجل أُضيف بعدها يظهر');
    });
  });

  group('مؤشر السحب', () {
    const at = '2026-09-13T10:00:00Z';
    const overlap = 'gt.2026-09-13T09:59:00.000Z';

    test('ثبت بعد سحب لاحق: لا يعيد آخر دقيقة مع كل سحب', () async {
      final store = _store();
      final tenantId = store.currentTenant!.id;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(store.sync.columnsSignatureKey(tenantId), pullColumnsSignature);
      await prefs.setString(store.sync.cursorKey(tenantId, 'students'), at);
      await prefs.setString(store.sync.cursorKey(tenantId, deletesCursor), at);
      var now = 0;
      store.sync.clockMs = () => now;

      Future<({String? rows, String? deletes})> pull() async {
        final seen = <Uri>[];
        await http.runWithClient(() => store.sync.pullFromCloud(tenantId), () => _cloud(seen: seen));
        String? asked(String table, String column) => seen
            .where((u) => u.pathSegments.last == table)
            .map((u) => u.queryParameters[column])
            .nonNulls
            .firstOrNull;
        return (rows: asked('students', 'server_updated_at'), deletes: asked('deleted_records', 'deleted_at'));
      }

      expect(await pull(), (rows: overlap, deletes: overlap));
      now = 60 * 1000;
      expect(await pull(), (rows: overlap, deletes: overlap));
      now = 90 * 1000;
      expect(await pull(), (rows: overlap, deletes: overlap), reason: 'قبل دقيقتين قد تكون كتابة معلّقة');
      now = 180 * 1000;
      expect(await pull(), (rows: overlap, deletes: overlap), reason: 'هذا السحب هو الذي يثبّته');
      now = 360 * 1000;
      expect(await pull(), (rows: 'gt.$at', deletes: 'gt.$at'));

      // مؤشر تحرّك: يعود التراجع حتى يثبت من جديد
      await prefs.setString(store.sync.cursorKey(tenantId, 'students'), '2026-09-13T12:00:00Z');
      expect((await pull()).rows, 'gt.2026-09-13T11:59:00.000Z');
    });
  });

  test('طلبات الدفع ووسائله وسجل الشعب تبقى بعد إعادة فتح التطبيق', () async {
    final disk = FakeDisk();
    for (final t in ['payment_requests', 'payment_methods', 'student_sections']) {
      await disk.saveTable(t, [
        {'id': '$t-1', 'student_id': 's1', 'amount': 50, 'status': 'pending', 'name': 'بنك'},
      ]);
    }
    final store = AppStore.forTesting();
    await store.bootstrap(disk);
    expect(store.pendingPaymentRequests.single.id, 'payment_requests-1');
    for (final t in ['payment_methods', 'student_sections']) {
      expect(store.recordOf(t, '$t-1'), isNotNull, reason: t);
    }
  });
}
