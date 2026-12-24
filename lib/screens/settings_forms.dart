import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/academic_matching.dart';
import '../data/pay_terms.dart';
import '../data/permissions.dart';
import '../data/phone.dart';
import '../data/store.dart';
import '../data/teacher_salary.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/form_layout.dart';
import '../widgets/widgets.dart';

// نماذج الإعدادات — صفحات كاملة بتخطيط نموذج تسجيل الطالب: أقسام بعنوان وخط،
// والحقول القصيرة متجاورة، والحفظ ثابت أسفل الشاشة، والنواقص تحت حقولها.

const _gap = SizedBox(height: 12);

AppBar _formBar(String title) => AppBar(
      title: Text(title),
      titleTextStyle: const TextStyle(fontFamily: AppText.family, color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
    );

Widget _denied(AppStore store, String title) => Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: Text(title)),
      body: NoAccess(section: 'settings', roleName: store.roleName),
    );

/// زر الحذف في آخر النموذج: كامل العرض بلون التحذير، بعيداً عن زر الحفظ.
class _DeleteButton extends StatelessWidget {
  const _DeleteButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: SizedBox(
        width: double.infinity,
        height: 44,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppColors.dangerBorder),
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(Corner.field))),
          ),
          icon: const Icon(Icons.delete_outline, size: 18),
          label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          onPressed: onPressed,
        ),
      ),
    );
  }
}

/// اختيار متعدد بشكل شارة: إطار بلون العمليات وعلامة صح حين يُختار.
Widget _choiceChip(String label, bool on, VoidCallback onTap) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(Corner.box),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Corner.box),
        color: on ? AppColors.amberSoft : Colors.white,
        border: Border.all(color: on ? AppColors.amber : AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (on) ...[
            Icon(Icons.check, size: 14, color: AppColors.amber),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: on ? AppColors.amber : AppColors.text),
          ),
        ],
      ),
    ),
  );
}

// ═══ المدرس ═════════════════════════════════════════════════════════════════

class TeacherFormScreen extends StatefulWidget {
  const TeacherFormScreen({super.key, this.teacher});

  final Teacher? teacher;

  @override
  State<TeacherFormScreen> createState() => _TeacherFormScreenState();
}

