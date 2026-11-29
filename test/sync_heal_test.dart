import 'dart:convert';

import 'package:center_mobile/data/demo_data.dart';
import 'package:center_mobile/data/store.dart';
import 'package:center_mobile/data/supabase.dart';
import 'package:center_mobile/data/sync.dart';
import 'package:center_mobile/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// فحص النقص — `healMissing` في الويب (syncHeal.test.ts): سجلات في السحابة غابت عن الجهاز أو
/// بقيت عليه بنسخة أقدم ومؤشر السحب تجاوزها، فلا يعود إليها السحب التدريجي أبداً.

Map<String, dynamic> _room(String id, String name, String stamp, String tenantId) => {
      'id': id,
      'name': name,
      'grade_level': 'عاشر',
      'capacity': 25,
      'stage_tier': 'secondary',
      'homeroom_teacher_id': null,
      'notes': '',
      'tenant_id': tenantId,
      'created_at': '2026-09-01T00:00:00.000Z',
      'updated_at': stamp,
      'server_updated_at': stamp,
    };

/// سحابة بشعب فقط: معرّفاتها وأختامها صفحاتٍ بعد آخر معرّف، وصفوفها بمعرّفاتها.
MockClient _cloud(List<Map<String, dynamic>> rooms, List<http.Request> seen) => MockClient((request) async {
      seen.add(request);
      final q = request.url.queryParameters;
      final table = request.url.pathSegments.last;
      var rows = table == 'rooms' ? rooms : const <Map<String, dynamic>>[];
      final id = q['id'] ?? '';
      if (id.startsWith('gt.')) {
        final after = id.substring(3);
        rows = [for (final r in rows) if ('${r['id']}'.compareTo(after) > 0) r];
      } else if (id.startsWith('in.(')) {
        final wanted = id.substring(4, id.length - 1).split(',').toSet();
        rows = [for (final r in rows) if (wanted.contains(r['id'])) r];
      }
      final body = q['select'] == 'id,server_updated_at'
          ? [for (final r in rows) {'id': r['id'], 'server_updated_at': r['server_updated_at']}]
          : rows;
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });

AppStore _store() {
  SharedPreferences.setMockInitialValues({});
  final store = AppStore.forTesting()..networkEnabled = true;
  injectDemoData(store);
  store.currentTenant = store.tenants.first;
  SupabaseAuth.restore(
    access: 'token',
    refresh: 'refresh',
    expiry: DateTime.now().add(const Duration(hours: 1)),
    savedClaims: {'role': 'tenant_admin', 'tenant_id': store.currentTenant!.id},
  );
  store.pendingSyncs.clear();
  return store;
}

const _old = '2026-11-01T10:00:00.000Z';
const _new = '2026-11-20T10:00:00.000Z';

