import 'package:flutter/material.dart';

import '../data/divisions.dart';
import '../data/school_calendar.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/widgets.dart';

/// «الأقسام»: إضافة وتسمية وحذف، وأيام دوام كل قسم — `DivisionsModal.tsx`. من صفحة الصفوف
/// والميزة فاعلة.
Future<void> showDivisionsSheet(BuildContext context, AppStore store) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
      builder: (_) => _DivisionsSheet(store: store),
    );

const _days = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];

Future<bool> _run(BuildContext context, Future<void> Function() op) async {
  try {
    await op();
    return true;
  } on StoreException catch (e) {
    if (context.mounted) showAppSnack(context, e.message, error: true);
    return false;
  }
}

class _DivisionsSheet extends StatefulWidget {
  const _DivisionsSheet({required this.store});

  final AppStore store;

  @override
  State<_DivisionsSheet> createState() => _DivisionsSheetState();
}

class _DivisionsSheetState extends State<_DivisionsSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final store = widget.store;
    final id = newDivisionId();
    if (await _run(context, () => store.saveDivisionEdit((l) => addDivision(l, _name.text, id: id)))) _name.clear();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.settings.divisionList;
        final school = store.settings.weekend;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('الأقسام', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.heading)),
                const SizedBox(height: 4),
                const Text('لكل قسم صفوفه وأيام دوامه. عطلة المدرسة ثابتة لكل الأقسام.',
                    style: TextStyle(color: AppColors.muted, fontSize: 11.5)),
                const SizedBox(height: 12),
                Flexible(
                  child: list.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('لا أقسام', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                        )
                      : ListView(
                          shrinkWrap: true,
                          children: [
                            for (final d in list)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _DivisionRow(key: ValueKey(d.id), store: store, division: d, schoolWeekend: school),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _name,
                        decoration: const InputDecoration(hintText: 'قسم جديد', isDense: true),
                        onSubmitted: (_) => _add(),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('إضافة'),
                      onPressed: _name.text.trim().isEmpty ? null : _add,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// سطر قسم: اسمه (يُحفظ عند الخروج من الخانة)، وأيام دوامه، وحذفه.
class _DivisionRow extends StatefulWidget {
  const _DivisionRow({super.key, required this.store, required this.division, required this.schoolWeekend});

  final AppStore store;
  final Division division;
  final List<int> schoolWeekend;

  @override
  State<_DivisionRow> createState() => _DivisionRowState();
}

class _DivisionRowState extends State<_DivisionRow> {
  late final _name = TextEditingController(text: widget.division.name);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commitName();
    });
  }

  @override
  void didUpdateWidget(covariant _DivisionRow old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && old.division.name != widget.division.name) _name.text = widget.division.name;
  }

  @override
  void dispose() {
    _focus.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _commitName() async {
    final d = widget.division;
    if (_name.text.trim() == d.name) {
      _name.text = d.name;
      return;
    }
    final ok = await _run(context, () => widget.store.saveDivisionEdit((l) => renameDivision(l, d.id, _name.text)));
    if (!ok) _name.text = d.name;
  }

  Future<void> _toggleDay(int day, List<int> extra) => _run(
        context,
        () => widget.store.saveDivisionEdit((l) => setDivisionWeekend(
              l,
              widget.division.id,
              extra.contains(day) ? extra.where((x) => x != day).toList() : [...extra, day],
              widget.schoolWeekend,
            )),
      );

  Future<void> _remove() async {
    final store = widget.store;
    final d = widget.division;
    if (store.rooms.any((r) => r.divisionId == d.id)) {
      showAppSnack(context, divisionErrors['in_use']!, error: true);
      return;
    }
    final yes = await confirmSheet(context, title: 'حذف القسم', message: 'حذف «${d.name}»؟', confirmLabel: 'حذف');
    if (!yes || !mounted) return;
    await _run(context, () => store.saveDivisionEdit((l) => deleteDivision(l, d.id, store.rooms)));
  }

  @override
  Widget build(BuildContext context) {
    final extra = extraWeekend(widget.division, widget.schoolWeekend);
    final rooms = widget.store.rooms.where((r) => r.divisionId == widget.division.id).length;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _name,
                  focusNode: _focus,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  decoration: InputDecoration(isDense: true, helperText: '$rooms شعبة'),
                  onSubmitted: (_) => _focus.unfocus(),
                ),
              ),
              IconButton(
                tooltip: 'حذف',
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                onPressed: _remove,
              ),
            ],
          ),
          const SizedBox(height: 6),
          // أيام دوام القسم: الممتلئ يوم دوام، وعطلة المدرسة معطّلة
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var d = 0; d < 7; d++)
                () {
                  final schoolOff = widget.schoolWeekend.contains(d);
                  final works = !schoolOff && !extra.contains(d);
                  return FilterChip(
                    label: Text(_days[d], style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    selected: works,
                    showCheckmark: false,
                    onSelected: schoolOff ? null : (_) => _toggleDay(d, extra),
                  );
                }(),
            ],
          ),
        ],
      ),
    );
  }
}