class _TeacherFormScreenState extends State<TeacherFormScreen> {
  late final _parsed = parsePhoneAndPrefix(widget.teacher?.phone);
  late final name = TextEditingController(text: widget.teacher?.name ?? '');
  late final phone = TextEditingController(text: _parsed.number);
  late String prefix = _parsed.prefix;
  late final nationalId = TextEditingController(text: widget.teacher?.nationalId ?? '');
  late final portalCode = TextEditingController(
    text: (widget.teacher?.portalCode.isNotEmpty ?? false) ? widget.teacher!.portalCode : AppStore.instance.newPortalCode(),
  );
  late final rate = TextEditingController(text: trimNum(widget.teacher?.rate ?? 70));
  late final List<String> subjectIds = [...?widget.teacher?.subjectIds];
  // البيانات الوظيفية — `profileOf`
  late final jobTitle = TextEditingController(text: widget.teacher?.jobTitle ?? '');
  late final specialization = TextEditingController(text: widget.teacher?.specialization ?? '');
  late final graduationYear = TextEditingController(text: widget.teacher?.graduationYear?.toString() ?? '');
  late final List<String> gradeLevels = [...?widget.teacher?.gradeLevels];
  late String contractStart = widget.teacher?.contractStart ?? '';
  late String birthDate = widget.teacher?.birthDate ?? '';
  late bool perLesson = widget.teacher?.payProfile?['per_lesson'] == true;
  // النصاب: حصصه بالأسبوع — `weekly_periods`
  late final weekly = TextEditingController(
    text: (widget.teacher?.weeklyPeriods ?? 0) > 0 ? widget.teacher!.weeklyPeriods!.floor().toString() : '',
  );
  // «المزيد» مفتوح إن كان فيه شيء — كالويب
  late bool more = (widget.teacher?.graduationYear ?? 0) > 0 ||
      (widget.teacher?.birthDate ?? '').isNotEmpty ||
      (widget.teacher?.contractStart ?? '').isNotEmpty ||
      (widget.teacher?.weeklyPeriods ?? 0) > 0;
  final errors = FieldErrors();
  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    // حساب قديم يحمل اسم مادة واحدة بلا معرّفات — تُختار مادته
    final t = widget.teacher;
    if (subjectIds.isEmpty && (t?.subject ?? '').isNotEmpty) {
      subjectIds.addAll(StoreScope.of(context).subjects.where((s) => s.name == t!.subject).map((s) => s.id));
    }
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    nationalId.dispose();
    portalCode.dispose();
    rate.dispose();
    jobTitle.dispose();
    specialization.dispose();
    graduationYear.dispose();
    weekly.dispose();
    super.dispose();
  }

  Future<void> _pickDate(String current, ValueChanged<String> onPicked) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: parseIsoDate(current) ?? now,
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => onPicked(isoDate(picked)));
  }

  Widget _dateField(String value, ValueChanged<String> onPicked) => InkWell(
        onTap: () => _pickDate(value, onPicked),
        child: InputDecorator(
          decoration: InputDecoration(
            suffixIcon: value.isEmpty
                ? const Icon(Icons.event_outlined, size: 18)
                : IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: () => setState(() => onPicked('')),
                  ),
          ),
          child: Text(value.isEmpty ? '—' : value, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
        ),
      );

  void _save() {
    final store = StoreScope.of(context);
    // الراتب لا يُعرض في النموذج (كويب): عند التعديل يُحفظ كما كان، وعند الإضافة صفر.
    final rateValue = widget.teacher?.rate ?? 0.0;
    // «معلم حصة» جزء من الأجر: يسري من هذا الشهر كأي تغيير أجر
    final prev = widget.teacher;
    final weeklyN = int.tryParse(digitsOnly(weekly.text)) ?? 0;
    final weeklyValue = weeklyN > 0 ? weeklyN.toDouble() : null;
    final month = monthKeyOf(DateTime.now());
    var payProfile = prev?.payProfile;
    var salaryHistory = prev?.salaryHistory ?? const <Map<String, dynamic>>[];
    var contract = prev?.contractType ?? '';
    var rateOut = rateValue;
    final perLessonOn = store.isFeatureOn('payroll.per_lesson') && store.can('finance.expenses');
    // «معلم حصة» يُكتب حين يتغيّر وحده، فلا يُلمس أجر من لا يراه
    if (perLessonOn && (prev?.payProfile?['per_lesson'] == true) != perLesson) {
      if (prev == null) {
        payProfile = perLesson ? {'per_lesson': true} : null;
      } else {
        final u = payUpdate(prev, payInputOf(prev).copyWith(perLesson: perLesson), month, weeklyPeriods: weeklyValue);
        payProfile = u['pay_profile'] as Map<String, dynamic>?;
        contract = '${u['contract_type'] ?? ''}';
        rateOut = (u['payment_rate'] as num?)?.toDouble() ?? rateOut;
        salaryHistory = (u['salary_history'] as List<Map<String, dynamic>>?) ?? salaryHistory;
      }
    } else if (prev != null && (prev.weeklyPeriods ?? 0) != (weeklyValue ?? 0)) {
      // النصاب من شروط الأجر: تغيّره وحده يُسجَّل كي لا يُعاد حساب شهر سابق به
      final u = payUpdate(prev, payInputOf(prev), month, weeklyPeriods: weeklyValue);
      salaryHistory = (u['salary_history'] as List<Map<String, dynamic>>?) ?? salaryHistory;
    }
    final idDigits = digitsOnly(nationalId.text);
    final number = digitsOnly(phone.text);
    final gradYear = int.tryParse(digitsOnly(graduationYear.text));
    setState(() {
      errors
        ..reset()
        ..check('name', name.text.trim().isEmpty, 'يرجى إدخال اسم المعلم')
        ..check('phone', number.isEmpty, 'يرجى إدخال رقم جوال المعلم')
        ..check('nationalId', idDigits.isNotEmpty && idDigits.length != 9, 'رقم الهوية يجب أن يتكون من 9 أرقام')
        // البوابة تقبل 6 أرقام وحدها: كلمة بغير ذلك تُنشئ حساباً لا يدخل
        ..check(
          'portalCode',
          store.isFeatureOn('portal.teacher') && digitsOnly(portalCode.text).isNotEmpty && digitsOnly(portalCode.text).length != 6,
          'كلمة المرور 6 أرقام',
        )
        ..check(
          'graduationYear',
          gradYear != null && !(gradYear >= 1950 && gradYear <= DateTime.now().year + 1),
          'سنة التخرج غير صحيحة',
        );
    });
    if (errors.report(context)) return;

    try {
      final names = store.subjectsInViewedYear.where((s) => subjectIds.contains(s.id)).map((s) => s.name).toList();
      store.upsertTeacher(
        Teacher(
          id: widget.teacher?.id ?? store.newId(),
          name: name.text.trim(),
          phone: combinePhoneAndPrefix(number, prefix),
          subject: names.isEmpty ? '' : names.first,
          rate: rateOut,
          email: widget.teacher?.email ?? '',
          notes: widget.teacher?.notes ?? '',
          nationalId: idDigits,
          portalCode: digitsOnly(portalCode.text),
          subjectIds: [...subjectIds],
          jobTitle: jobTitle.text.trim(),
          specialization: specialization.text.trim(),
          graduationYear: gradYear,
          gradeLevels: [...gradeLevels],
          contractType: contract,
          contractStart: contractStart,
          birthDate: birthDate,
          // النموذج لا يعرضها: تبقى كما هي، فلا يمحو حفظ البيانات أجر المعلم ونصابه
          weeklyPeriods: weeklyValue,
          payProfile: payProfile,
          salaryHistory: salaryHistory,
        ),
      );
      showAppSnack(context, widget.teacher == null ? 'تمت إضافة المعلم' : 'تم حفظ بيانات المعلم');
      Navigator.pop(context);
    } on StoreException catch (e) {
      showAppSnack(context, e.message, error: true);
    }
  }

  Future<void> _delete() async {
    final store = StoreScope.of(context);
    final ok = await confirmSheet(
      context,
      title: 'حذف المعلم',
      message: 'سيتم فك ارتباط المعلم بالمواد والشعب وحذف بياناته نهائياً.',
      confirmLabel: 'تأكيد الحذف',
    );
    if (!ok || !mounted) return;
    try {
      store.deleteTeacher(widget.teacher!.id);
      showAppSnack(context, 'تم حذف المعلم');
      Navigator.pop(context);
    } on StoreException catch (e) {
      showAppSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final editing = widget.teacher != null;
    final title = editing ? 'تعديل بيانات: ${widget.teacher!.name}' : 'إضافة معلم جديد';
    if (!store.can('settings')) return _denied(store, title);
    final target = phoneTargetLength(prefix);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _formBar(title),
      bottomNavigationBar: FormActionBar(label: editing ? 'حفظ التعديلات' : 'إضافة المعلم', onSave: _save),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            // ── ١. بيانات المدرس ─────────────────────────────────────────────
            const FormSection(icon: Icons.badge_outlined, title: 'بيانات المعلم', note: 'الحقول ذات * مطلوبة'),
            FieldLabel('اسم المعلم', key: errors.key('name'), requiredField: true),
            TextField(
              controller: name,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (errors.clear('name')) setState(() {});
              },
              decoration: InputDecoration(hintText: 'مثال: أ. محمد العلي', errorText: errors['name']),
            ),
            _gap,
            FieldLabel('رقم الجوال', key: errors.key('phone'), requiredField: true),
            // الرقم يُقرأ من اليسار: المقدمة أولاً ثم بقيته، كنموذج الطالب
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 92,
                    child: AppDropdown<String>(
                      value: prefix,
                      items: phonePrefixOptions(prefix).map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                      onChanged: (v) => setState(() => prefix = v ?? prefix),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      // نفس خانة جوال الطالب: أي صيغة تُلصق تضبط المقدمة
                      onChanged: (raw) {
                        final next = normalizePhoneInput(raw, prefix);
                        if (phone.text != next.number) {
                          phone.value = TextEditingValue(
                            text: next.number,
                            selection: TextSelection.collapsed(offset: next.number.length),
                          );
                        }
                        if (errors.clear('phone') || next.prefix != prefix) setState(() => prefix = next.prefix);
                      },
                      style: const TextStyle(fontSize: 13.5, letterSpacing: 0.8),
                      decoration: InputDecoration(hintText: '$target أرقام', errorText: errors['phone']),
                    ),
                  ),
                ],
              ),
            ),
            // ── ٢. دخول البوابة ─────────────────────────────────────────────
            const FormSection(icon: Icons.vpn_key_outlined, title: 'دخول بوابة المعلم'),
            FieldPair(
              start: [
                FieldLabel('رقم الهوية', key: errors.key('nationalId')),
                TextField(
                  controller: nationalId,
                  keyboardType: TextInputType.number,
                  maxLength: 9,
                  onChanged: (_) {
                    if (errors.clear('nationalId')) setState(() {});
                  },
                  decoration: InputDecoration(hintText: '9 أرقام', counterText: '', errorText: errors['nationalId']),
                ),
              ],
              end: [
                const FieldLabel('رمز الدخول'),
                TextField(
                  controller: portalCode,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]'))],
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                  decoration: InputDecoration(
                    hintText: '6 أرقام',
                    counterText: '',
                    suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    suffixIcon: IconButton(
                      tooltip: 'توليد رمز جديد',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      icon: Icon(Icons.autorenew, size: 18, color: AppColors.amber),
                      onPressed: () => setState(() => portalCode.text = store.newPortalCode()),
                    ),
                  ),
                ),
              ],
            ),

            // ── ٣. البيانات الوظيفية ─────────────────────────────────────────
            const FormSection(icon: Icons.work_outline, title: 'البيانات الوظيفية'),
            FieldPair(
              start: [
                const FieldLabel('الوظيفة'),
                TextField(controller: jobTitle, decoration: const InputDecoration(hintText: 'معلم')),
              ],
              end: [
                const FieldLabel('التخصص'),
                TextField(controller: specialization),
              ],
            ),
            if (store.isFeatureOn('payroll.per_lesson') && store.can('finance.expenses')) ...[
              _gap,
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('معلم حصة', style: TextStyle(fontSize: 13)),
                subtitle: const Text('أجره حصصه: يُرصد عددها كل يوم بدل الحضور والغياب', style: TextStyle(fontSize: 11.5)),
                value: perLesson,
                onChanged: (v) => setState(() => perLesson = v),
              ),
            ],
            _gap,
            const FieldLabel('المراحل'),
            Builder(builder: (context) {
              // مراحل المدرسة بترتيبها، ثم مراحل الشعب غير المسجلة في الرسوم
              final grades = <String>[];
              for (final g in [
                ...store.gradeFeesInViewedYear.map((g) => g.gradeName),
                ...store.roomsInViewedYear.map((r) => r.gradeLevel),
                ...gradeLevels,
              ]) {
                final t = g.trim();
                if (t.isNotEmpty && !grades.contains(t)) grades.add(t);
              }
              return Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final g in grades)
                    _choiceChip(g, gradeLevels.contains(g), () {
                      setState(() => gradeLevels.contains(g) ? gradeLevels.remove(g) : gradeLevels.add(g));
                    }),
                ],
              );
            }),

            _gap,
            InkWell(
              onTap: () => setState(() => more = !more),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    AnimatedRotation(
                      turns: more ? 0.5 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: const Icon(Icons.expand_more, size: 18, color: AppColors.muted),
                    ),
                    const SizedBox(width: 4),
                    const Text('المزيد', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.muted)),
                  ],
                ),
              ),
            ),
            if (more) ...[
              FieldPair(
                start: [
                  FieldLabel('سنة التخرج', key: errors.key('graduationYear')),
                  TextField(
                    controller: graduationYear,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]'))],
                    onChanged: (_) {
                      if (errors.clear('graduationYear')) setState(() {});
                    },
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                    decoration: InputDecoration(hintText: '2015', counterText: '', errorText: errors['graduationYear']),
                  ),
                ],
                end: [
                  const FieldLabel('تاريخ الميلاد'),
                  _dateField(birthDate, (v) => birthDate = v),
                ],
              ),
              _gap,
              FieldPair(
                start: [
                  const FieldLabel('بداية العقد'),
                  _dateField(contractStart, (v) => contractStart = v),
                ],
                end: [
                  const FieldLabel('النصاب (حصصه بالأسبوع)'),
                  TextField(
                    controller: weekly,
                    keyboardType: TextInputType.number,
                    maxLength: 2,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]'))],
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                    decoration: const InputDecoration(hintText: '18', counterText: ''),
                  ),
                ],
              ),
            ],

            // ── ٤. المواد ───────────────────────────────────────────────────
            const FormSection(icon: Icons.menu_book_outlined, title: 'المواد التي يدرّسها'),
            if (store.subjectsInViewedYear.isEmpty)
              const Text(
                'لا توجد مواد بعد — أضفها من تبويب «المواد».',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in store.subjectsInViewedYear)
                    _choiceChip(s.name, subjectIds.contains(s.id), () {
                      setState(() {
                        if (subjectIds.contains(s.id)) {
                          subjectIds.remove(s.id);
                        } else {
                          subjectIds.add(s.id);
                        }
                      });
                    }),
                ],
              ),

            if (editing) _DeleteButton(label: 'حذف المعلم', onPressed: _delete),
          ],
        ),
      ),
    );
  }
}