void main() {
  tearDown(SupabaseAuth.clear);

  group('موعد الفحص', () {
    const now = 1000 * healFullMs;

    test('أول فحص على الجهاز كامل', () {
      expect(healMode(now, null, null), 'full');
    });

    test('قبل موعده لا شيء، إلا بالسحب اليدوي', () {
      expect(healMode(now, now + 1, now - 1000), 'none');
      expect(healMode(now, now + 1, now - 1000, force: true), 'count');
    });

    test('أسبوع بعد آخر مقارنة كاملة: كامل', () {
      expect(healMode(now, now - 1, now - healFullMs), 'full');
      expect(healMode(now, now - 1, now - healFullMs + 1), 'count');
    });

    test('المختلف ختمه والغائب يُجلبان، وما في طابور الرفع لا', () {
      final remote = [
        {'id': 'a', 'server_updated_at': _old},
        {'id': 'b', 'server_updated_at': _new},
        {'id': 'c', 'server_updated_at': _new},
        {'id': 'd', 'server_updated_at': _new},
      ];
      expect(pickHealIds(remote, {'a': _old, 'b': _old, 'd': _old}, {'d'}), ['b', 'c']);
    });
  });

  group('المقارنة الكاملة', () {
    test('تجلب الغائب عن الجهاز والقديم عليه وحدهما، ولا تُعاد قبل موعدها', () async {
      final store = _store();
      final tenantId = store.currentTenant!.id;
      store.rooms.clear();
      store.putRows('rooms', [
        {..._room('room-a', 'شعبة (أ)', _old, tenantId), 'sync_status': 'synced'},
        {..._room('room-b', 'شعبة (ب) قديمة', _old, tenantId), 'sync_status': 'synced'},
      ]..forEach((r) => r.remove('server_updated_at')));
      store.rememberServerStamps('rooms', {'room-a': _old, 'room-b': _old});

      final cloud = [
        _room('room-a', 'شعبة (أ)', _old, tenantId),
        _room('room-b', 'شعبة (ب)', _new, tenantId),
        // غابت عن الجهاز: مؤشر السحب تجاوزها
        _room('room-c', 'شعبة (ج)', _old, tenantId),
      ];
      final seen = <http.Request>[];
      final healed = await http.runWithClient(() => store.sync.healIfDue(tenantId), () => _cloud(cloud, seen));

      expect(healed, 2);
      expect(store.rooms.map((r) => r.id).toSet(), {'room-a', 'room-b', 'room-c'});
      expect(store.rooms.firstWhere((r) => r.id == 'room-b').name, 'شعبة (ب)');
      final fetched = seen.where((r) => r.url.pathSegments.last == 'rooms' && (r.url.queryParameters['id'] ?? '').startsWith('in.('));
      expect(fetched.single.url.queryParameters['id'], 'in.(room-b,room-c)', reason: 'المختلف وحده يُجلب');

      // اكتملت: الفحص التالي بعد ست ساعات، والمقارنة الكاملة بعد أسبوع
      final again = <http.Request>[];
      expect(await http.runWithClient(() => store.sync.healIfDue(tenantId), () => _cloud(cloud, again)), 0);
      expect(again, isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(store.sync.healKey(tenantId, 'full')), isNotNull);
    });

    test('تعديل لم يُرفع لا يُكتب فوقه', () async {
      final store = _store();
      final tenantId = store.currentTenant!.id;
      store.rooms.clear();
      store.putRows('rooms', [
        {..._room('room-a', 'شعبة (أ)', _old, tenantId), 'sync_status': 'synced'}..remove('server_updated_at'),
      ]);
      store.rememberServerStamps('rooms', {'room-a': _old});
      store.upsertRoom(Classroom(id: 'room-a', name: 'تعديلي', gradeLevel: 'عاشر', teacherId: ''));

      await http.runWithClient(
        () => store.sync.healIfDue(tenantId),
        () => _cloud([_room('room-a', 'نسخة السحابة', _new, tenantId)], <http.Request>[]),
      );
      expect(store.rooms.single.name, contains('تعديلي'), reason: 'لا «نسخة السحابة» فوق التعديل');
    });

    test('جدول تعذّر: يُعاد بعد نصف ساعة بما بقي وحده', () async {
      final store = _store();
      final tenantId = store.currentTenant!.id;
      final seen = <http.Request>[];
      await http.runWithClient(
        () => store.sync.healIfDue(tenantId),
        () => MockClient((request) async {
          seen.add(request);
          if (request.url.pathSegments.last == 'rooms') return http.Response('{"message":"boom"}', 400);
          return http.Response('[]', 200, headers: {'content-type': 'application/json; charset=utf-8'});
        }),
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(store.sync.healKey(tenantId, 'left')), ['rooms']);
      expect(prefs.getInt(store.sync.healKey(tenantId, 'full')), isNull, reason: 'لم تكتمل');
      final next = prefs.getInt(store.sync.healKey(tenantId, 'next'))!;
      expect(next - DateTime.now().millisecondsSinceEpoch, lessThanOrEqualTo(healRetryMs));

      // الموعد التالي: الجدول الباقي وحده
      await prefs.setInt(store.sync.healKey(tenantId, 'next'), 1);
      final retry = <http.Request>[];
      await http.runWithClient(
        () => store.sync.healIfDue(tenantId),
        () => _cloud(const [], retry),
      );
      expect({for (final r in retry) r.url.pathSegments.last}..remove('client_errors'), {'rooms'});
      expect(prefs.getStringList(store.sync.healKey(tenantId, 'left')), isNull);
    });
  });
}
