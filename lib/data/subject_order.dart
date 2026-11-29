/// ترتيب المواد — `compareSubjects` في `lib/academic/schoolOrder.ts`.
///
/// الشهادة والبوابة ودفتر العلامات بالترتيب المتعارف: عربي، إنجليزي، رياضيات، العلوم وفروعها،
/// الاجتماعيات وفروعها، ثم البقية أبجدياً. وما رتّبته المدرسة («تقديم» و«تأخير» في «المواد»،
/// `subjects.order_index`) برقمه أولاً.
library;

import 'arabic_search.dart';

/// كل كلمة في الاسم تُقارن بلا «ال» و«وال» وبلا همزات، وتطابق بأولها: «اللغة العربية» و«لغة
/// عربية» سواء، و«تكنولوجيا المعلومات» لا تُحسب علوماً، و«تربية رياضية» لا تُحسب رياضيات.
const _subjectSteps = <List<String>>[
  ['عربي', 'arab'],
  ['انجليز', 'english'],
  ['رياضيات', 'math'],
  ['علوم', 'science'],
  ['فيزياء', 'physic'],
  ['كيمياء', 'chemi'],
  ['احياء', 'biolog'],
  ['علمي'],
  ['اجتماع', 'social'],
  ['تاريخ', 'histor'],
  ['جغرافيا', 'geograph'],
];

final _marks = RegExp('[ً-ْـ]');
final _hamza = RegExp('[أإآ]');
final _split = RegExp(r'[\s\-/()،,]+');

List<String> _subjectWords(String name) => [
      for (final w in name.toLowerCase().replaceAll(_marks, '').replaceAll(_hamza, 'ا').split(_split))
        if (w.isNotEmpty)
          w.startsWith('وال') && w.length > 4
              ? w.substring(3)
              : (w.startsWith('ال') && w.length > 3 ? w.substring(2) : w),
    ];

/// رتبة المادة في الترتيب المتعارف؛ ما لا يُعرف بعدها كلها — `subjectRank`.
int subjectRank(String name) {
  final words = _subjectWords(name);
  final i = _subjectSteps.indexWhere((keys) => words.any((w) => keys.any(w.startsWith)));
  return i < 0 ? _subjectSteps.length : i;
}

/// ما رتّبته المدرسة برقمه أولاً، ثم البقية بالترتيب المتعارف، ثم بالأبجدية — `compareSubjects`.
int compareSubjects(String aName, int? aOrder, String bName, int? bOrder) {
  if ((aOrder != null) != (bOrder != null)) return aOrder != null ? -1 : 1;
  if (aOrder != null && bOrder != null && aOrder != bOrder) return aOrder - bOrder;
  final byRank = subjectRank(aName) - subjectRank(bName);
  return byRank != 0 ? byRank : compareArabicNames(aName, bName);
}

/// نسخة مرتبة من [list] بترتيب المدرسة لموادها — `sortSubjects`.
List<T> sortSubjects<T>(Iterable<T> list, String Function(T) name, int? Function(T) order) =>
    [...list]..sort((a, b) => compareSubjects(name(a), order(a), name(b), order(b)));