// ═══ المادة ═════════════════════════════════════════════════════════════════

class SubjectFormScreen extends StatefulWidget {
  const SubjectFormScreen({super.key, this.subject});

  final SubjectItem? subject;

  @override
  State<SubjectFormScreen> createState() => _SubjectFormScreenState();
}

class _SubjectFormScreenState extends State<SubjectFormScreen> {
  late final name = TextEditingController(text: widget.subject?.name ?? '');
  late final code = TextEditingController(text: widget.subject?.code ?? '');
  late final description = TextEditingController(text: widget.subject?.description ?? '');
  /// فارغة = كل المراحل (كالويب).
  late List<String> selectedGrades = [
    for (final g in (widget.subject?.gradeLevels ?? const <String>[]))
      if (g.trim().isNotEmpty && g.trim() != generalGradeLabel) g.trim(),
  ];
  late bool excludeFromAverage = widget.subject?.excludeFromAverage ?? false;
  bool _seededGrades = false;
  final errors = FieldErrors();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seededGrades) return;
    _seededGrades = true;
    final s = widget.subject;
    if (s == null) return;
    if (selectedGrades.isNotEmpty) return;
    // توافق العمود القديم: مرحلة واحدة غير عامة
    final legacy = s.gradeLevel.trim();
    if (legacy.isNotEmpty && legacy != generalGradeLabel) {
      selectedGrades = [legacy];
    }
  }

  @override
  void dispose() {
    name.dispose();
    code.dispose();
    description.dispose();
    super.dispose();
  }

  void _save() {
    final store = StoreScope.of(context);
    setState(() {
      errors
        ..reset()
        ..check('name', name.text.trim().isEmpty, 'يرجى إدخال اسم المادة');
    });
    if (errors.report(context)) return;
    final grades = normalizeSubjectGrades(selectedGrades);
    try {
      store.upsertSubject(
        SubjectItem(
          id: widget.subject?.id ?? store.newId(),
          name: name.text.trim(),
          code: code.text.trim(),
          gradeLevel: grades.isEmpty ? generalGradeLabel : grades.first,
          gradeLevels: grades,
          excludeFromAverage: excludeFromAverage,
          description: description.text.trim(),
        ),
      );
      showAppSnack(context, widget.subject == null ? 'تمت إضافة المادة' : 'تم حفظ المادة');
      Navigator.pop(context);
    } on StoreException catch (e) {
      showAppSnack(context, e.message, error: true);
    }
  }

  Future<void> _delete() async {
    final store = StoreScope.of(context);
    final ok = await confirmSheet(
      context,
      title: 'حذف المادة',
      message: 'هل تريد حذف مادة «${widget.subject!.name}» نهائياً؟',
      confirmLabel: 'حذف',
    );
    if (!ok || !mounted) return;
    try {
      store.deleteSubject(widget.subject!.id);
      showAppSnack(context, 'تم حذف المادة');
      Navigator.pop(context);
    } on StoreException catch (e) {
      showAppSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final editing = widget.subject != null;
    final title = editing ? 'تعديل مادة: ${widget.subject!.name}' : 'إضافة مادة دراسية';
    if (!store.can('settings')) return _denied(store, title);

    final grades = <String>{
      ...store.gradeFeesInViewedYear.map((g) => g.gradeName),
      ...store.roomsInViewedYear.map((r) => r.gradeLevel),
      ...selectedGrades,
    }.where((g) => g.trim().isNotEmpty && g.trim() != generalGradeLabel).toList();
    final allGrades = selectedGrades.isEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _formBar(title),
      bottomNavigationBar: FormActionBar(label: editing ? 'حفظ التعديلات' : 'إضافة المادة', onSave: _save),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const FormSection(icon: Icons.menu_book_outlined, title: 'بيانات المادة', note: 'الحقول ذات * مطلوبة'),
            FieldLabel('اسم المادة الدراسية', key: errors.key('name'), requiredField: true),
            TextField(
              controller: name,
              onChanged: (_) {
                if (errors.clear('name')) setState(() {});
              },
              decoration: InputDecoration(hintText: 'مثال: الرياضيات، الفيزياء...', errorText: errors['name']),
            ),
            _gap,
            const FieldLabel('رمز المادة'),
            TextField(
              controller: code,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(hintText: 'MATH-1'),
            ),
            _gap,
            Row(
              children: [
                const Expanded(child: FieldLabel('المراحل الدراسية')),
                if (!allGrades)
                  Text(
                    '${selectedGrades.length} مرحلة محدّدة',
                    style: const TextStyle(color: AppColors.muted, fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _choiceChip('كل المراحل', allGrades, () {
                  setState(() => selectedGrades = []);
                }),
                for (final g in grades)
                  _choiceChip(g, selectedGrades.contains(g), () {
                    setState(() {
                      if (selectedGrades.contains(g)) {
                        selectedGrades = [...selectedGrades]..remove(g);
                      } else {
                        selectedGrades = [...selectedGrades, g];
                      }
                    });
                  }),
              ],
            ),
            _gap,
            CheckboxListTile(
              value: excludeFromAverage,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('استثناء المادة من المعدل'),
              subtitle: const Text('تظهر علامتها في الشهادة دون أن تؤثر على المعدل أو الترتيب.'),
              onChanged: (v) => setState(() => excludeFromAverage = v ?? false),
            ),
            const FieldLabel('وصف أو ملاحظات'),
            TextField(
              controller: description,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'ملاحظات توضيحية عن المنهاج...'),
            ),
            if (editing) _DeleteButton(label: 'حذف المادة', onPressed: _delete),
          ],
        ),
      ),
    );
  }
}

