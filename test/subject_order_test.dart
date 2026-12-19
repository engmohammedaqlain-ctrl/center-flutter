import 'package:center_mobile/data/demo_data.dart';
import 'package:center_mobile/data/store.dart';
import 'package:center_mobile/data/subject_order.dart';
import 'package:center_mobile/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// منقول من `lib/academic/__tests__/schoolOrder.test.ts` («ترتيب المواد»).
void main() {
  List<String> sorted(List<({String name, int? order})> list) =>
      [for (final s in sortSubjects(list, (s) => s.name, (s) => s.order)) s.name];

  test('المتعارف: عربي، إنجليزي، رياضيات، العلوم وفروعها، الاجتماعيات وفروعها، ثم البقية بالأبجدية', () {
    final subjects = [
      'التربية الإسلامية', 'الأحياء', 'الكيمياء', 'اللغة الإنجليزية', 'الجغرافيا', 'القرآن الكريم', 'الرياضيات',
      'التاريخ', 'الفيزياء', 'الاجتماعيات', 'التكنولوجيا', 'العلوم', 'الثقافة العلمية', 'اللغة العربية',
    ];
    expect(sorted([for (final n in subjects) (name: n, order: null)]), [
      'اللغة العربية', 'اللغة الإنجليزية', 'الرياضيات', 'العلوم', 'الفيزياء', 'الكيمياء', 'الأحياء', 'الثقافة العلمية',
      'الاجتماعيات', 'التاريخ', 'الجغرافيا', 'التربية الإسلامية', 'التكنولوجيا', 'القرآن الكريم',
    ]);
  });

  test('الكلمة بأولها لا بوسطها', () {
    expect(subjectRank('لغة عربية'), subjectRank('اللغة العربية'));
    expect(subjectRank('دراسات اجتماعية'), subjectRank('الاجتماعيات'));
    expect(subjectRank('العلوم العامة'), subjectRank('علوم'));
    expect(subjectRank('الفيزياء والكيمياء'), subjectRank('الفيزياء'));
    // «المعلومات» فيها «علوم» و«رياضية» قريبة من «رياضيات»: ليستا منهما
    expect(subjectRank('تكنولوجيا المعلومات والحاسوب'), subjectRank('مادة أخرى'));
    expect(subjectRank('تربية رياضية'), subjectRank('مادة أخرى'));
    expect(subjectRank('مهارات حياتية'), subjectRank('مادة أخرى'));
  });

  test('ما رتّبته المدرسة برقمه أولاً، ثم البقية بالمتعارف', () {
    expect(
      sorted(const [
        (name: 'اللغة العربية', order: null),
        (name: 'التربية الإسلامية', order: 0),
        (name: 'الرياضيات', order: null),
        (name: 'اللغة الإنجليزية', order: 1),
      ]),
      ['التربية الإسلامية', 'اللغة الإنجليزية', 'اللغة العربية', 'الرياضيات'],
    );
  });

  group('«تقديم» و«تأخير» في المواد', () {
    AppStore store() {
      final s = AppStore.forTesting();
      injectDemoData(s);
      s.currentTenant = s.tenants.first;
      s.subjects
        ..clear()
        ..addAll([
          SubjectItem(id: 'ar', name: 'اللغة العربية', code: ''),
          SubjectItem(id: 'is', name: 'التربية الإسلامية', code: ''),
          SubjectItem(id: 'ma', name: 'الرياضيات', code: ''),
        ]);
      s.pendingSyncs.clear();
      return s;
    }

    test('يُكتب ترتيب القائمة كلها كما تُعرض، ويُرفع', () {
      final s = store();
      expect([for (final x in s.orderedSubjects) x.id], ['ar', 'ma', 'is']);
      s.moveSubject('is', -1);
      expect([for (final x in s.orderedSubjects) x.id], ['ar', 'is', 'ma']);
      expect([for (final x in s.orderedSubjects) x.orderIndex], [0, 1, 2]);
      expect(s.pendingSyncs.where((p) => p.tableName == 'subjects').map((p) => p.payload!['order_index']).toSet(), {0, 1, 2});
      // الأولى لا تتقدم
      s.moveSubject('ar', -1);
      expect([for (final x in s.orderedSubjects) x.id], ['ar', 'is', 'ma']);
    });

    test('تعديل المادة لا يمسّ مكانها، والجديدة آخر المرتّبة', () {
      final s = store();
      s.moveSubject('is', -1);
      s.upsertSubject(SubjectItem(id: 'is', name: 'التربية الإسلامية', code: 'ISL'));
      expect(s.subjectById('is')!.orderIndex, 1);
      s.upsertSubject(SubjectItem(id: 'en', name: 'اللغة الإنجليزية', code: ''));
      expect(s.subjectById('en')!.orderIndex, 3);
      expect(s.orderedSubjects.last.id, 'en');
    });

    test('مدرسة لم ترتّب: الجديدة تأخذ مكانها المتعارف من اسمها', () {
      final s = store();
      s.upsertSubject(SubjectItem(id: 'en', name: 'اللغة الإنجليزية', code: ''));
      expect(s.subjectById('en')!.orderIndex, isNull);
      expect([for (final x in s.orderedSubjects) x.id], ['ar', 'en', 'ma', 'is']);
    });

    test('يُرفع ويُسحب', () {
      final x = SubjectItem(id: 'a', name: 'م', code: '', orderIndex: 4);
      expect(x.toCloud()['order_index'], 4);
      expect(SubjectItem.fromCloud(x.toCloud()).orderIndex, 4);
      expect(SubjectItem.fromCloud(const {'id': 'b', 'name': 'م'}).orderIndex, isNull);
    });
  });
}
