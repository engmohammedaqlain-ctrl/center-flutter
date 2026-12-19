import 'package:flutter/material.dart';

import '../data/phone.dart';
import '../data/supabase.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/admin_ui.dart';

/// تاريخ بصيغة يوم/شهر/سنة، والفارغ فارغ.
String _dmy(String iso) {
  final d = iso.trim();
  if (d.length < 10) return d;
  return d.substring(0, 10).split('-').reversed.join('/');
}

/// سطور «ملفي»: العنوان وقيمته، والفارغ لا يُعرض — `InfoRow`.
Widget selfInfoRows(List<(String, String)> rows) {
  final shown = [for (final r in rows) if (r.$2.trim().isNotEmpty) r];
  if (shown.isEmpty) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: Text('لا بيانات مسجّلة', style: TextStyle(color: AppColors.muted, fontSize: 12.5))),
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, r) in shown.indexed) ...[
        if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.line),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 110, child: Text(r.$1, style: const TextStyle(color: AppColors.muted, fontSize: 12.5))),
              Expanded(
                child: Text(r.$2.trim(), style: TextStyle(color: AppColors.heading, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

/// سطور «ملفي» للطالب — `StudentSelfModal`: بياناته الشخصية كما سجّلتها المدرسة، للاطلاع وحده
/// (التصحيح عند المدرسة، فيبقى للبيانات مصدر واحد). بلا المالية والملاحظات والحالة الصحية.
List<(String, String)> studentSelfRows(Student s, {String classLine = ''}) => [
      ('الاسم', s.fullName),
      ('رقم الهوية', s.nationalId),
      ('الصف', classLine),
      ('تاريخ الميلاد', _dmy(s.birthDate)),
      ('مكان الميلاد', s.birthPlace),
      ('الجنسية', s.nationality),
      ('جوال الطالب', s.phone.trim().isEmpty ? '' : formatPhoneDisplay(s.phone, s.phonePrefix)),
      ('ولي الأمر', [s.parentName.trim(), if (s.relation.trim().isNotEmpty) '(${s.relation.trim()})'].where((x) => x.isNotEmpty).join(' ')),
      ('جوال ولي الأمر', s.parentPhone.trim().isEmpty ? '' : formatPhoneDisplay(s.parentPhone, s.parentPhonePrefix)),
      ('العنوان', [s.neighborhood.trim(), s.detailedAddress.trim()].where((x) => x.isNotEmpty).join(' — ')),
      ('تاريخ التسجيل', _dmy(isoDate(s.enrollmentDate))),
    ];

/// زر «ملفي» في رأس بوابة الطالب — للطالب وحده: ولي الأمر يرى ابنه في شريط الأبناء.
class StudentSelfButton extends StatelessWidget {
  const StudentSelfButton({super.key, required this.student, required this.classLine, required this.color});

  final Student student;
  final String classLine;
  final Color color;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'ملفي',
        visualDensity: VisualDensity.compact,
        icon: Icon(Icons.person_outline_rounded, size: 19, color: color),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.white,
          builder: (_) => NoonSheetFrame(
            title: 'ملفي',
            children: [selfInfoRows(studentSelfRows(student, classLine: classLine))],
          ),
        ),
      );
}

/// سطور «بياناتي» للمعلم من صفه — `Profile` في `TeacherSelfModal`: بسطور ملف المعلم عند
/// الإدارة، بلا الأجر.
List<(String, String)> teacherSelfRows(Map<String, dynamic> t, String Function(String subjectId) subjectName) {
  String text(String key) => '${t[key] ?? ''}'.trim();
  List<String> list(String key) => [
        if (t[key] is List)
          for (final x in t[key] as List)
            if ('$x'.trim().isNotEmpty) '$x'.trim(),
      ];
  final periods = (t['weekly_periods'] as num?)?.toDouble();
  final phone = text('phone');
  return [
    ('الاسم', text('name')),
    ('رقم الهوية', text('national_id')),
    ('الوظيفة', text('job_title')),
    ('التخصص', text('specialization')),
    ('سنة التخرج', text('graduation_year')),
    ('تاريخ الميلاد', _dmy(text('birth_date'))),
    ('الجوال', phone.isEmpty ? '' : formatPhoneDisplay(phone)),
    ('البريد', text('email')),
    ('المواد', [for (final id in list('subject_ids')) subjectName(id)].where((x) => x.isNotEmpty).join('، ')),
    ('المراحل', list('grade_levels').join('، ')),
    ('النصاب', periods == null || periods <= 0 ? '' : '${periods == periods.roundToDouble() ? periods.round() : periods} حصة أسبوعياً'),
    ('بداية العقد', _dmy(text('contract_start'))),
  ];
}

/// «بياناتي» للمعلم: صفه بالسياسة `teacher_own_row` — `TeacherSelfService.myProfile`، الحقول
/// المعروضة وحدها بلا الأجر.
class TeacherProfileView extends StatefulWidget {
  const TeacherProfileView({super.key, required this.teacherId, required this.subjectName});

  final String teacherId;
  final String Function(String subjectId) subjectName;

  @override
  State<TeacherProfileView> createState() => _TeacherProfileViewState();
}

class _TeacherProfileViewState extends State<TeacherProfileView> {
  Map<String, dynamic>? row;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await supabaseSelect(
      'teachers',
      filters: {'id': 'eq.${widget.teacherId}'},
      columns: 'id,name,phone,email,national_id,job_title,specialization,graduation_year,grade_levels,subject_ids,contract_start,birth_date,weekly_periods',
      limit: 1,
    );
    if (!mounted) return;
    setState(() {
      row = rows?.firstOrNull;
      failed = rows == null || rows.isEmpty;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('تعذّر تحميل البيانات', style: TextStyle(color: AppColors.muted, fontSize: 12.5))),
      );
    }
    final t = row;
    if (t == null) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator()));
    }
    return selfInfoRows(teacherSelfRows(t, widget.subjectName));
  }
}