// ═══ المرحلة الدراسية ورسومها ═══════════════════════════════════════════════

class GradeFeeFormScreen extends StatefulWidget {
  const GradeFeeFormScreen({super.key, this.fee});

  final GradeFee? fee;

  @override
  State<GradeFeeFormScreen> createState() => _GradeFeeFormScreenState();
}

class _GradeFeeFormScreenState extends State<GradeFeeFormScreen> {
  late final name = TextEditingController(text: widget.fee?.gradeName ?? '');
  late final monthly = TextEditingController(text: widget.fee == null ? '' : trimNum(widget.fee!.monthlyFee));
  final section = TextEditingController();
  late String tier = educationalStageTiers.containsKey(widget.fee?.tier) ? widget.fee!.tier : 'secondary';
  final errors = FieldErrors();

  @override
  void dispose() {
    name.dispose();
    monthly.dispose();
    section.dispose();
    super.dispose();
  }

  void _save() {
    final store = StoreScope.of(context);
    final editing = widget.fee != null;
    final value = double.tryParse(monthly.text.trim());
    setState(() {
      errors
        ..reset()
        ..check('name', name.text.trim().isEmpty, 'يرجى إدخال اسم المرحلة الدراسية');
      if (!editing) {
        errors.check('fee', value == null || value < 0, 'يرجى إدخال رسم شهري صحيح');
      }
    });
    if (errors.report(context)) return;

    final f = widget.fee;
    try {
      if (f == null) {
        store.addGradeFee(
          GradeFee(
            id: store.newId(),
            gradeName: name.text.trim(),
            monthlyFee: value ?? 0,
            tier: tier,
            isCustom: true,
            orderIndex: store.gradeFeesInViewedYear.length + 1,
          ),
          initialSection: section.text.trim(),
        );
      } else {
        store.updateGradeFee(
          GradeFee(
            id: f.id,
            gradeName: name.text.trim(),
            monthlyFee: f.monthlyFee,
            tier: tier,
            orderIndex: f.orderIndex,
            isCustom: f.isCustom,
            // لا تُمسّ خطة الأقساط وتواريخ الفصلين من نموذج الاسم/الرسم
            term1Start: f.term1Start,
            term1End: f.term1End,
            term2Start: f.term2Start,
            term2End: f.term2End,
            planItems: f.planItems,
            feeMode: f.feeMode,
            createdAt: f.createdAt,
          ),
        );
      }
      showAppSnack(context, f == null ? 'تمت إضافة المرحلة الدراسية' : 'تم حفظ المرحلة');
      Navigator.pop(context);
    } on StoreException catch (e) {
      showAppSnack(context, e.message, error: true);
    }
  }

