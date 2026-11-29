import 'dart:convert';

import 'package:center_mobile/data/portal.dart';
import 'package:center_mobile/data/supabase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// أسماء طلاب المعلم دفعاتٍ: قائمة واحدة لمعلم بـ 759 طالباً تجاوزت حد طول الرابط (28 ألف حرف)
/// فرفضتها السحابة، فظهرت صفوفه بلا أسماء (المستر، 11/2026).
void main() {
  tearDown(SupabaseAuth.clear);

  test('250 طالباً: ثلاث دفعات بروابط قصيرة، وكل الأسماء تصل', () async {
    final ids = {for (var i = 0; i < 250; i++) 'student-${i.toString().padLeft(4, '0')}-aaaaaaaa-bbbb-cccc-dddd'};
    final asked = <Uri>[];
    final names = await http.runWithClient(
      () => const PortalService().studentNamesByIds(ids, 'tenant-1'),
      () => MockClient((request) async {
        asked.add(request.url);
        // سحابة ترفض الرابط الطويل كما يفعل PostgREST
        if (request.url.toString().length > 16000) return http.Response('URI too long', 414);
        final list = (request.url.queryParameters['id'] ?? '').replaceFirst('in.(', '').replaceFirst(RegExp(r'\)$'), '');
        final wanted = [for (final v in list.split(',')) if (v.isNotEmpty) v.replaceAll('"', '')];
        return http.Response(
          jsonEncode([for (final id in wanted) {'id': id, 'full_name': 'طالب $id'}]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    expect(names.length, 250);
    expect(asked.where((u) => u.path.endsWith('/portal_students')), hasLength((250 / portalIdChunk).ceil()));
    expect(asked.every((u) => u.toString().length < 16000), isTrue);
  });
}