  Future<void> _delete() async {
    final store = StoreScope.of(context);
    final f = widget.fee!;
    final ok = await confirmSheet(
      context,
      title: 'حذف المرحلة',
      message: 'هل أنت متأكد من حذف مرحلة «${f.gradeName}»؟',
      confirmLabel: 'حذف',
    );
    if (!ok || !mounted) return;
    try {
      store.deleteGradeFee(f);
      showAppSnack(context, 'تم حذف المرحلة');
      Navigator.pop(context);
    } on StoreException catch (e) {
      showAppSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final editing = widget.fee != null;
    final title = editing ? 'تعديل مرحلة: ${widget.fee!.gradeName}' : 'مرحلة دراسية جديدة';
    if (!store.can('settings')) return _denied(store, title);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _formBar(title),
      bottomNavigationBar: FormActionBar(label: editing ? 'حفظ التعديلات' : 'إضافة المرحلة', onSave: _save),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const FormSection(icon: Icons.school_outlined, title: 'بيانات المرحلة', note: 'الحقول ذات * مطلوبة'),
            FieldLabel('اسم المرحلة أو الصف الدراسي', key: errors.key('name'), requiredField: true),
            TextField(
              controller: name,
              onChanged: (_) {
                if (errors.clear('name')) setState(() {});
              },
              decoration: InputDecoration(hintText: 'مثال: الصف الثاني عشر...', errorText: errors['name']),
            ),
            _gap,
            const FieldLabel('المرحلة الكبرى', requiredField: true),
            AppDropdown<String>(
              value: tier,
              items: [
                for (final e in educationalStageTiers.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => tier = v ?? tier),
            ),
            if (!editing) ...[
              _gap,
              FieldLabel('الرسم الشهري (شيكل)', key: errors.key('fee'), requiredField: true),
              TextField(
                controller: monthly,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) {
                  if (errors.clear('fee')) setState(() {});
                },
                decoration: InputDecoration(hintText: '200', errorText: errors['fee']),
              ),
              _gap,
              const FieldLabel('الشعبة الأولى (اختياري)'),
              TextField(controller: section, decoration: const InputDecoration(hintText: 'مثال: الشعبة (أ)')),
            ],
            if (editing) _DeleteButton(label: 'حذف المرحلة', onPressed: _delete),
          ],
        ),
      ),
    );
  }
}

/// اختيار التبويبات التي يراها الحساب — المقابل لـ `AccessEditor.tsx`: سطر لكل
/// تبويب، والفرعي تحت أصله. إتاحة الفرع تتيح أصله، وإخفاء الأصل يخفي فروعه.
class AccessEditor extends StatelessWidget {
  const AccessEditor({super.key, required this.value, required this.onChanged, this.enabled = true});

  final List<String> value;
  final ValueChanged<List<String>> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final selected = value.toSet();
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Corner.card),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          children: [
            for (var i = 0; i < accessSections.length; i++)
              _AccessRow(
                section: accessSections[i],
                on: selected.contains(accessSections[i].id),
                blocked: accessSections[i].parent != null && !selected.contains(accessSections[i].parent),
                last: i == accessSections.length - 1,
                onTap: enabled && !(accessSections[i].parent != null && !selected.contains(accessSections[i].parent))
                    ? () => onChanged(toggleSection(value, accessSections[i].id))
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}

class _AccessRow extends StatelessWidget {
  const _AccessRow({
    required this.section,
    required this.on,
    required this.blocked,
    required this.last,
    required this.onTap,
  });

  final SectionDef section;
  final bool on;
  final bool blocked;
  final bool last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = section.parent != null;
    return Opacity(
      opacity: blocked ? 0.5 : 1,
      child: InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsetsDirectional.fromSTEB(child ? 12 : 12, 10, 12, 10),
        margin: EdgeInsetsDirectional.only(start: child ? 24 : 0),
        decoration: BoxDecoration(
          color: on ? AppColors.successSoft : Colors.white,
          border: last ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    section.label,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.text),
                  ),
                  if (section.hint != null)
                    Text(section.hint!, style: const TextStyle(fontSize: 10.5, color: Color(0xFF475569))),
                  if (blocked)
                    Text(
                      'يحتاج إتاحة «${sectionLabel(section.parent!)}»',
                      style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Corner.chip),
                color: on ? AppColors.success : Colors.white,
                border: Border.all(color: on ? AppColors.success : AppColors.lineStrong),
              ),
              child: on ? const Icon(Icons.check, size: 15, color: Colors.white) : null,
            ),
          ],
        ),
      ),
    ),
    );
  }
}

/// شريط شرح بدل قائمة صلاحيات معطّلة: المدير يرى كل شيء فلا شيء يُختار.
class _AdminAccessNote extends StatelessWidget {
  const _AdminAccessNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Corner.box),
        color: AppColors.amberSoft,
        border: Border.all(color: AppColors.amberBorder),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: AppColors.amber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'المدير يرى كل الصلاحيات ولا تُقيَّد. لتقييد حساب اختر له دوراً آخر.',
              style: TextStyle(color: AppColors.heading, fontSize: 11.5, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class UserFormScreen extends StatefulWidget {
  const UserFormScreen({super.key});

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  final name = TextEditingController();
  String role = 'receptionist';
  List<String> sections = [...roles['receptionist']!.sections];
  final errors = FieldErrors();

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void _save() {
    final store = StoreScope.of(context);
    setState(() {
      errors
        ..reset()
        ..check('name', name.text.trim().isEmpty, 'يرجى إدخال اسم المستخدم');
    });
    if (errors.report(context)) return;
    try {
      final caps = normalizeRole(role) == 'admin' ? [...allSections] : sections;
      store.addUser(AppUser(id: store.newId(), name: name.text.trim(), role: role, capabilities: serializeSections(caps)));
      showAppSnack(context, 'تمت إضافة المستخدم');
      Navigator.pop(context);
    } on StoreException catch (e) {
      showAppSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    const title = 'مستخدم جديد';
    if (!store.can('settings.users')) return _denied(store, title);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _formBar(title),
      bottomNavigationBar: FormActionBar(label: 'إضافة المستخدم', onSave: _save),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const FormSection(icon: Icons.person_outline, title: 'بيانات المستخدم', note: 'الحقول ذات * مطلوبة'),
            FieldPair(
              startFlex: 3,
              endFlex: 2,
              start: [
                FieldLabel('الاسم', key: errors.key('name'), requiredField: true),
                TextField(
                  controller: name,
                  onChanged: (_) {
                    if (errors.clear('name')) setState(() {});
                  },
                  decoration: InputDecoration(hintText: 'اسم المستخدم', errorText: errors['name']),
                ),
              ],
              end: [
                const FieldLabel('الدور'),
                AppDropdown<String>(
                  value: role,
                  items: [
                    for (final r in roleList) DropdownMenuItem(value: r.id, child: Text(r.label)),
                  ],
                  // الدور قالب بداية: اختياره يملأ الصلاحيات، ثم تُعدَّل واحدة واحدة
                  onChanged: (v) => setState(() {
                    role = v ?? role;
                    sections = [...roleDefinition(role).sections];
                  }),
                ),
              ],
            ),
            if (normalizeRole(role) == 'admin')
              const _AdminAccessNote()
            else ...[
              FormSection(
                icon: Icons.tab_outlined,
                title: 'الصلاحيات المتاحة له',
                note: '${sections.length} من ${allSections.length}',
              ),
              AccessEditor(value: sections, onChanged: (v) => setState(() => sections = v)),
            ],
          ],
        ),
      ),
    );
  }
}

/// القسم الافتراضي للحساب — `UserAccessModal.tsx`: يفتح عليه، ويبقى له اختيار «الكل». يُحفظ فوراً.
class _DivisionDefaultField extends StatelessWidget {
  const _DivisionDefaultField({required this.store, required this.userId});

  final AppStore store;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final saved = store.divisionDefaults[userId] ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: DropdownButtonFormField<String>(
        initialValue: saved,
        decoration: const InputDecoration(
          labelText: 'القسم',
          helperText: 'يفتح الحساب على هذا القسم، ويبقى له اختيار «الكل»',
          isDense: true,
        ),
        items: [
          const DropdownMenuItem(value: '', child: Text('الكل')),
          for (final d in store.divisions) DropdownMenuItem(value: d.id, child: Text(d.name)),
        ],
        onChanged: (v) async {
          if (v == null || v == saved) return;
          try {
            await store.setDivisionDefault(userId, v);
            if (context.mounted) showAppSnack(context, 'تم حفظ القسم');
          } on StoreException catch (e) {
            if (context.mounted) showAppSnack(context, e.message, error: true);
          }
        },
      ),
    );
  }
}

class UserAccessScreen extends StatefulWidget {
  const UserAccessScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<UserAccessScreen> createState() => _UserAccessScreenState();
}

class _UserAccessScreenState extends State<UserAccessScreen> {
  late List<String> sections = effectiveSections(widget.user.capabilities, widget.user.role);

  void _save() {
    final store = StoreScope.of(context);
    final u = widget.user;
    try {
      store.updateUser(
        AppUser(id: u.id, name: u.name, role: u.role, email: u.email, isActive: u.isActive, capabilities: serializeSections(sections)),
      );
      showAppSnack(context, 'تم الحفظ');
      Navigator.pop(context);
    } on StoreException catch (e) {
      showAppSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final u = widget.user;
    if (!store.can('settings.users')) return _denied(store, 'صلاحيات ${u.name}');
    // الحساب المستخدم على هذا الجهاز الآن لا تُعدَّل صلاحياته منه — كما في
    // AccessEditor.tsx — كي لا يُغلق المدير الباب على نفسه
    final isAdmin = normalizeRole(u.role) == 'admin';
    final locked = u.id == store.deviceUserId || isAdmin;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'صلاحيات ${u.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14.5),
            ),
            const SizedBox(height: 2),
            Text(
              roleLabel(u.role),
              style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
      bottomNavigationBar: isAdmin ? null : FormActionBar(label: 'حفظ الصلاحيات', onSave: locked ? null : _save),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          // القسم الذي يفتح عليه الحساب: ناعم، يُعدَّل ولو قُفلت الصلاحيات (المدير وحساب هذا الجهاز)
          if (store.divisionsEnabled) _DivisionDefaultField(store: store, userId: u.id),
          if (isAdmin)
            const _AdminAccessNote()
          else ...[
            if (locked)
              Container(
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Corner.box),
                  color: AppColors.amberSoft,
                  border: Border.all(color: AppColors.amberBorder),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: AppColors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'صلاحيات حسابك تُعدَّل من جهاز آخر',
                        style: TextStyle(color: AppColors.heading, fontSize: 11.5),
                      ),
                    ),
                  ],
                ),
              ),
            FormSection(
              icon: Icons.tab_outlined,
              title: 'الصلاحيات المتاحة له',
              note: '${sections.length} من ${allSections.length}',
            ),
            AccessEditor(value: sections, enabled: !locked, onChanged: (v) => setState(() => sections = v)),
          ],
        ],
      ),
    );
  }
}
