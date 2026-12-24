import '../data/phone.dart';

const currency = 'شيكل';
const appName = 'النظام المدرسي';
const appVersion = '2.12';

/// مطابق لقائمة الأحياء في StudentForm.tsx
const neighborhoods = [
  'الرمال',
  'الشجاعية',
  'الزيتون',
  'الدرج',
  'التفاح',
  'الصبرة',
  'النصر',
  'الشيخ رضوان',
  'تل الهوا',
  'الشيخ عجلين',
  'مخيم الشاطئ',
  'الكرامة',
  'المقوسي',
  'جُحر الديك',
  'التوام',
  'عباد الرحمن',
  'اليرموك',
  'المنارة',
  'الميناء',
  'الكتيبة',
  'الساحة',
  'أنصار',
  'أخرى',
];

const guardianRelations = [
  'أب',
  'أم',
  'أخ',
  'أخت',
  'عم',
  'خال',
  'جد',
  'جدة',
  'وصي قانوني',
  'أخرى',
];

/// مطابق لـ StudentForm.tsx — القيم القديمة تبقى ظاهرة إن وُجدت في السجل.
const referralSources = [
  'وسائل التواصل الاجتماعي',
  'صديق أو زميل',
  'إعلانات',
  'مقر المؤسسة',
  'طالب سابق',
  'أخرى',
];

const housingTypes = [
  'ملك',
  'إيجار',
  'خيمة',
  'مركز إيواء',
  'استضافة',
  'منزل متضرر جزئياً',
  'أخرى',
];

const paymentMethodNames = {
  'cash': 'نقداً',
  'jawwal_pay': 'محفظة جوال باي',
  'palpay': 'محفظة بال بي',
  'bop': 'بنك فلسطين',
  'bank_transfer': 'تحويل بنكي',
  'other': 'أخرى',
};

/// تسميات أغراض السندات — مطابق لـ `PAYMENT_PURPOSE_NAMES` في types/payment.ts.
const paymentPurposeNames = {
  'monthly_fee': 'رسوم دراسية',
  'installment': 'دفعة قسط مجدول',
  'seat_reservation': 'رسوم حجز مقعد',
  'extra_sessions': 'حصص إضافية',
  'monthly_reward': 'خصم تفوق',
  'other_income': 'إيراد آخر',
  'refund': 'رد مبلغ',
  'reversal': 'عكس سند',
  // توافق قراءات قديمة قبل مطابقة أغراض الويب
  'payment_reversal': 'عكس سند',
  'general_income': 'إيراد آخر',
  'other': 'رسوم دراسية',
};

/// الغرض الفارغ أو غير المعروف يُعرض «رسوم دراسية» كالويب.
String paymentPurposeLabel(String? purpose) {
  final key = (purpose ?? '').trim();
  if (key.isEmpty) return 'رسوم دراسية';
  return paymentPurposeNames[key] ?? key;
}

/// قبض من غير طالب — مطابق لـ `GENERAL_INCOME_PURPOSE`.
const generalIncomePurpose = 'other_income';

/// عكس سند من يوم سابق — مطابق لـ `REVERSAL_PURPOSE`.
const reversalPurpose = 'reversal';

bool isGeneralIncomePurpose(String purpose) =>
    purpose == generalIncomePurpose || purpose == 'general_income';

bool isReversalPurpose(String purpose) =>
    purpose == reversalPurpose || purpose == 'payment_reversal';

/// مطابق لـ Teacher.payment_type في types/common.ts
const teacherPaymentTypes = {
  'percentage': 'نسبة مئوية (%)',
  'per_student': 'مبلغ ثابت لكل طالب (شيكل)',
  'per_hour': 'أجر بالساعة (شيكل)',
  'fixed_monthly': 'راتب شهري مقطوع (شيكل)',
};

const educationalStageTiers = {
  'secondary': 'المرحلة الثانوية (10 - 12)',
  'middle': 'المرحلة الإعدادية (5 - 9)',
  'primary': 'المرحلة الابتدائية (1 - 4)',
  'kindergarten': 'رياض الأطفال',
};

String stageTierLabel(String id) =>
    educationalStageTiers[id] ?? 'المرحلة الثانوية (10 - 12)';

String money(num value) {
  final abs = value.abs();
  final n = abs % 1 == 0 ? abs.toStringAsFixed(0) : abs.toStringAsFixed(2);
  return '$n $currency';
}

/// رقم بلا كسر عشري زائد: 90 لا 90.0، و 87.5 كما هي.
/// تُستعمل لعرض الدرجات — «الدرجة 90.0 من 100.0» صياغة تبدو خطأً في العرض.
String trimNum(num value) =>
    value % 1 == 0 ? value.toStringAsFixed(0) : value.toString();

/// الجنس كما يُعرض ويُحفظ في Center: «ذكر» أو «أنثى».
///
/// بعض السجلات تصل من السحابة بالإنجليزية (`male`/`female`) من مصدر غير
/// النسختين؛ تُقرأ هنا بالعربية، ويعود حفظها بالعربية عند أول تعديل.
/// اسم المرحلة بلا لاحقة الجنس — «ثاني عشر علمي ذكور» ← «ثاني عشر علمي».
String _gradeCore(String grade) =>
    grade.replaceAll(RegExp(r'\s*(ذكور|إناث|بنين|بنات)\s*'), ' ').trim();

// الأطول أولاً — وإلا «ثاني عشر» يبتلع «ثاني عشر أدبي» ويترك «أدبي» في الاسم.
const _gradeWords =
    r'\(?(ثاني عشر علمي|ثاني عشر أدبي|ثاني عشر|حادي عشر علمي|حادي عشر أدبي|حادي عشر|توجيهي علمي|توجيهي أدبي|توجيهي|12 علمي|11 علمي|11 أدبي|12 أدبي|عاشر|تاسع|ثامن|سابع|سادس|خامس|رابع|ثالث|ثاني|أول)\)?';
const _branchWords =
    r'\(?(علمي|أدبي|شرعي|صناعي|تجاري|ريادة|أعمال|بنين|بنات|ذكور|إناث)\)?';

/// أسماء الأشهر الميلادية — مطابق لـ `GREGORIAN_MONTHS`.
const gregorianMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', //
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

/// حالات الطالب — مطابق لـ `STUDENT_STATUS_CONFIG` في types/student.ts.
///
/// «بانتظار التأكيد» يضعها الترفيع السنوي وحده فلا تُختار يدوياً، و«غير نشط»
/// أُدمجت في «منسحب» لأنهما كانتا بمعنى واحد.
const studentStatusLabels = {
  'active': 'نشط',
  'pending': 'بانتظار التأكيد',
  'withdrawn': 'منسحب',
  'archived': 'مؤرشف',
  'completed': 'أنهى السنة',
};

/// لون الحالة كما في النسخة المكتبية.
const studentStatusColors = {
  'active': 0xFFE88C15,
  'pending': 0xFFEAB308,
  'withdrawn': 0xFF737A68,
  'archived': 0xFF94A3B8,
  'completed': 0xFF0F766E,
};

/// الحالة القديمة `inactive` تُقرأ «منسحب» حتى تُرحَّل سجلاتها.
String studentStatusLabel(String status) =>
    studentStatusLabels[status == 'inactive' ? 'withdrawn' : status] ?? status;

/// تنقية اسم الشعبة ومنع تكرار اسم المرحلة داخله — مطابق لـ `sanitizeSectionName`.
///
/// المرحلة محدَّدة في حقلها، فكتابتها داخل الاسم تُنتج «ثاني عشر علمي — ثاني عشر
/// علمي (أ)» في الكشوف والجداول. «أ» أو «عاشر أ» أو «شعبة أ» كلها ← «شعبة (أ)».
///
/// لا تُقصّ الأقواس من أطراف الاسم: قصّ `)` كان يحوّل «شعبة (3)» إلى «شعبة (3»
/// فيفصل الطلاب عن صفوفهم بعد تعيين المربي.
/// نتائج التنقية محفوظة: أسماء الشعب والمراحل المميزة عشرات، بينما مطابقة كل طالب
/// بكل شعبة تستدعيها عشرات الآلاف من المرات، وكل نداء يبني تعابير نمطية جديدة.
final _sanitizeCache = <String, String>{};

String sanitizeSectionName(String rawName, [String gradeLevel = '']) {
  if (rawName.trim().isEmpty) return '';
  final key = '$rawName$gradeLevel';
  final cached = _sanitizeCache[key];
  if (cached != null) return cached;
  final result = _sanitizeSectionName(rawName, gradeLevel);
  // حدٌّ أعلى يمنع نموّ الذاكرة إن وصلت قيم كثيرة غير متوقعة
  if (_sanitizeCache.length < 8192) _sanitizeCache[key] = result;
  return result;
}

String _sanitizeSectionName(String rawName, String gradeLevel) {
  var clean = rawName.trim().replaceAll(RegExp(r'^(فصل|صف)\s+', caseSensitive: false), '').trim();

  final grade = _gradeCore(gradeLevel);
  if (grade.isNotEmpty) {
    clean = clean.replaceAll(RegExp(RegExp.escape(grade), caseSensitive: false), '').trim();
  }

  clean = clean.replaceAll(RegExp(_gradeWords, caseSensitive: false), '').trim();
  clean = clean.replaceAll(RegExp(_branchWords, caseSensitive: false), '').trim();
  // فواصل فقط — بلا أقواس، مطابقة لـ utils.ts في الويب
  clean = clean.replaceAll(RegExp(r'^[-\s–—]+|[-\s–—]+$'), '').trim();

  if (RegExp(r'^[\u0621-\u064A0-9]$').hasMatch(clean)) return 'شعبة ($clean)';
  if (RegExp(r'^\([\u0621-\u064A0-9]\)$').hasMatch(clean)) return 'شعبة $clean';
  if (clean.isEmpty) return 'شعبة (1)';
  // بيانات فسدت بالقص القديم: أكمل القوس الناقص
  if (RegExp(r'^(شعبة|قاعة|مجموعة|غرفة)\s*\([^)]+$').hasMatch(clean)) {
    clean = '$clean)';
  }
  if (RegExp(r'^(شعبة|قاعة|مجموعة|غرفة)').hasMatch(clean)) return clean;
  return 'شعبة $clean';
}

/// تنقية اسم المجموعة ومنع تكرار المادة أو المرحلة — مطابق لـ `sanitizeGroupName`.
String sanitizeGroupName(
  String rawName, {
  String subject = '',
  String gradeLevel = '',
}) {
  if (rawName.trim().isEmpty) return '';
  var clean = rawName.trim();

  if (subject.trim().isNotEmpty) {
    clean = clean.replaceAll(RegExp(RegExp.escape(subject.trim())), '').trim();
  }
  final grade = _gradeCore(gradeLevel);
  if (grade.isNotEmpty) {
    clean = clean.replaceAll(RegExp(RegExp.escape(grade)), '').trim();
  }

  clean = clean
      .replaceAll(RegExp(r'\(?(12 علمي|11 علمي|11 أدبي|12 أدبي|عاشر)\)?'), '')
      .trim();
  clean = clean.replaceAll(RegExp(r'^[(\-\s]+|[)\-\s]+$'), '').trim();

  if (clean.isEmpty) return 'المجموعة 1';
  if (RegExp(r'^[\u0621-\u064A0-9]$').hasMatch(clean)) return 'شعبة ($clean)';
  return clean;
}

/// العام الدراسي من التاريخ — مطابق لـ `getAcademicYear` في utils.ts.
///
/// يبدأ العام مع آب: من آب إلى كانون الأول «السنة / السنة+1»، ومن كانون الثاني
/// إلى تموز «السنة-1 / السنة». كتابته ثابتة في الكشوف كانت تُقادم مع كل عام.
String academicYear([DateTime? at]) {
  final date = at ?? DateTime.now();
  if (date.month >= 8) return '${date.year} / ${date.year + 1}';
  return '${date.year - 1} / ${date.year}';
}

String genderLabel(String? raw) {
  final v = (raw ?? '').trim().toLowerCase();
  if (v.isEmpty) return 'ذكر';
  if (const {'male', 'm', 'boy', 'ذكر'}.contains(v)) return 'ذكر';
  if (const {'female', 'f', 'girl', 'أنثى', 'انثى'}.contains(v)) return 'أنثى';
  return raw!.trim();
}

String formatDate(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$day/$m/$y';
}

String isoDate(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime? parseIsoDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final part = raw.split('T').first.trim();
  final bits = part.split('-');
  if (bits.length != 3) return DateTime.tryParse(raw);
  final y = int.tryParse(bits[0]);
  final m = int.tryParse(bits[1]);
  final d = int.tryParse(bits[2]);
  if (y == null || m == null || d == null) return DateTime.tryParse(raw);
  return DateTime(y, m, d);
}

bool isValidNationalId(String raw) => RegExp(r'^\d{9}$').hasMatch(raw.trim());

bool isValidStudentPhone(String raw, [String prefix = '059']) {
  final parsed = parsePhoneAndPrefix(raw);
  final active = raw.trim().startsWith('05') || raw.trim().startsWith('+')
      ? parsed.prefix
      : prefix;
  return isPhoneComplete(parsed.number, active);
}

/// ترتيب الدفعات: الأحدث أولاً، ثم بالرقم التسلسلي تنازلياً.
/// مطابق لـ `sortPayments` في finance.service.ts.
void sortPayments(List<Payment> list) {
  int serial(String receipt) {
    final parts = receipt.split('/');
    if (parts.length != 2) return 0;
    return int.tryParse(parts[1]) ?? 0;
  }

  // المفتاح يُحسب مرة لكل سند لا في كل مقارنة: تحويل التاريخ داخل المقارنة
  // كان مليوني تحويل لستين ألف سند في كل رسم لتبويب المقبوضات
  final keyed = [
    for (final p in list) (p: p, t: _paymentTime(p), s: serial(p.receiptNumber)),
  ];
  keyed.sort((a, b) {
    if (a.t != b.t) return b.t.compareTo(a.t);
    return b.s.compareTo(a.s);
  });
  for (var i = 0; i < keyed.length; i++) {
    list[i] = keyed[i].p;
  }
}

/// وقت `created_at` للسند، محفوظاً مع نصه فلا يُحوَّل النص إلا مرة. `null` حين لا يُقرأ.
final _paymentTimeCache = Expando<(String, int?)>('paymentTime');

int _paymentTime(Payment p) {
  final raw = p.createdAt ?? '';
  var cached = _paymentTimeCache[p];
  if (cached == null || cached.$1 != raw) {
    cached = (raw, DateTime.tryParse(raw)?.millisecondsSinceEpoch);
    _paymentTimeCache[p] = cached;
  }
  return cached.$2 ?? p.date.millisecondsSinceEpoch;
}

class StoreException implements Exception {
  StoreException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// عام دراسي للمنشأة — يحدد نطاق العرض والختم على السجلات الجديدة.
class AcademicYear {
  AcademicYear({
    required this.id,
    required this.label,
    required this.startsOn,
    required this.endsOn,
    this.term1Start = '',
    this.term1End = '',
    this.term2Start = '',
    this.term2End = '',
    this.status = 'open',
    this.isCurrent = false,
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  String label;
  String startsOn;
  String endsOn;
  String term1Start;
  String term1End;
  String term2Start;
  String term2End;
  String status;
  bool isCurrent;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'label': label,
    'starts_on': startsOn,
    'ends_on': endsOn,
    'term_1_start': term1Start.isEmpty ? null : term1Start,
    'term_1_end': term1End.isEmpty ? null : term1End,
    'term_2_start': term2Start.isEmpty ? null : term2Start,
    'term_2_end': term2End.isEmpty ? null : term2End,
    'status': status,
    'is_current': isCurrent,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory AcademicYear.fromCloud(Map<String, dynamic> m) => AcademicYear(
    id: '${m['id']}',
    label: '${m['label'] ?? ''}',
    startsOn: '${m['starts_on'] ?? ''}'.split('T').first,
    endsOn: '${m['ends_on'] ?? ''}'.split('T').first,
    term1Start: '${m['term_1_start'] ?? ''}'.split('T').first,
    term1End: '${m['term_1_end'] ?? ''}'.split('T').first,
    term2Start: '${m['term_2_start'] ?? ''}'.split('T').first,
    term2End: '${m['term_2_end'] ?? ''}'.split('T').first,
    status: '${m['status'] ?? 'open'}',
    isCurrent: m['is_current'] == true,
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
  );
}

/// لقطة وضع الطالب في عام منتهٍ — يبقى سجله الحالي حراً للترقية للعام التالي.
String studentYearRecordId(String studentId, String yearId) => 'sy_${studentId}_$yearId';

class StudentYear {
  StudentYear({
    required this.id,
    required this.studentId,
    required this.academicYearId,
    required this.gradeLevel,
    this.section = '',
    this.status = 'completed',
    this.planDiscountType,
    this.planDiscountValue = 0,
    this.planDiscountReason = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String studentId;
  final String academicYearId;
  String gradeLevel;
  String section;
  String status;
  String? planDiscountType;
  double planDiscountValue;
  String planDiscountReason;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'student_id': studentId,
    'academic_year_id': academicYearId,
    'grade_level': gradeLevel,
    'section': section.isEmpty ? null : section,
    'status': status,
    'plan_discount_type': planDiscountType,
    'plan_discount_value': planDiscountValue > 0 ? planDiscountValue : null,
    'plan_discount_reason': planDiscountReason.isEmpty
        ? null
        : planDiscountReason,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory StudentYear.fromCloud(Map<String, dynamic> m) => StudentYear(
    id: '${m['id']}',
    studentId: '${m['student_id'] ?? ''}',
    academicYearId: '${m['academic_year_id'] ?? ''}',
    gradeLevel: '${m['grade_level'] ?? ''}',
    section: '${m['section'] ?? ''}',
    status: '${m['status'] ?? 'completed'}',
    planDiscountType: () {
      final value = '${m['plan_discount_type'] ?? ''}';
      return value.isEmpty ? null : value;
    }(),
    planDiscountValue: (m['plan_discount_value'] as num?)?.toDouble() ?? 0,
    planDiscountReason: '${m['plan_discount_reason'] ?? ''}',
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
  );
}

class Student {
  Student({
    required this.id,
    required this.fullName,
    required this.gradeLevel,
    required this.section,
    required this.phone,
    required this.parentName,
    required this.parentPhone,
    required this.balance,
    this.firstName = '',
    this.lastName = '',
    this.phonePrefix = '059',
    this.parentPhonePrefix = '059',
    this.nationalId = '',
    this.neighborhood = '',
    this.relation = 'أب',
    this.gender = 'ذكر',
    this.notes = '',
    this.status = 'active',
    this.hasException = false,
    this.detailedAddress = '',
    this.referralSource = 'سوشيال ميديا (فيسبوك / انستغرام / تيك توك)',
    this.schoolName = '',
    this.birthDate = '',
    this.birthPlace = 'غزة',
    this.nationality = 'فلسطينية',
    this.previousSchool = '',
    this.gpa = '',
    this.housingStatus = 'ملك',
    this.originalArea = '',
    this.healthStatus = 'سليم',
    this.orphanStatus = '',
    this.unpaidHoldExempt = false,
    this.medicalCondition = '',
    this.parentJob = '',
    this.parentSecondaryPhone = '',
    this.email = '',
    this.guardianDeclaration = false,
    this.initialRating = 0,
    this.seatReservationPaid = false,
    this.seatReservationDiscounted = false,
    this.paymentPlan = 'full',
    this.paymentStatus = 'unpaid',
    this.academicDiscountApplied = false,
    this.academicDiscountRate = 0,
    this.exceptionReason = '',
    this.customMonthlyFee,
    this.planDiscountType,
    this.planDiscountValue = 0,
    this.planDiscountReason = '',
    this.planDiscountFrom = '',
    this.usesCustomPlan = false,
    this.portalCode = '',
    this.parentPortalCode = '',
    this.parentNationalId = '',
    this.academicYearId = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
    DateTime? enrolledAt,
  }) : enrolledAt = enrolledAt ?? DateTime.now();

  final String id;
  String firstName;
  String lastName;
  String fullName;
  String gradeLevel;
  String section;
  String phone;
  String phonePrefix;
  String parentName;
  String parentPhone;
  String parentPhonePrefix;
  String nationalId;
  String neighborhood;
  String relation;
  String gender;
  String notes;
  String status;
  double balance;
  bool hasException;
  DateTime enrolledAt;
  String detailedAddress;
  String referralSource;
  String schoolName;
  String birthDate;
  String birthPlace;
  String nationality;
  String previousSchool;
  String gpa;
  String housingStatus;
  String originalArea;
  String healthStatus;

  /// `father` أو `mother` أو `both`، والفارغ غير يتيم — `orphan_status`.
  String orphanStatus;

  /// مستثنى من حجب العلامات والمودل لعدم السداد (قرار الإدارة) — `unpaid_hold_exempt`.
  bool unpaidHoldExempt;
  String medicalCondition;
  String parentJob;
  String parentSecondaryPhone;
  String email;
  bool guardianDeclaration;
  int initialRating;
  bool seatReservationPaid;
  bool seatReservationDiscounted;
  String paymentPlan;
  String paymentStatus;
  bool academicDiscountApplied;
  double academicDiscountRate;
  String exceptionReason;
  double? customMonthlyFee;

  /// نوع خصم الخطة: `percentage` أو `fixed` — `plan_discount_type`.
  String? planDiscountType;
  double planDiscountValue;
  String planDiscountReason;
  String planDiscountFrom;

  /// طالب على خطة مخصصة لا تمسّها مزامنة خطة المرحلة.
  bool usesCustomPlan;

  /// رمز دخول الطالب إلى بوابته — ست خانات.
  String portalCode;

  /// كلمة مرور ولي الأمر لبوابة المتابعة — يدخل بها برقم هوية ابنه.
  /// لا تساوي كلمة الطالب، وإلا أنتج الإدخال الواحد حسابين مختلفين.
  String parentPortalCode;

  /// رقم هوية وليّ الأمر: مفتاح الأسرة. به يدخل وليّ الأمر بوابته فيرى أبناءه
  /// كلهم، لأن كلمة المرور تُولَّد لكل طالب على حدة.
  String parentNationalId;
  String academicYearId;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  String get guardianRelationship => relation;
  set guardianRelationship(String v) => relation = v;

  DateTime get enrollmentDate => enrolledAt;
  set enrollmentDate(DateTime v) => enrolledAt = v;

  /// «نشط» وحدها لا تُعرض على البطاقات: الباقي حالةٌ تستحق الانتباه.
  bool get isActiveStudent => status == 'active';

  String get statusLabel => studentStatusLabel(status);

  bool get hasFlexibleException => hasException;
  set hasFlexibleException(bool v) => hasException = v;

  bool get isDebtor => balance < 0;
  String get initial {
    final t = fullName.trim();
    return t.isEmpty ? 'ط' : t.substring(0, 1);
  }

  Map<String, dynamic> toCloud() {
    splitNameIfNeeded();
    return {
      'id': id,
      'first_name': firstName,
      'last_name': lastName,
      'full_name': fullName,
      'phone': phone,
      'phone_prefix': phonePrefix,
      'parent_name': parentName,
      'guardian_relationship': relation,
      'parent_phone': parentPhone,
      'parent_phone_prefix': parentPhonePrefix,
      'national_id': nationalId,
      'grade_level': gradeLevel,
      'gender': gender,
      'status': status,
      'balance': balance,
      'neighborhood': neighborhood,
      'detailed_address': detailedAddress,
      'referral_source': referralSource,
      'section': section,
      'school_name': schoolName,
      'enrollment_date': isoDate(enrolledAt),
      'birth_date': birthDate,
      'birth_place': birthPlace,
      'nationality': nationality,
      'previous_school': previousSchool,
      'gpa': gpa,
      'housing_status': housingStatus,
      'original_area': originalArea,
      'health_status': healthStatus,
      'orphan_status': orphanStatus.isEmpty ? null : orphanStatus,
      'unpaid_hold_exempt': unpaidHoldExempt,
      'medical_condition': medicalCondition,
      'parent_job': parentJob,
      'parent_secondary_phone': parentSecondaryPhone,
      'email': email,
      'guardian_declaration': guardianDeclaration,
      'initial_rating': initialRating,
      'seat_reservation_paid': seatReservationPaid,
      'seat_reservation_discounted': seatReservationDiscounted,
      'payment_plan': paymentPlan,
      'payment_status': paymentStatus,
      'academic_discount_applied': academicDiscountApplied,
      'academic_discount_rate': academicDiscountRate,
      'exception_reason': exceptionReason,
      'custom_monthly_fee': customMonthlyFee,
      'plan_discount_type': planDiscountType,
      'plan_discount_value': planDiscountValue > 0 ? planDiscountValue : null,
      'plan_discount_reason': planDiscountReason.isEmpty
          ? null
          : planDiscountReason,
      'plan_discount_from': planDiscountFrom.isEmpty ? null : planDiscountFrom,
      'uses_custom_plan': usesCustomPlan,
      'portal_code': portalCode.isEmpty ? null : portalCode,
      'parent_portal_code': parentPortalCode.isEmpty ? null : parentPortalCode,
      'parent_national_id': parentNationalId.isEmpty ? null : parentNationalId,
      'academic_year_id': academicYearId.isEmpty ? null : academicYearId,
      'notes': notes,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  void splitNameIfNeeded() {
    if (firstName.trim().isNotEmpty) return;
    final parts = fullName.trim().split(RegExp(r'\s+'));
    firstName = parts.isEmpty ? '' : parts.first;
    lastName = parts.length <= 1 ? firstName : parts.skip(1).join(' ');
  }

  factory Student.fromCloud(Map<String, dynamic> m) {
    final full = (m['full_name'] as String?)?.trim().isNotEmpty == true
        ? m['full_name'] as String
        : [
            '${m['first_name'] ?? ''}',
            '${m['last_name'] ?? ''}',
          ].where((e) => e.trim().isNotEmpty).join(' ');
    return Student(
      id: '${m['id']}',
      firstName: '${m['first_name'] ?? ''}',
      lastName: '${m['last_name'] ?? ''}',
      fullName: full,
      gradeLevel: '${m['grade_level'] ?? ''}',
      section: '${m['section'] ?? ''}',
      phone: '${m['phone'] ?? ''}',
      phonePrefix:
          '${m['phone_prefix'] ?? parsePhoneAndPrefix('${m['phone'] ?? ''}').prefix}',
      parentName: '${m['parent_name'] ?? ''}',
      parentPhone: '${m['parent_phone'] ?? ''}',
      parentPhonePrefix:
          '${m['parent_phone_prefix'] ?? parsePhoneAndPrefix('${m['parent_phone'] ?? ''}').prefix}',
      nationalId: '${m['national_id'] ?? ''}',
      neighborhood: '${m['neighborhood'] ?? ''}',
      relation: '${m['guardian_relationship'] ?? 'أب'}',
      gender: '${m['gender'] ?? 'ذكر'}',
      notes: '${m['notes'] ?? ''}',
      status: '${m['status'] ?? 'active'}',
      balance: (m['balance'] as num?)?.toDouble() ?? 0,
      enrolledAt:
          parseIsoDate('${m['enrollment_date'] ?? ''}') ?? DateTime.now(),
      detailedAddress: '${m['detailed_address'] ?? ''}',
      referralSource: '${m['referral_source'] ?? ''}',
      schoolName: '${m['school_name'] ?? ''}',
      birthDate: '${m['birth_date'] ?? ''}'.split('T').first,
      birthPlace: '${m['birth_place'] ?? 'غزة'}',
      nationality: '${m['nationality'] ?? 'فلسطينية'}',
      previousSchool: '${m['previous_school'] ?? ''}',
      gpa: '${m['gpa'] ?? ''}',
      housingStatus: '${m['housing_status'] ?? 'ملك'}',
      originalArea: '${m['original_area'] ?? ''}',
      healthStatus: '${m['health_status'] ?? 'سليم'}',
      orphanStatus: '${m['orphan_status'] ?? ''}',
      unpaidHoldExempt: m['unpaid_hold_exempt'] == true,
      medicalCondition: '${m['medical_condition'] ?? ''}',
      parentJob: '${m['parent_job'] ?? ''}',
      parentSecondaryPhone: '${m['parent_secondary_phone'] ?? ''}',
      email: '${m['email'] ?? ''}',
      guardianDeclaration: m['guardian_declaration'] == true,
      initialRating: (m['initial_rating'] as num?)?.toInt() ?? 0,
      seatReservationPaid: m['seat_reservation_paid'] == true,
      seatReservationDiscounted: m['seat_reservation_discounted'] == true,
      paymentPlan: '${m['payment_plan'] ?? 'full'}',
      paymentStatus: '${m['payment_status'] ?? 'unpaid'}',
      academicDiscountApplied: m['academic_discount_applied'] == true,
      academicDiscountRate:
          (m['academic_discount_rate'] as num?)?.toDouble() ?? 0,
      exceptionReason: '${m['exception_reason'] ?? ''}',
      customMonthlyFee: (m['custom_monthly_fee'] as num?)?.toDouble(),
      planDiscountType: () {
        final t = '${m['plan_discount_type'] ?? ''}';
        return t.isEmpty ? null : t;
      }(),
      planDiscountValue: (m['plan_discount_value'] as num?)?.toDouble() ?? 0,
      planDiscountReason: '${m['plan_discount_reason'] ?? ''}',
      planDiscountFrom: '${m['plan_discount_from'] ?? ''}'.split('T').first,
      usesCustomPlan: m['uses_custom_plan'] == true,
      portalCode: '${m['portal_code'] ?? ''}',
      parentPortalCode: '${m['parent_portal_code'] ?? ''}',
      parentNationalId: '${m['parent_national_id'] ?? ''}',
      academicYearId: '${m['academic_year_id'] ?? ''}',
      syncStatus: '${m['sync_status'] ?? 'synced'}',
      createdAt: m['created_at']?.toString(),
      updatedAt: m['updated_at']?.toString(),
    );
  }
}

/// مرفقا الطالب: صورة الهوية وشهادة الميلاد.
///
/// الملفان في حاوية `student-docs` الخاصة، والصف السحابي لا يحمل إلا مساريهما.
/// كانا base64 داخل القاعدة — نحو 400 كيلوبايت لكل طالب — فتمتلئ بهما مساحتها
/// كلها عند ألف طالب ونيّف. النسخة المحلية تحتفظ بالصورة نفسها كي تُعرض بلا شبكة.
/// رسم تحدده الإدارة خارج الرسم الشهري (زي، كتب، رحلة) — `FeeItem`.
///
/// يُقيَّد قسطاً على طلاب مرحلة أو على الجميع، فيظهر في بند الدفعة وبيان السند
/// ويدخل في المستحق كبقية الأقساط.
class FeeItem {
  const FeeItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.dueDate,
    this.gradeLevel = '',
    this.studentIds,
  });

  final String id;
  final String name;
  final double amount;

  /// تاريخ الاستحقاق بصيغة `YYYY-MM-DD`.
  final String dueDate;

  /// المرحلة المستهدفة، والفارغ يعني كل الطلاب النشطين.
  final String gradeLevel;

  /// طلابٌ بعينهم حين لا يشترك الصف كله — رحلة، أو كتابٌ لا يشتريه الجميع.
  /// `null` يعني: كل طلاب المرحلة المحددة، أو كل الطلاب.
  final List<String>? studentIds;

  FeeItem copyWith({List<String>? studentIds, String? gradeLevel}) => FeeItem(
    id: id,
    name: name,
    amount: amount,
    dueDate: dueDate,
    gradeLevel: gradeLevel ?? this.gradeLevel,
    studentIds: studentIds ?? this.studentIds,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'amount': amount,
    'due_date': dueDate,
    'grade_level': gradeLevel.isEmpty ? null : gradeLevel,
    'student_ids': studentIds,
  };

  factory FeeItem.fromMap(Map<String, dynamic> m) {
    final ids = m['student_ids'];
    return FeeItem(
      id: '${m['id'] ?? ''}',
      name: '${m['name'] ?? ''}',
      amount: (m['amount'] as num?)?.toDouble() ?? 0,
      dueDate: '${m['due_date'] ?? ''}',
      gradeLevel: '${m['grade_level'] ?? ''}',
      studentIds: ids is List ? [for (final e in ids) '$e'] : null,
    );
  }
}

class StudentAttachments {
  StudentAttachments({
    required this.id,
    this.studentIdPhoto = '',
    this.birthCertificate = '',
    this.studentIdPhotoPath = '',
    this.birthCertificatePath = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final String id;

  /// الصورة نفسها بصيغة `data:` — محلية للعرض، لا تُرفع في الصف.
  String studentIdPhoto;
  String birthCertificate;

  /// مسار الملف داخل الحاوية: `<المنشأة>/<الطالب>/<النوع>.<امتداد>`.
  String studentIdPhotoPath;
  String birthCertificatePath;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  bool get isEmpty =>
      !hasData && studentIdPhotoPath.isEmpty && birthCertificatePath.isEmpty;

  /// هل الصورتان (أو إحداهما) حاضرتان على الجهاز؟
  bool get hasData => studentIdPhoto.isNotEmpty || birthCertificate.isNotEmpty;

  List<String> get paths => [
    if (studentIdPhotoPath.isNotEmpty) studentIdPhotoPath,
    if (birthCertificatePath.isNotEmpty) birthCertificatePath,
  ];

  String dataOf(String kind) =>
      kind == 'student_id_photo' ? studentIdPhoto : birthCertificate;

  String pathOf(String kind) =>
      kind == 'student_id_photo' ? studentIdPhotoPath : birthCertificatePath;

  void setPath(String kind, String path) {
    if (kind == 'student_id_photo') {
      studentIdPhotoPath = path;
    } else {
      birthCertificatePath = path;
    }
  }

  /// الصف كما يُرفع: المساران وحدهما — العمودان القديمان حُذفا من القاعدة.
  Map<String, dynamic> toCloud() => {
    'id': id,
    'student_id_photo_path': studentIdPhotoPath.isEmpty
        ? null
        : studentIdPhotoPath,
    'birth_certificate_path': birthCertificatePath.isEmpty
        ? null
        : birthCertificatePath,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  /// الصف كما يُحفظ على الجهاز: ومعه الصورتان كي تُعرضا بلا شبكة.
  Map<String, dynamic> toLocal() => {
    ...toCloud(),
    'student_id_photo': studentIdPhoto,
    'birth_certificate': birthCertificate,
  };

  factory StudentAttachments.fromCloud(Map<String, dynamic> m) =>
      StudentAttachments(
        id: '${m['id']}',
        studentIdPhoto: '${m['student_id_photo'] ?? ''}',
        birthCertificate: '${m['birth_certificate'] ?? ''}',
        studentIdPhotoPath: '${m['student_id_photo_path'] ?? ''}',
        birthCertificatePath: '${m['birth_certificate_path'] ?? ''}',
        syncStatus: '${m['sync_status'] ?? 'synced'}',
        createdAt: m['created_at']?.toString(),
        updatedAt: m['updated_at']?.toString(),
      );
}

class Classroom {
  Classroom({
    required this.id,
    required this.name,
    required this.gradeLevel,
    required this.teacherId,
    this.capacity = 25,
    this.notes = '',
    this.divisionId = '',
    this.tier = '',
    this.academicYearId = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  String name;
  String gradeLevel;
  String teacherId;
  int capacity;
  String notes;
  /// قسم الشعبة من إعدادات المدرسة (`division_id`، ميزة «الأقسام»)؛ فارغ = بلا قسم، تحت «الكل» وحده.
  String divisionId;
  String tier;
  String academicYearId;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'name': name,
    'capacity': capacity,
    'grade_level': gradeLevel,
    'stage_tier': tier.isEmpty ? null : tier,
    'homeroom_teacher_id': teacherId.isEmpty ? null : teacherId,
    'notes': notes,
    'division_id': divisionId.isEmpty ? null : divisionId,
    'academic_year_id': academicYearId.isEmpty ? null : academicYearId,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Classroom.fromCloud(Map<String, dynamic> m) => Classroom(
    id: '${m['id']}',
    name: '${m['name'] ?? ''}',
    gradeLevel: '${m['grade_level'] ?? ''}',
    teacherId: '${m['homeroom_teacher_id'] ?? ''}',
    capacity: (m['capacity'] as num?)?.toInt() ?? 25,
    notes: '${m['notes'] ?? ''}',
    divisionId: '${m['division_id'] ?? ''}',
    // بلا افتراض secondary: كان يجمع كل الصفوف تحت الثانوية
    tier: '${m['stage_tier'] ?? ''}'.trim(),
    academicYearId: '${m['academic_year_id'] ?? ''}',
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
  );
}

class Teacher {
  Teacher({
    required this.id,
    required this.name,
    required this.phone,
    required this.subject,
    this.rate = 70,
    this.email = '',
    this.notes = '',
    this.nationalId = '',
    this.portalCode = '',
    this.subjectIds = const [],
    this.academicYearId = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
    this.jobTitle = '',
    this.specialization = '',
    this.graduationYear,
    this.gradeLevels = const [],
    this.contractType = '',
    this.contractStart = '',
    this.birthDate = '',
    this.weeklyPeriods,
    this.payProfile,
    this.salaryHistory = const [],
    this.userId = '',
  });

  final String id;
  String name;
  String phone;
  String subject;

  /// موظف إدارة — `user_id`: ملف راتبه مربوط بحسابه في المستخدمين، فيظهر في الرواتب
  /// والدوام ويغيب عن شاشات التدريس (`lib/academic/staffKind.ts` في الويب).
  final String userId;
  bool get isAdminStaff => userId.isNotEmpty;

  /// النصاب الأسبوعي (حصص).
  final double? weeklyPeriods;

  /// بقية شروط الأجر — `pay_profile`: أجر الحصة في المختلط، والنسبة، والبدلات. يكتبها الويب.
  final Map<String, dynamic>? payProfile;

  /// شروط الأجر بتاريخ سريانها — `salary_history`. يكتبها الويب.
  final List<Map<String, dynamic>> salaryHistory;

  /// وظيفة غير التدريس (مرشد، مقصف...)؛ فارغة للمعلم.
  String jobTitle;

  /// التخصص الجامعي.
  String specialization;
  int? graduationYear;

  /// المراحل التي يدرّسها.
  List<String> gradeLevels;

  /// نظام الأجر: `fixed` أو `sessions` أو `percent` أو `mixed` — `TEACHER_CONTRACT_LABELS`.
  String contractType;
  String contractStart;
  String birthDate;

  /// سطر تحت الاسم: الوظيفة إن وُجدت ثم التخصص — `roleLine`.
  String get roleLine => [jobTitle, specialization].where((s) => s.trim().isNotEmpty).join(' · ');

  /// الراتب الشهري المعتاد. رقمٌ يُقترح به سند الصرف ويُعدَّل أو يُتجاهل، لا
  /// مطالبة: المدرسة عمل خاص — شهر بلا راتب، وشهر بأكثر منه، وشهر إجازة.
  double rate;

  String email;
  String notes;

  /// رقم هوية المعلم — اسم المستخدم في بوابة المعلم.
  String nationalId;

  /// رمز دخول المعلم إلى بوابته — ست خانات.
  String portalCode;
  List<String> subjectIds;
  String academicYearId;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'name': name,
    'phone': phone,
    'email': email,
    'subject_ids': subjectIds,
    'payment_rate': rate,
    'national_id': nationalId.isEmpty ? null : nationalId,
    'portal_code': portalCode.isEmpty ? null : portalCode,
    'notes': notes,
    // الفارغ null: التعديل يمسح القيمة المحذوفة في السحابة أيضاً
    'job_title': jobTitle.trim().isEmpty ? null : jobTitle.trim(),
    'specialization': specialization.trim().isEmpty ? null : specialization.trim(),
    'graduation_year': graduationYear,
    'grade_levels': gradeLevels,
    'contract_type': contractType.isEmpty ? null : contractType,
    'contract_start': contractStart.isEmpty ? null : contractStart,
    'birth_date': birthDate.isEmpty ? null : birthDate,
    // شروط الأجر يكتبها الويب وحده: تُحفظ هنا مع المعلم، وقائمة الرفع (sync.dart) لا ترسلها
    'weekly_periods': weeklyPeriods,
    'pay_profile': payProfile,
    'salary_history': salaryHistory,
    // يُرسل لموظف الإدارة وحده: المعلم لا يحمل العمود، فلا يمسّه الرفع
    if (userId.isNotEmpty) 'user_id': userId,
    'academic_year_id': academicYearId.isEmpty ? null : academicYearId,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Teacher.fromCloud(Map<String, dynamic> m) {
    final ids = <String>[];
    final raw = m['subject_ids'];
    if (raw is List) {
      for (final e in raw) {
        ids.add('$e');
      }
    }
    return Teacher(
      id: '${m['id']}',
      name: '${m['name'] ?? ''}',
      phone: '${m['phone'] ?? ''}',
      subject: '${m['subject'] ?? ''}',
      rate: (m['payment_rate'] as num?)?.toDouble() ?? 0,
      email: '${m['email'] ?? ''}',
      notes: '${m['notes'] ?? ''}',
      nationalId: '${m['national_id'] ?? ''}',
      portalCode: '${m['portal_code'] ?? ''}',
      subjectIds: ids,
      academicYearId: '${m['academic_year_id'] ?? ''}',
      syncStatus: '${m['sync_status'] ?? 'synced'}',
      createdAt: m['created_at']?.toString(),
      updatedAt: m['updated_at']?.toString(),
      jobTitle: '${m['job_title'] ?? ''}',
      specialization: '${m['specialization'] ?? ''}',
      graduationYear: m['graduation_year'] is num ? (m['graduation_year'] as num).toInt() : int.tryParse('${m['graduation_year'] ?? ''}'),
      gradeLevels: [
        if (m['grade_levels'] is List)
          for (final g in m['grade_levels'] as List)
            if ('$g'.trim().isNotEmpty) '$g'.trim(),
      ],
      contractType: '${m['contract_type'] ?? ''}',
      contractStart: '${m['contract_start'] ?? ''}',
      birthDate: '${m['birth_date'] ?? ''}',
      weeklyPeriods: m['weekly_periods'] is num ? (m['weekly_periods'] as num).toDouble() : double.tryParse('${m['weekly_periods'] ?? ''}'),
      payProfile: m['pay_profile'] is Map ? Map<String, dynamic>.from(m['pay_profile'] as Map) : null,
      salaryHistory: [
        if (m['salary_history'] is List)
          for (final h in m['salary_history'] as List)
            if (h is Map) Map<String, dynamic>.from(h),
      ],
      userId: '${m['user_id'] ?? ''}',
    );
  }
}

/// نظام العقد: بالحصص أو براتب ثابت — `TEACHER_CONTRACT_LABELS`.
const teacherContractLabels = {'fixed': 'راتب ثابت', 'sessions': 'بالحصة', 'percent': 'نسبة من الرسوم', 'mixed': 'ثابت وحصص'};

class SubjectItem {
  SubjectItem({
    required this.id,
    required this.name,
    required this.code,
    this.gradeLevel = 'عام / كل المراحل',
    List<String>? gradeLevels,
    this.excludeFromAverage = false,
    this.description = '',
    this.orderIndex,
    this.academicYearId = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  }) : gradeLevels = List<String>.from(gradeLevels ?? const []);

  final String id;
  String name;
  String code;

  /// عمود قديم لجهاز لم يُحدَّث — أول مرحلة أو «عام / كل المراحل».
  String gradeLevel;

  /// المراحل التي تُدرَّس فيها المادة؛ فارغة = كل المراحل.
  List<String> gradeLevels;
  bool excludeFromAverage;
  String description;

  /// ترتيب المدرسة للمادة؛ الفارغ = الترتيب المتعارف من اسمها (`compareSubjects`).
  int? orderIndex;
  String academicYearId;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() {
    final grades = [
      for (final g in gradeLevels)
        if (g.trim().isNotEmpty && g.trim() != 'عام / كل المراحل') g.trim(),
    ];
    // بلا تكرار مع الإبقاء على الترتيب
    final seen = <String>{};
    final unique = <String>[];
    for (final g in grades) {
      final key = g.toLowerCase();
      if (seen.add(key)) unique.add(g);
    }
    return {
      'id': id,
      'name': name,
      'code': code,
      'grade_level': unique.isEmpty ? 'عام / كل المراحل' : unique.first,
      'grade_levels': unique,
      'exclude_from_average': excludeFromAverage,
      'description': description,
      'order_index': orderIndex,
      'academic_year_id': academicYearId.isEmpty ? null : academicYearId,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory SubjectItem.fromCloud(Map<String, dynamic> m) {
    final rawLevels = m['grade_levels'];
    final fromList = <String>[];
    if (rawLevels is List) {
      for (final e in rawLevels) {
        final g = '$e'.trim();
        if (g.isNotEmpty && g != 'عام / كل المراحل') fromList.add(g);
      }
    }
    final legacy = '${m['grade_level'] ?? ''}'.trim();
    final grades = fromList.isNotEmpty
        ? fromList
        : (legacy.isEmpty || legacy == 'عام / كل المراحل' ? <String>[] : [legacy]);
    return SubjectItem(
      id: '${m['id']}',
      name: '${m['name'] ?? ''}',
      code: '${m['code'] ?? ''}',
      gradeLevel: grades.isEmpty ? 'عام / كل المراحل' : grades.first,
      gradeLevels: grades,
      excludeFromAverage: m['exclude_from_average'] == true,
      description: '${m['description'] ?? ''}',
      orderIndex: (m['order_index'] as num?)?.toInt(),
      academicYearId: '${m['academic_year_id'] ?? ''}',
      syncStatus: '${m['sync_status'] ?? 'synced'}',
      createdAt: m['created_at']?.toString(),
      updatedAt: m['updated_at']?.toString(),
    );
  }
}

/// قسط في خطة مرحلة — `PlanItem`. الطالب يأخذ نسخته الخاصة منه عند تسجيله.
class PlanItem {
  const PlanItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.dueDate,
    this.monthFraction,
  });

  final String id;
  final String title;
  final double amount;

  /// تاريخ الاستحقاق بصيغة `YYYY-MM-DD`.
  final String dueDate;

  /// دفعة آخر الفصل الناقصة: أيامها ÷ 30. الخصم الثابت يُقسم بالنسبة نفسها كالمبلغ.
  final double? monthFraction;

  PlanItem copyWith({String? title, double? amount, String? dueDate}) =>
      PlanItem(
        id: id,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        dueDate: dueDate ?? this.dueDate,
        monthFraction: monthFraction,
      );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'amount': amount,
    'due_date': dueDate,
  };

  factory PlanItem.fromMap(Map<String, dynamic> m) => PlanItem(
    id: '${m['id'] ?? ''}',
    title: '${m['title'] ?? 'قسط'}',
    amount: (m['amount'] as num?)?.toDouble() ?? 0,
    dueDate: '${m['due_date'] ?? ''}',
  );
}

/// المرحلة الدراسية وخطتها المالية.
///
/// [monthlyFee] قيمة القسط الافتراضية التي يُبنى منها الجدول، و[planItems] الجدول
/// نفسه بعد ضبطه. التواريخ تخص المرحلة وحدها: صفوف الروضة لا تدرس بالضرورة أشهر
/// التوجيهي نفسها، وهو ما كانت «أشهر الدوام» العامة تفترضه.
class GradeFee {
  GradeFee({
    required this.id,
    required this.gradeName,
    required this.monthlyFee,
    this.tier = 'secondary',
    this.orderIndex = 0,
    this.isCustom = false,
    this.term1Start = '',
    this.term1End = '',
    this.term2Start = '',
    this.term2End = '',
    this.planItems = const [],
    this.feeMode = 'installments',
    this.academicYearId = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  String gradeName;
  double monthlyFee;
  String tier;
  int orderIndex;
  bool isCustom;

  /// تواريخ فصلي المرحلة بصيغة `YYYY-MM-DD`، والفارغ يعني لم تُضبط بعد.
  String term1Start;
  String term1End;
  String term2Start;
  String term2End;

  /// جدول أقساط المرحلة؛ فارغٌ حين لم تُضبط خطتها.
  List<PlanItem> planItems;

  /// نظام الرسوم — `fee_mode`: `installments` خطة بتواريخ ثابتة للمرحلة ([planItems])،
  /// و`monthly` [monthlyFee] كل شهر من تاريخ تسجيل الطالب داخل فصول المرحلة.
  String feeMode;

  String academicYearId;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'grade_name': gradeName,
    'monthly_fee': monthlyFee,
    'order_index': orderIndex,
    'is_custom': isCustom,
    'stage_tier': tier,
    'term_1_start': term1Start.isEmpty ? null : term1Start,
    'term_1_end': term1End.isEmpty ? null : term1End,
    'term_2_start': term2Start.isEmpty ? null : term2Start,
    'term_2_end': term2End.isEmpty ? null : term2End,
    'plan_items': [for (final i in planItems) i.toMap()],
    'fee_mode': feeMode,
    'academic_year_id': academicYearId.isEmpty ? null : academicYearId,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory GradeFee.fromCloud(Map<String, dynamic> m) {
    final items = m['plan_items'];
    return GradeFee(
      id: '${m['id']}',
      gradeName: '${m['grade_name'] ?? ''}',
      monthlyFee: (m['monthly_fee'] as num?)?.toDouble() ?? 0,
      tier: '${m['stage_tier'] ?? 'secondary'}',
      orderIndex: (m['order_index'] as num?)?.toInt() ?? 0,
      isCustom: m['is_custom'] == true,
      term1Start: '${m['term_1_start'] ?? ''}',
      term1End: '${m['term_1_end'] ?? ''}',
      term2Start: '${m['term_2_start'] ?? ''}',
      term2End: '${m['term_2_end'] ?? ''}',
      planItems: [
        for (final e in (items is List ? items : const []))
          if (e is Map) PlanItem.fromMap(Map<String, dynamic>.from(e)),
      ],
      feeMode: m['fee_mode'] == 'monthly' ? 'monthly' : 'installments',
      academicYearId: '${m['academic_year_id'] ?? ''}',
      syncStatus: '${m['sync_status'] ?? 'synced'}',
      createdAt: m['created_at']?.toString(),
      updatedAt: m['updated_at']?.toString(),
    );
  }
}

class Payment {
  Payment({
    required this.id,
    required this.receiptNumber,
    required this.studentId,
    required this.amount,
    required this.method,
    required this.date,
    this.purpose = 'monthly_fee',
    this.notes = '',
    this.divisionId = '',
    this.reference = '',
    this.senderName = '',
    this.channel = '',
    this.transferDate = '',
    this.customMethodNotes = '',
    this.discountAmount = 0,
    this.discountReason = '',
    this.originalAmount,
    this.studentName = '',
    this.receivedByName = '',
    this.payerName = '',
    this.incomeCategory = '',
    this.installmentId,
    this.groupId,
    this.enrollmentId,
    this.receivedByUserId = '',
    this.remainingAfter = 0,
    this.totalDueAtPayment = 0,
    this.cancelled = false,
    this.cancelReason = '',
    this.reversesPaymentId,
    this.reversedByPaymentId,
    this.academicYearId = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  String receiptNumber;
  final String studentId;
  double amount;
  String method;
  DateTime date;
  final String purpose;
  String notes;
  /// مالية لكل قسم (`division_id`): القسم المعروض عند كتابة صف بلا طالب؛ فارغ = تحت «الكل» وحده.
  String divisionId;
  final String reference;
  final String senderName;
  final String channel;
  String transferDate;
  String customMethodNotes;

  /// خصم مطبَّق على هذه الدفعة — يُحتسب ائتماناً كالمبلغ عند حساب الرصيد.
  final double discountAmount;
  final String discountReason;

  /// المبلغ قبل الخصم إن وُجد.
  final double? originalAmount;

  /// لقطة وقت الإصدار: اسم الطالب واسم المستلم كما كانا حينها، فلا يتغيّر سند
  /// قديم بأثر رجعي إذا تغيّر الاسم أو هوية الجهاز لاحقاً. محلية لكل جهاز كما في
  /// النسخة المكتبية — لا عمود لها في السحابة فتُصفّى عند الرفع.
  String studentName;
  String receivedByName;
  String payerName;
  String incomeCategory;
  String? installmentId;
  final String? groupId;
  final String? enrollmentId;

  /// من قبض الدفعة — مطابق لـ `received_by_user_id`.
  String receivedByUserId;
  double remainingAfter;
  double totalDueAtPayment;
  bool cancelled;
  String cancelReason;
  String? reversesPaymentId;
  String? reversedByPaymentId;
  String academicYearId;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'receipt_number': receiptNumber,
    'student_id': studentId,
    'installment_id': installmentId,
    'group_id': groupId,
    'enrollment_id': enrollmentId,
    'received_by_user_id': receivedByUserId.isEmpty ? null : receivedByUserId,
    'amount': amount,
    'payment_method': method,
    'payment_date': isoDate(date),
    'payment_purpose': purpose,
    'transfer_channel': channel,
    'transfer_date': transferDate,
    'custom_method_notes': customMethodNotes,
    'discount_amount': discountAmount,
    'discount_reason': discountReason.isEmpty ? null : discountReason,
    'original_amount': originalAmount,
    'student_name': studentName.isEmpty ? null : studentName,
    'received_by_name': receivedByName.isEmpty ? null : receivedByName,
    'sender_name': senderName,
    'reference_number': reference,
    'total_due_at_payment': totalDueAtPayment,
    'remaining_balance_after': remainingAfter,
    'is_cancelled': cancelled,
    'cancelled_reason': cancelReason,
    'payer_name': payerName.isEmpty ? null : payerName,
    'income_category': incomeCategory.isEmpty ? null : incomeCategory,
    'reverses_payment_id': reversesPaymentId,
    'reversed_by_payment_id': reversedByPaymentId,
    'academic_year_id': academicYearId.isEmpty ? null : academicYearId,
    'notes': notes,
    'division_id': divisionId.isEmpty ? null : divisionId,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Payment.fromCloud(Map<String, dynamic> m) => Payment(
    id: '${m['id']}',
    receiptNumber: '${m['receipt_number'] ?? ''}',
    studentId: '${m['student_id'] ?? ''}',
    amount: (m['amount'] as num?)?.toDouble() ?? 0,
    method: '${m['payment_method'] ?? 'cash'}',
    date: parseIsoDate('${m['payment_date'] ?? ''}') ?? DateTime.now(),
    purpose: '${m['payment_purpose'] ?? 'monthly_fee'}',
    notes: '${m['notes'] ?? ''}',
    divisionId: '${m['division_id'] ?? ''}',
    reference: '${m['reference_number'] ?? ''}',
    senderName: '${m['sender_name'] ?? ''}',
    channel: '${m['transfer_channel'] ?? ''}',
    transferDate: '${m['transfer_date'] ?? ''}'.split('T').first,
    customMethodNotes: '${m['custom_method_notes'] ?? ''}',
    discountAmount: (m['discount_amount'] as num?)?.toDouble() ?? 0,
    discountReason: '${m['discount_reason'] ?? ''}',
    originalAmount: (m['original_amount'] as num?)?.toDouble(),
    studentName: '${m['student_name'] ?? ''}',
    receivedByName: '${m['received_by_name'] ?? ''}',
    payerName: '${m['payer_name'] ?? ''}',
    incomeCategory: '${m['income_category'] ?? ''}',
    installmentId: m['installment_id']?.toString(),
    groupId: m['group_id']?.toString(),
    enrollmentId: m['enrollment_id']?.toString(),
    receivedByUserId: '${m['received_by_user_id'] ?? ''}',
    remainingAfter: (m['remaining_balance_after'] as num?)?.toDouble() ?? 0,
    totalDueAtPayment: (m['total_due_at_payment'] as num?)?.toDouble() ?? 0,
    cancelled: m['is_cancelled'] == true,
    cancelReason: '${m['cancelled_reason'] ?? ''}',
    reversesPaymentId: m['reverses_payment_id']?.toString(),
    reversedByPaymentId: m['reversed_by_payment_id']?.toString(),
    academicYearId: '${m['academic_year_id'] ?? ''}',
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
  );
}

/// إيراد من غير طالب — يُحفظ كسند قبض عادي كما في `GeneralIncomeForm.tsx`.
///
/// ليس له جدول مستقل: هذا العرض المسمّى يمنع ربط التبرع أو المنحة بطالب، مع
/// إبقاء ترقيم الوصولات والإلغاء والتقارير والمزامنة في جدول `payments`.
class GeneralIncome {
  GeneralIncome({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    this.note = '',
    this.method = 'cash',
    this.academicYearId = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
    this.cancelled = false,
  });

  final String id;
  String title;
  String category;
  double amount;
  DateTime date;
  String note;
  String method;
  String academicYearId;
  String syncStatus;
  String? createdAt;
  String? updatedAt;
  bool cancelled;

  factory GeneralIncome.fromPayment(Payment p) => GeneralIncome(
    id: p.id,
    title: p.payerName,
    category: p.incomeCategory,
    amount: p.amount,
    date: p.date,
    note: p.notes,
    method: p.method,
    academicYearId: p.academicYearId,
    syncStatus: p.syncStatus,
    createdAt: p.createdAt,
    updatedAt: p.updatedAt,
    cancelled: p.cancelled || p.reversedByPaymentId != null,
  );
}

/// تسميات أنواع الطلبات المالية — `FINANCE_REQUEST_LABELS`.
const financeRequestLabels = <String, String>{
  'installment_discount': 'خصم أو إعفاء على قسط',
  'installment_remove': 'حذف رسم',
  'student_discount': 'خصم للطالب',
  'refund': 'رد مبلغ',
  'payment_cancel': 'إلغاء أو عكس سند',
};

/// تسميات حركات سجل الرقابة — `AUDIT_ACTION_LABELS`.
const financeAuditActionLabels = <String, String>{
  'payment_cancel': 'إلغاء سند',
  'spend_cancel': 'إلغاء سند صرف',
  'year_closed': 'إقفال سنة',
  'year_reopened': 'فتح إقفال سنة',
  'payment_reverse': 'عكس سند',
  'payment_discount': 'خصم عند القبض',
  'installment_discount': 'خصم على قسط',
  'installment_exempt': 'إعفاء من قسط',
  'installment_discount_removed': 'إزالة خصم قسط',
  'installment_removed': 'حذف رسم',
  'extra_charge': 'رسم خاص',
  'student_discount': 'خصم للطالب',
  'student_discount_removed': 'إزالة خصم الطالب',
  'refund': 'رد مبلغ',
  'credit_forfeit': 'إسقاط رصيد',
  'request_submitted': 'طلب موافقة',
  'request_approved': 'موافقة على طلب',
  'request_rejected': 'رفض طلب',
  'payment_request_approved': 'قبول دفعة ولي أمر',
  'payment_request_rejected': 'رفض دفعة ولي أمر',
  'student_deleted': 'حذف طالب عليه رسوم',
};

/// الكشف كله يُرفض إن كانت فيه علامة خارج حدودها: سالبة أو فوق العلامة الكاملة كانت
/// تُحفظ فتُفسد المعدلات والشهادات — `EvaluationService.save`. العلامة الكاملة
/// الفارغة (0) تُعدّ 100.
void checkScoreBounds(Iterable<double?> scores, double maxScore) {
  final max = maxScore == 0 ? 100.0 : maxScore;
  if (!(max > 0)) throw StoreException('العلامة الكاملة يجب أن تكون أكبر من صفر');
  for (final s in scores) {
    final score = s ?? 0;
    if (!(score >= 0) || score > max) throw StoreException('العلامة بين 0 و ${trimNum(max)}');
  }
}

String financeRequestLabel(String kind) => financeRequestLabels[kind] ?? kind;

String financeAuditActionLabel(String action) =>
    financeAuditActionLabels[action] ?? action;

/// طلب موافقة مالية قادم من أجهزة المنشأة.
class FinanceRequest {
  FinanceRequest({
    required this.id,
    required this.kind,
    required this.status,
    required this.summary,
    required this.requestedByName,
    this.requestedById = '',
    this.studentId = '',
    this.studentName = '',
    this.targetId = '',
    this.payload = const {},
    this.amount,
    this.reason = '',
    this.decidedById = '',
    this.decidedByName = '',
    this.decidedAt,
    this.decisionNote = '',
    this.createdAt,
    this.updatedAt,
    this.syncStatus = 'synced',
  });

  final String id;
  String kind;
  String status;
  String summary;
  String studentId;
  String studentName;
  String targetId;
  Map<String, dynamic> payload;
  double? amount;
  String reason;
  String requestedById;
  String requestedByName;
  String decidedById;
  String decidedByName;
  String? decidedAt;
  String decisionNote;
  String? createdAt;
  String? updatedAt;
  String syncStatus;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'kind': kind,
    'status': status,
    'summary': summary,
    'student_id': studentId.isEmpty ? null : studentId,
    'student_name': studentName.isEmpty ? null : studentName,
    'target_id': targetId.isEmpty ? null : targetId,
    'payload': payload,
    'amount': amount,
    'reason': reason.isEmpty ? null : reason,
    'requested_by_id': requestedById,
    'requested_by_name': requestedByName,
    'decided_by_id': decidedById.isEmpty ? null : decidedById,
    'decided_by_name': decidedByName.isEmpty ? null : decidedByName,
    'decided_at': decidedAt,
    'decision_note': decisionNote.isEmpty ? null : decisionNote,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory FinanceRequest.fromCloud(Map<String, dynamic> m) => FinanceRequest(
    id: '${m['id']}',
    kind: '${m['kind'] ?? ''}',
    status: '${m['status'] ?? 'pending'}',
    summary: '${m['summary'] ?? ''}',
    studentId: '${m['student_id'] ?? ''}',
    studentName: '${m['student_name'] ?? ''}',
    targetId: '${m['target_id'] ?? ''}',
    payload: m['payload'] is Map
        ? Map<String, dynamic>.from(m['payload'] as Map)
        : const {},
    amount: (m['amount'] as num?)?.toDouble(),
    reason: '${m['reason'] ?? ''}',
    requestedById: '${m['requested_by_id'] ?? ''}',
    requestedByName: '${m['requested_by_name'] ?? ''}',
    decidedById: '${m['decided_by_id'] ?? ''}',
    decidedByName: '${m['decided_by_name'] ?? ''}',
    decidedAt: m['decided_at']?.toString(),
    decisionNote: '${m['decision_note'] ?? ''}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
    syncStatus: '${m['sync_status'] ?? 'synced'}',
  );
}

const paymentRequestStatusLabels = <String, String>{
  'pending': 'قيد المراجعة',
  // لا «مقبول»: في المدرسة هي تقدير علامة
  'approved': 'اعتُمد',
  'rejected': 'مرفوض',
};

/// أقل طول لسبب الرفض: «لا» أو «خطأ» لا تخبر ولي الأمر ماذا يصلح.
const minRejectionReason = 10;

/// أسباب الرفض الشائعة: تُختار ثم تُكمَّل بالتفصيل.
const rejectionReasonPresets = [
  'المبلغ في الإشعار لا يطابق المبلغ المُدخل',
  'صورة الإشعار غير واضحة، أعد إرسالها بصورة أوضح',
  'لم يصل التحويل إلى حساب المدرسة حتى الآن',
  'الإشعار مرسل مسبقاً في طلب آخر',
  'التحويل إلى حساب غير حساب المدرسة',
];

const maxRequestImages = 3;

/// طلب دفع من ولي الأمر — `PaymentRequest`: حوّل ثم أرسل صورة الإشعار من بوابته.
///
/// لا يمسّ حساب الطالب وهو معلق. الموافقة تُصدر سند قبض عادياً ([paymentId]) فيُحسب
/// له كأي دفعة، والرفض يحمل سبباً مكتوباً يراه ولي الأمر. الصور في حاوية خاصة
/// `payment-requests`، والصف يحمل مساراتها فقط.
class PaymentRequest {
  PaymentRequest({
    required this.id,
    required this.studentId,
    required this.amount,
    required this.senderName,
    this.studentName = '',
    this.paymentMethod = '',
    this.transferChannel = '',
    this.transferDate = '',
    this.referenceNumber = '',
    this.notes = '',
    this.imagePaths = const [],
    this.status = 'pending',
    this.rejectionReason = '',
    this.decidedById = '',
    this.decidedByName = '',
    this.decidedAt,
    this.paymentId = '',
    this.createdAt,
    this.updatedAt,
    this.syncStatus = 'synced',
    this.allocations = const [],
    this.paymentIds = const [],
  });

  /// دفعة عائلية: توزيع المبلغ على الأبناء. `studentId` هو الابن الذي دخل منه ولي الأمر،
  /// و`amount` مجموع التوزيع، والقبول يُصدر سنداً لكل ابن.
  List<({String studentId, String studentName, double amount})> allocations;

  /// كل السندات الصادرة بقبول دفعة عائلية.
  List<String> paymentIds;

  /// الطلب لأكثر من ابن — `isFamilyRequest`.
  bool get isFamily => allocations.length > 1;

  /// نصيب الابن من الطلب: توزيعه في الدفعة العائلية، أو مبلغ الطلب كله — `requestShare`.
  double shareOf(String id) =>
      isFamily ? (allocations.where((a) => a.studentId == id).firstOrNull?.amount ?? 0) : amount;

  final String id;
  final String studentId;
  String studentName;
  double amount;

  /// اسم صاحب الحساب الذي حوّل.
  String senderName;

  /// وسيلة الدفع التي حُوّل إليها (معرّفها في `payment_methods`).
  String paymentMethod;

  /// اسم الوسيلة وقت الإرسال: يبقى مقروءاً لو حُذفت الوسيلة لاحقاً.
  String transferChannel;
  String transferDate;
  String referenceNumber;
  String notes;
  List<String> imagePaths;

  /// `pending | approved | rejected`
  String status;
  String rejectionReason;
  String decidedById;
  String decidedByName;
  String? decidedAt;

  /// سند القبض الذي صدر بالموافقة.
  String paymentId;
  String? createdAt;
  String? updatedAt;
  String syncStatus;

  String get statusLabel => paymentRequestStatusLabels[status] ?? status;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'student_id': studentId,
    'student_name': studentName.isEmpty ? null : studentName,
    'amount': amount,
    'sender_name': senderName,
    'payment_method': paymentMethod.isEmpty ? null : paymentMethod,
    'transfer_channel': transferChannel.isEmpty ? null : transferChannel,
    'transfer_date': transferDate.isEmpty ? null : transferDate,
    'reference_number': referenceNumber.isEmpty ? null : referenceNumber,
    'notes': notes.isEmpty ? null : notes,
    'image_paths': imagePaths,
    'status': status,
    'rejection_reason': rejectionReason.isEmpty ? null : rejectionReason,
    'decided_by_id': decidedById.isEmpty ? null : decidedById,
    'decided_by_name': decidedByName.isEmpty ? null : decidedByName,
    'decided_at': decidedAt,
    'payment_id': paymentId.isEmpty ? null : paymentId,
    'allocations': allocations.isEmpty
        ? null
        : [
            for (final a in allocations)
              {'student_id': a.studentId, 'student_name': a.studentName, 'amount': a.amount},
          ],
    'payment_ids': paymentIds.isEmpty ? null : paymentIds,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory PaymentRequest.fromCloud(Map<String, dynamic> m) => PaymentRequest(
    id: '${m['id']}',
    studentId: '${m['student_id'] ?? ''}',
    studentName: '${m['student_name'] ?? ''}',
    amount: m['amount'] is num ? (m['amount'] as num).toDouble() : double.tryParse('${m['amount']}') ?? 0,
    senderName: '${m['sender_name'] ?? ''}',
    paymentMethod: '${m['payment_method'] ?? ''}',
    transferChannel: '${m['transfer_channel'] ?? ''}',
    transferDate: '${m['transfer_date'] ?? ''}'.split('T').first,
    referenceNumber: '${m['reference_number'] ?? ''}',
    notes: '${m['notes'] ?? ''}',
    imagePaths: [
      if (m['image_paths'] is List)
        for (final p in m['image_paths'] as List)
          if ('$p'.isNotEmpty) '$p',
    ],
    status: '${m['status'] ?? 'pending'}',
    rejectionReason: '${m['rejection_reason'] ?? ''}',
    decidedById: '${m['decided_by_id'] ?? ''}',
    decidedByName: '${m['decided_by_name'] ?? ''}',
    decidedAt: m['decided_at']?.toString(),
    paymentId: '${m['payment_id'] ?? ''}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    allocations: [
      if (m['allocations'] is List)
        for (final a in m['allocations'] as List)
          if (a is Map)
            (
              studentId: '${a['student_id'] ?? ''}',
              studentName: '${a['student_name'] ?? ''}',
              amount: a['amount'] is num ? (a['amount'] as num).toDouble() : double.tryParse('${a['amount']}') ?? 0,
            ),
    ],
    paymentIds: [
      if (m['payment_ids'] is List)
        for (final p in m['payment_ids'] as List) '$p',
    ],
  );
}

/// سطر غير قابل للتعديل في سجل الحركات المالية الحساسة.
class FinanceAuditEntry {
  FinanceAuditEntry({
    required this.id,
    required this.action,
    required this.summary,
    required this.userName,
    this.userId = '',
    this.studentId = '',
    this.studentName = '',
    this.entityId = '',
    this.amount,
    this.reason = '',
    this.createdAt,
    this.updatedAt,
    this.syncStatus = 'synced',
  });

  final String id;
  String action;
  String summary;
  String userName;
  String userId;
  String studentId;
  String studentName;
  String entityId;
  double? amount;
  String reason;
  String? createdAt;
  String? updatedAt;
  String syncStatus;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'action': action,
    'summary': summary,
    'student_id': studentId.isEmpty ? null : studentId,
    'student_name': studentName.isEmpty ? null : studentName,
    'entity_id': entityId.isEmpty ? null : entityId,
    'amount': amount,
    'reason': reason.isEmpty ? null : reason,
    'user_name': userName,
    'user_id': userId,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory FinanceAuditEntry.fromCloud(Map<String, dynamic> m) =>
      FinanceAuditEntry(
        id: '${m['id']}',
        action: '${m['action'] ?? ''}',
        summary: '${m['summary'] ?? ''}',
        userName: '${m['user_name'] ?? ''}',
        userId: '${m['user_id'] ?? ''}',
        studentId: '${m['student_id'] ?? ''}',
        studentName: '${m['student_name'] ?? ''}',
        entityId: '${m['entity_id'] ?? ''}',
        amount: (m['amount'] as num?)?.toDouble(),
        reason: '${m['reason'] ?? ''}',
        createdAt: m['created_at']?.toString(),
        updatedAt: m['updated_at']?.toString(),
        syncStatus: '${m['sync_status'] ?? 'synced'}',
      );
}

/// أنواع التقييم — مطابق لـ `EVALUATION_TYPE_LABELS` في types/evaluation.ts
const evaluationTypeNames = {
  'quiz': 'اختبار قصير',
  'monthly': 'اختبار شهري',
  'final': 'امتحان نهائي',
  'activity': 'نشاط وواجبات',
  'behavior': 'سلوك ومواظبة',
};

/// تقييم ودرجة طالب — المقابل لـ `StudentEvaluation` في types/evaluation.ts.
///
/// ليس ملاحظة عابرة كما كان: عنوان ودرجة من درجة قصوى وتاريخ ونوع، وهي
/// الحقول التي أضافتها هجرة `20260910_evaluations_expansion.sql`.
/// «غائب» و«معفى» بدل العلامة — `SCORE_STATUS_LABELS`.
///
/// الغائب يُحسب صفراً ويُعرض «غائب»، والمعفى خارج كل معدل كأن الاختبار لم يُعقد له.
const scoreStatusLabels = <String, String>{'absent': 'غائب', 'exempt': 'معفى'};

/// الحالة السارية، والفارغ علامة عادية — `scoreStatusOf`: لا تسري إلا والعلامة صفر،
/// فتطبيق قديم عدّل علامة غائب إلى 15 دون أن يمسح الحالة تبقى علامته 15.
String effectiveScoreStatus(String? status, num? score) {
  if ((status == 'absent' || status == 'exempt') && !((score ?? 0) > 0)) return status!;
  return '';
}

/// متوسط النسب بلا المعفى؛ `null` إن لم يبقَ ما يُحسب — `averagePercent`.
double? averageEvaluationPercent(Iterable<Evaluation> list) {
  final counted = list.where((e) => !e.isExempt).toList();
  if (counted.isEmpty) return null;
  return counted.fold<double>(0, (a, e) => a + e.percent) / counted.length;
}

class Evaluation {
  Evaluation({
    required this.id,
    required this.studentId,
    required this.title,
    required this.score,
    this.groupId = '',
    this.subjectId = '',
    this.teacherId = '',
    this.maxScore = 100,
    this.evaluationDate = '',
    this.type = 'quiz',
    this.notes = '',
    this.term = '',
    this.componentId = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
    this.recordedBy = '',
    this.updatedBy = '',
    this.scoreStatus = '',
  });

  final String id;
  String studentId;
  String groupId;
  String subjectId;
  String teacherId;
  String title;
  double score;

  /// `score_status` كما خُزّن؛ يُقرأ بـ [status].
  String scoreStatus;
  double maxScore;
  String evaluationDate;
  String type;
  String notes;

  /// ربطٌ اختياري بمخطط علامات المدرسة: `term_1` أو `term_2`، ومعرّف المكوّن.
  /// يبقى فارغاً لمن لم يعرّف مخططاً — لا هجرة قسرية للتقييمات القديمة.
  String term;
  String componentId;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  /// من رصدها ومن عدّلها آخراً كما يُعرض: «المعلم: ...» أو «الإدارة: ...» —
  /// `recorded_by` / `updated_by` (مهاجرة 20261022). القديمة فارغة.
  String recordedBy;
  String updatedBy;

  /// الحالة السارية: `absent` أو `exempt` أو فارغ.
  String get status => effectiveScoreStatus(scoreStatus, score);
  bool get isExempt => status == 'exempt';

  /// العلامة كما تُعرض: «غائب» و«معفى» بدل الصفر — `scoreText`.
  String get statusLabel => scoreStatusLabels[status] ?? '';

  /// النسبة المئوية. الدرجة القصوى صفراً تعني تقييماً بلا وزن لا قسمةً على صفر.
  int get percent {
    if (maxScore <= 0) return 0;
    // درجة تتجاوز القصوى — خطأ إدخال أو قصوى عُدّلت بعد الرصد — كانت تُخرج
    // نسبة كـ 112%، وتُفسد المعدل العام معها
    return ((score / maxScore) * 100).round().clamp(0, 100);
  }

  /// النجاح عند 50% فأكثر — نفس العتبة في `stats` بصفحة Evaluations.tsx
  bool get passed => percent >= 50;

  String get typeLabel => evaluationTypeNames[type] ?? type;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'student_id': studentId,
    'group_id': groupId.isEmpty ? null : groupId,
    'subject_id': subjectId.isEmpty ? null : subjectId,
    'teacher_id': teacherId.isEmpty ? null : teacherId,
    'title': title,
    'score': score,
    'max_score': maxScore,
    'evaluation_date': evaluationDate,
    'type': type,
    'notes': notes.isEmpty ? null : notes,
    'term': term.isEmpty ? null : term,
    'component_id': componentId.isEmpty ? null : componentId,
    'recorded_by': recordedBy.isEmpty ? null : recordedBy,
    'updated_by': updatedBy.isEmpty ? null : updatedBy,
    'score_status': scoreStatus.isEmpty ? null : scoreStatus,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'sync_status': syncStatus,
  };

  factory Evaluation.fromCloud(Map<String, dynamic> m) => Evaluation(
    id: '${m['id']}',
    studentId: '${m['student_id'] ?? ''}',
    groupId: '${m['group_id'] ?? ''}',
    subjectId: '${m['subject_id'] ?? ''}',
    teacherId: '${m['teacher_id'] ?? ''}',
    title: '${m['title'] ?? ''}',
    score: (m['score'] as num?)?.toDouble() ?? 0,
    // العمود أُضيف بافتراضي 100؛ صفٌّ قديم بلا قيمة لا يجوز أن يصير 0
    maxScore: (m['max_score'] as num?)?.toDouble() ?? 100,
    evaluationDate: '${m['evaluation_date'] ?? ''}'.split('T').first,
    type: '${m['type'] ?? 'quiz'}',
    notes: '${m['notes'] ?? ''}',
    term: '${m['term'] ?? ''}',
    componentId: '${m['component_id'] ?? ''}',
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
    recordedBy: '${m['recorded_by'] ?? ''}',
    updatedBy: '${m['updated_by'] ?? ''}',
    scoreStatus: '${m['score_status'] ?? ''}',
  );
}

/// طرق صرف سندات المصروفات وأجور المعلمين — مطابق لـ
/// `Expense.payment_method` و `TeacherPayout.payment_method` في types/payment.ts.
/// أضيق من `paymentMethodNames` عمداً: المحافظ الإلكترونية للقبض لا للصرف.
const expenseMethodNames = {
  'cash': 'نقداً',
  'bank_transfer': 'تحويل بنكي',
  'cheque': 'شيك',
  'other': 'أخرى',
};

/// بنود المصروفات كما تظهر في نافذة «تسجيل سند صرف جديد» في Finance.tsx
const expenseCategories = [
  'تشغيل وإيجار',
  'ضيافة ونظافة',
  'قرطاسية ومطبوعات',
  'صيانة ومعدات',
  'كهرباء وإنترنت',
  'أخرى',
];

/// «أخرى» تُعرض «مصاريف أخرى» في القائمة وتُحفظ «أخرى» — كما في النسخة المكتبية
String expenseCategoryLabel(String id) => id == 'أخرى' ? 'مصاريف أخرى' : id;

/// سند صرف تشغيلي — المقابل لـ `Expense` في types/payment.ts
class Expense {
  Expense({
    required this.id,
    required this.category,
    required this.description,
    required this.amount,
    required this.expenseDate,
    this.recordedByUserId = '',
    this.recordedByName = '',
    this.method = 'cash',
    this.notes = '',
    this.divisionId = '',
    this.kind = 'expense',
    this.toMethod = '',
    this.cancelled = false,
    this.cancelReason = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  String category;
  String description;
  double amount;
  String expenseDate;

  /// مصروف ينقص الربح، أو مسحوبات من الربح، أو تحويل بين صناديق لا يمسّه — [expenseKindNames].
  String kind;
  String recordedByUserId;

  /// اسم من سجّل السند لحظة تسجيله — لقطة محلية لا تتغير بأثر رجعي.
  String recordedByName;
  String method;
  String notes;
  /// مالية لكل قسم (`division_id`): القسم المعروض عند كتابة صف بلا طالب؛ فارغ = تحت «الكل» وحده.
  String divisionId;

  /// التحويل: الحساب المستلِم — `to_payment_method`. الغائب في تحويل قديم يخرج فقط.
  String toMethod;

  /// تحويل بين حسابين له مستلِم مختلف عن المصدر — `isTransferIn`.
  bool get isTransferIn => kind == 'transfer' && toMethod.isNotEmpty && toMethod != method;

  /// سند أُلغي بسببه: يبقى في السجل ويخرج من كل مجموع — `is_cancelled`.
  bool cancelled;
  String cancelReason;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'category': category,
    'description': description,
    'amount': amount,
    'expense_date': expenseDate,
    'recorded_by_user_id': recordedByUserId.isEmpty ? null : recordedByUserId,
    'recorded_by_name': recordedByName.isEmpty ? null : recordedByName,
    'payment_method': method,
    'notes': notes.isEmpty ? null : notes,
    'division_id': divisionId.isEmpty ? null : divisionId,
    'kind': kind,
    'to_payment_method': toMethod.isEmpty ? null : toMethod,
    'is_cancelled': cancelled,
    'cancelled_reason': cancelReason.isEmpty ? null : cancelReason,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'sync_status': syncStatus,
  };

  factory Expense.fromCloud(Map<String, dynamic> m) => Expense(
    id: '${m['id']}',
    category: '${m['category'] ?? ''}',
    description: '${m['description'] ?? ''}',
    amount: (m['amount'] as num?)?.toDouble() ?? 0,
    expenseDate: '${m['expense_date'] ?? ''}'.split('T').first,
    recordedByUserId: '${m['recorded_by_user_id'] ?? ''}',
    recordedByName: '${m['recorded_by_name'] ?? ''}',
    method: '${m['payment_method'] ?? 'cash'}',
    notes: '${m['notes'] ?? ''}',
    divisionId: '${m['division_id'] ?? ''}',
    kind: '${m['kind'] ?? 'expense'}',
    toMethod: '${m['to_payment_method'] ?? ''}',
    cancelled: m['is_cancelled'] == true,
    cancelReason: '${m['cancelled_reason'] ?? ''}',
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
  );
}

/// أنواع سند الصرف — `EXPENSE_KIND_NAMES`.
const expenseKindNames = <String, String>{
  'expense': 'مصروف',
  'draw': 'مسحوبات',
  'transfer': 'تحويل',
};

/// نوع السند، والغائب أو المجهول مصروف — `expenseKindOf`.
String expenseKindOf(Expense e) => e.kind == 'draw' || e.kind == 'transfer' ? e.kind : 'expense';

/// دفعة أجر معلم — المقابل لـ `TeacherPayout` في types/payment.ts
class TeacherPayout {
  TeacherPayout({
    required this.id,
    required this.teacherId,
    required this.amount,
    required this.paymentDate,
    this.groupId = '',
    this.payoutType = 'salary',
    this.periodStart = '',
    this.periodEnd = '',
    this.paidByUserId = '',
    this.teacherName = '',
    this.paidByName = '',
    this.method = 'cash',
    this.notes = '',
    this.divisionId = '',
    this.paidTo = '',
    this.cancelled = false,
    this.cancelReason = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  String teacherId;
  String groupId;
  double amount;

  /// راتب أو سلفة أو مكافأة — للتمييز في كشف المعلم لا لتوليد مطالبة.
  String payoutType;

  String periodStart;
  String periodEnd;
  String paymentDate;
  String paidByUserId;

  /// لقطة وقت الصرف: اسم المعلم واسم من صرف، محليتان لا تتغيران بأثر رجعي.
  String teacherName;
  String paidByName;
  String method;
  String notes;
  /// مالية لكل قسم (`division_id`): القسم المعروض عند كتابة صف بلا طالب؛ فارغ = تحت «الكل» وحده.
  String divisionId;

  /// حساب الموظف الذي استلم عليه (بنك، محفظة، نقداً) — `paid_to`. الراتب يُصرف على دفعات
  /// من حسابات مختلفة.
  String paidTo;

  /// سند أُلغي بسببه — كالمصروف.
  bool cancelled;
  String cancelReason;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'teacher_id': teacherId,
    'group_id': groupId.isEmpty ? null : groupId,
    'amount': amount,
    'payout_type': payoutType,
    'period_start': periodStart.isEmpty ? null : periodStart,
    'period_end': periodEnd.isEmpty ? null : periodEnd,
    'payment_date': paymentDate,
    'paid_by_user_id': paidByUserId.isEmpty ? null : paidByUserId,
    'teacher_name': teacherName.isEmpty ? null : teacherName,
    'paid_by_name': paidByName.isEmpty ? null : paidByName,
    'payment_method': method,
    'notes': notes.isEmpty ? null : notes,
    'division_id': divisionId.isEmpty ? null : divisionId,
    'paid_to': paidTo.isEmpty ? null : paidTo,
    'is_cancelled': cancelled,
    'cancelled_reason': cancelReason.isEmpty ? null : cancelReason,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'sync_status': syncStatus,
  };

  factory TeacherPayout.fromCloud(Map<String, dynamic> m) => TeacherPayout(
    id: '${m['id']}',
    teacherId: '${m['teacher_id'] ?? ''}',
    groupId: '${m['group_id'] ?? ''}',
    amount: (m['amount'] as num?)?.toDouble() ?? 0,
    payoutType: '${m['payout_type'] ?? 'salary'}',
    periodStart: '${m['period_start'] ?? ''}'.split('T').first,
    periodEnd: '${m['period_end'] ?? ''}'.split('T').first,
    paymentDate: '${m['payment_date'] ?? ''}'.split('T').first,
    paidByUserId: '${m['paid_by_user_id'] ?? ''}',
    teacherName: '${m['teacher_name'] ?? ''}',
    paidByName: '${m['paid_by_name'] ?? ''}',
    method: '${m['payment_method'] ?? 'cash'}',
    notes: '${m['notes'] ?? ''}',
    divisionId: '${m['division_id'] ?? ''}',
    paidTo: '${m['paid_to'] ?? ''}'.trim(),
    cancelled: m['is_cancelled'] == true,
    cancelReason: '${m['cancelled_reason'] ?? ''}',
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
  );
}

class Installment {
  Installment({
    required this.id,
    required this.studentId,
    required this.title,
    required this.amount,
    required this.dueDate,
    this.originalAmount,
    this.paidAmount = 0,
    this.isExempt = false,
    this.exemptReason = '',
    this.discountAmount = 0,
    this.discountReason = '',
    this.planDiscountShare,
    this.seatDeduction = 0,
    this.academicYearId = '',
    this.status = 'unpaid',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String studentId;
  String title;
  double amount;

  /// قيمته قبل الخصم إن خُصم منه؛ يبقى الخصم ظاهراً في كشف الطالب.
  double? originalAmount;

  DateTime dueDate;
  double paidAmount;

  /// إعفاء كامل من المطالبة — `is_exempt` في الويب. لا يدخل الرصيد ولا المستحق.
  bool isExempt;
  String exemptReason;

  double discountAmount;
  String discountReason;
  /// حصة خصم الطالب من سعر الخطة وقت البناء — `null` إن لم يُحفظ (سجلات قديمة).
  double? planDiscountShare;
  double seatDeduction;
  String academicYearId;

  String status;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  /// المبلغ المطالَب به: صفر إن كان القسط معفىً — `chargeableAmount`.
  double get chargeable => isExempt ? 0.0 : amount;

  double get remaining {
    final r = chargeable - paidAmount;
    if (r < 0) return 0;
    return r;
  }

  bool get isPaid => remaining <= 0.005;

  /// الحالة المعتمدة المشتقّة من المبالغ — لا تعتمد على قيمة مخزّنة قد تكون قديمة.
  String get _effectiveStatus {
    if (chargeable <= 0.005 || paidAmount >= chargeable - 0.005) return 'paid';
    if (paidAmount <= 0.005) return 'unpaid';
    return 'partially_paid';
  }

  /// إعادة حساب الحالة بعد أي تغيّر في المسدَّد.
  /// القيم المعتمدة هي `unpaid | partially_paid | paid` فقط.
  void refreshStatus() => status = _effectiveStatus;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'student_id': studentId,
    'title': title,
    'amount': amount,
    'original_amount': originalAmount,
    'due_date': isoDate(dueDate),
    'paid_amount': paidAmount,
    'is_exempt': isExempt,
    'exempt_reason': exemptReason.isEmpty ? null : exemptReason,
    'discount_amount': discountAmount,
    'discount_reason': discountReason.isEmpty ? null : discountReason,
    'plan_discount_share': planDiscountShare,
    'seat_deduction': seatDeduction,
    if (academicYearId.isNotEmpty) 'academic_year_id': academicYearId,
    'status': _effectiveStatus,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Installment.fromCloud(Map<String, dynamic> m) => Installment(
    id: '${m['id']}',
    studentId: '${m['student_id'] ?? ''}',
    title: '${m['title'] ?? 'قسط'}',
    amount: (m['amount'] as num?)?.toDouble() ?? 0,
    originalAmount: (m['original_amount'] as num?)?.toDouble(),
    dueDate: parseIsoDate('${m['due_date'] ?? ''}') ?? DateTime.now(),
    paidAmount: (m['paid_amount'] as num?)?.toDouble() ?? 0,
    isExempt: m['is_exempt'] == true,
    exemptReason: '${m['exempt_reason'] ?? ''}',
    discountAmount: (m['discount_amount'] as num?)?.toDouble() ?? 0,
    discountReason: '${m['discount_reason'] ?? ''}',
    planDiscountShare: (m['plan_discount_share'] as num?)?.toDouble(),
    seatDeduction: (m['seat_deduction'] as num?)?.toDouble() ?? 0,
    academicYearId: '${m['academic_year_id'] ?? ''}',
    status: '${m['status'] ?? 'pending'}',
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
  );
}

class AttendanceMark {
  AttendanceMark({
    required this.studentId,
    required this.date,
    required this.status,
    String? id,
    this.sessionId = '',
    this.markedByUserId = '',
    this.notes = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  }) : id = id ?? 'att-$studentId-$date';

  final String id;
  final String studentId;
  final String date;
  String status;
  String sessionId;
  String markedByUserId;
  String notes;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    // عمود محلي فقط: `sanitizePayload` يُسقطه قبل الرفع، ويبقى على القرص
    // حتى لا يضيع اليوم المرصود عند إعادة تشغيل التطبيق.
    'session_date': date,
    'session_id': sessionId.isEmpty ? null : sessionId,
    'student_id': studentId,
    'status': status,
    'marked_by_user_id': markedByUserId.isEmpty ? null : markedByUserId,
    'notes': notes,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory AttendanceMark.fromCloud(Map<String, dynamic> m) => AttendanceMark(
    id: '${m['id']}',
    studentId: '${m['student_id'] ?? ''}',
    date: '${m['session_date'] ?? m['created_at'] ?? ''}'.split('T').first,
    status: '${m['status'] ?? ''}',
    sessionId: '${m['session_id'] ?? ''}',
    markedByUserId: '${m['marked_by_user_id'] ?? ''}',
    notes: '${m['notes'] ?? ''}',
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
  );
}

class AppUser {
  AppUser({
    required this.id,
    required this.name,
    required this.role,
    this.email = '',
    this.isActive = true,
    this.capabilities,
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
    this.nationalId,
    this.username,
    this.authUserId,
  });

  final String id;
  String name;
  String role;
  String email;
  bool isActive;

  /// رقم هوية دخول الموظف واسم دخوله القديم وحسابه: يكتبها الخادم وحده (دالة
  /// staff-accounts) وتصل بالسحب؛ لا تُرفع من جهاز، وكلمته لا تصل الجهاز.
  String? nationalId;
  String? username;
  String? authUserId;

  bool get hasLogin => (nationalId ?? '').isNotEmpty || (username ?? '').isNotEmpty || (authUserId ?? '').isNotEmpty;

  /// التبويبات الظاهرة للحساب. `null` تعني قالب دوره، والقائمة الفارغة لا شيء.
  List<String>? capabilities;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'is_active': isActive,
    'capabilities': capabilities,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'national_id': nationalId,
    'username': username,
    'auth_user_id': authUserId,
  };

  factory AppUser.fromCloud(Map<String, dynamic> m) {
    final raw = m['capabilities'];
    final caps = raw is List ? [for (final e in raw) '$e'] : null;
    return AppUser(
      id: '${m['id']}',
      name: '${m['name'] ?? ''}',
      role: '${m['role'] ?? ''}',
      email: '${m['email'] ?? ''}',
      isActive: m['is_active'] != false,
      capabilities: caps,
      syncStatus: '${m['sync_status'] ?? 'synced'}',
      createdAt: m['created_at']?.toString(),
      updatedAt: m['updated_at']?.toString(),
      nationalId: _optText(m['national_id']),
      username: _optText(m['username']),
      authUserId: _optText(m['auth_user_id']),
    );
  }
}

String? _optText(Object? v) {
  final t = v?.toString().trim() ?? '';
  return t.isEmpty ? null : t;
}

/// مطابق لـ `types/tenant.ts` في النسخة المكتبية.
class Tenant {
  Tenant({
    required this.id,
    required this.name,
    required this.code,
    required this.username,
    required this.password,
    required this.expiresAt,
    this.ownerName = '',
    this.ownerPhone = '',
    this.notes = '',
    this.planType = 'rental',
    this.active = true,
    this.createdAt,
    this.updatedAt,
    this.features,
    this.limits,
    this.isDemo = false,
    this.demoExpiresAt,
  });

  final String id;
  String name;
  String code;
  String username;
  String password;
  DateTime expiresAt;
  String ownerName;
  String ownerPhone;
  String notes;

  /// `rental` = محدد المدة، `lifetime` = دائم.
  String planType;
  bool active;
  String? createdAt;
  String? updatedAt;

  /// ميزات المدرسة كما خزّنها المطور؛ تُقرأ عبر `lib/data/features.dart`.
  Map<String, dynamic>? features;

  /// حدود الاشتراك (`max_students` / `max_storage_mb`).
  Map<String, dynamic>? limits;

  /// مدرسة تجريبية لمدير يجرّب (تُنشأ من لوحة الويب، وتُحذف تلقائياً بعد [demoExpiresAt]).
  /// للقراءة وحدها: لا تُرفع في [toCloud].
  final bool isDemo;
  final DateTime? demoExpiresAt;

  String get plan => planType;
  set plan(String v) => planType = v;

  bool get isLifetime => planType == 'lifetime';

  String get status => active ? 'active' : 'suspended';

  Map<String, dynamic> toCloud() => {
    'id': id,
    'code': code,
    'name': name,
    'app_username': username,

    // `app_password` حُذف من القاعدة: المصادقة صارت عبر Supabase Auth،
    // وكلمات المرور تُدار بدالة السيرفر لا بكتابة عمود من التطبيق
    'plan_type': planType,
    'status': status,
    'expires_at': planType == 'lifetime'
        ? null
        : expiresAt.toUtc().toIso8601String(),
    'owner_name': ownerName,
    'owner_phone': ownerPhone,
    'notes': notes,
    'created_at': createdAt,
    'updated_at': updatedAt,
    if (features != null) 'features': features,
    if (limits != null) 'limits': limits,
  };

  factory Tenant.fromCloud(Map<String, dynamic> m) => Tenant(
    id: '${m['id']}',
    name: '${m['name'] ?? ''}',
    code: '${m['code'] ?? ''}',
    username: '${m['app_username'] ?? ''}',
    password: '${m['app_password'] ?? ''}',
    expiresAt:
        parseIsoDate(m['expires_at']) ??
        DateTime.now().add(const Duration(days: 365)),
    ownerName: '${m['owner_name'] ?? ''}',
    ownerPhone: '${m['owner_phone'] ?? ''}',
    notes: '${m['notes'] ?? ''}',
    planType: '${m['plan_type'] ?? 'rental'}',
    active: '${m['status'] ?? 'active'}' != 'suspended',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
    features: m['features'] is Map ? Map<String, dynamic>.from(m['features'] as Map) : null,
    limits: m['limits'] is Map ? Map<String, dynamic>.from(m['limits'] as Map) : null,
    isDemo: m['is_demo'] == true,
    demoExpiresAt: parseIsoDate(m['demo_expires_at']?.toString()),
  );
}

/// يوم في الأسبوع المدرسي — مطابق لـ `WeekDayInfo` في Attendance.tsx.
class SchoolDay {
  const SchoolDay({
    required this.date,
    required this.dateStr,
    required this.dayName,
    required this.shortDate,
    required this.isToday,
  });

  final DateTime date;
  final String dateStr;
  final String dayName;
  final String shortDate;
  final bool isToday;
}

/// حالات الحضور — مطابق لـ `AttendanceStatus` في types/attendance.ts.
const attendanceStatusNames = {
  'present': 'حاضر',
  'absent': 'غائب',
  'excused': 'معذور',
};

/// أيام الأسبوع — مطابق لـ DAYS_OF_WEEK في shared/constants.ts (0 = الأحد).
const daysOfWeek = [
  'الأحد',
  'الإثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
];

String daysNames(List<int> days) {
  if (days.isEmpty) return 'غير محدد';
  final sorted = [...days]..sort();
  return sorted.map((d) => daysOfWeek[d % 7]).join('، ');
}

/// «16:00:00» → «16:00»، والفارغ يبقى فارغاً.
///
/// مجموعات مواد الشعب تُنشأ بلا وقت في النسخة المكتبية، وقصّ الفارغ كان يرمي
/// `RangeError` فيتوقّف السحب كله عند أول مجموعة منها.
String _hhmm(Object? raw) {
  final text = '${raw ?? ''}'.trim();
  return text.length < 5 ? '' : text.substring(0, 5);
}

/// المجموعة الدراسية — مطابق لـ `Group` في types/common.ts.
class Group {
  Group({
    required this.id,
    required this.name,
    required this.subjectId,
    required this.teacherId,
    this.roomId = '',
    List<String>? roomIds,
    this.gradeLevel = '',
    this.pricePerMonth = 0,
    this.maxStudents,
    List<int>? days,
    this.startTime = '16:00',
    this.endTime = '18:00',
    this.status = 'active',
    this.weeklyPeriods,
    this.academicYearId = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  }) : days = days ?? <int>[],
       roomIds = roomIds ?? <String>[];

  final String id;
  String name;
  String subjectId;
  String teacherId;
  String roomId;

  /// كل الشعب المشتركة في هذا الموديل: المعلم نفسه يدرّس المادة نفسها لأكثر من
  /// شعبة في المرحلة نفسها بسجل مجموعة واحد. [roomId] الشعبة الأساسية للعرض.
  /// حصص المادة في الشعبة أسبوعياً — منها نصيب معلم النسبة.
  final double? weeklyPeriods;

  List<String> roomIds;
  String gradeLevel;
  double pricePerMonth;
  int? maxStudents;
  List<int> days;
  String startTime;
  String endTime;

  /// `active | archived | pending`
  String status;
  String academicYearId;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  bool get isActive => status == 'active';

  String get daysLabel => daysNames(days);

  String get timeLabel => startTime.isEmpty || endTime.isEmpty
      ? 'غير محدد'
      : '$startTime - $endTime';

  /// مجموعة مادة شعبة: وعاء يربط معلم المادة بطلاب الشعبة، بلا أيام ولا رسوم.
  /// تُميَّز عن مجموعة المركز بأنها معلّقة على صف ولا موعد لها.
  bool get isSectionSubject => allRoomIds.isNotEmpty && days.isEmpty;

  /// شعب المجموعة — `getGroupRoomIds`: السجلات القديمة تحمل [roomId] وحده.
  List<String> get allRoomIds => roomIds.isNotEmpty
      ? roomIds
      : (roomId.isEmpty ? const <String>[] : [roomId]);

  bool includesRoom(String id) => allRoomIds.contains(id);

  /// مجموعة مادة مدرسية — `isSchoolGroup`: بلا جدول أسبوعي ولا رسوم شهرية.
  bool get isSchoolGroup =>
      days.isEmpty &&
      startTime.trim().isEmpty &&
      endTime.trim().isEmpty &&
      pricePerMonth == 0;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'name': name,
    'subject_id': subjectId.isEmpty ? null : subjectId,
    'teacher_id': teacherId.isEmpty ? null : teacherId,
    'room_id': roomId.isEmpty ? null : roomId,
    'room_ids': roomIds,
    'weekly_periods': weeklyPeriods,
    'grade_level': gradeLevel,
    'status': status,
    'academic_year_id': academicYearId.isEmpty ? null : academicYearId,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Group.fromCloud(Map<String, dynamic> m) {
    final rawDays = m['days'];
    final days = <int>[];
    if (rawDays is List) {
      for (final d in rawDays) {
        final n = int.tryParse('$d');
        if (n != null) days.add(n);
      }
    }
    return Group(
      weeklyPeriods: m['weekly_periods'] is num ? (m['weekly_periods'] as num).toDouble() : double.tryParse('${m['weekly_periods'] ?? ''}'),
      id: '${m['id']}',
      name: '${m['name'] ?? ''}',
      subjectId: '${m['subject_id'] ?? ''}',
      teacherId: '${m['teacher_id'] ?? ''}',
      roomId: '${m['room_id'] ?? ''}',
      roomIds: [
        if (m['room_ids'] is List)
          for (final id in m['room_ids'] as List)
            if (id != null && '$id'.isNotEmpty) '$id',
      ],
      gradeLevel: '${m['grade_level'] ?? ''}',
      pricePerMonth: (m['price_per_month'] as num?)?.toDouble() ?? 0,
      maxStudents: (m['max_students'] as num?)?.toInt(),
      days: days,
      startTime: _hhmm(m['start_time']),
      endTime: _hhmm(m['end_time']),
      status: '${m['status'] ?? 'active'}',
      academicYearId: '${m['academic_year_id'] ?? ''}',
      syncStatus: '${m['sync_status'] ?? 'synced'}',
      createdAt: m['created_at']?.toString(),
      updatedAt: m['updated_at']?.toString(),
    );
  }
}

/// تسجيل طالب في مجموعة — مطابق لـ `StudentEnrollment` في types/student.ts.
class StudentEnrollment {
  StudentEnrollment({
    required this.id,
    required this.studentId,
    required this.groupId,
    this.roomId = '',
    DateTime? enrolledAt,
    this.status = 'active',
    this.customPrice,
    this.appliedPrice,
    this.discountReason = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  }) : enrolledAt = enrolledAt ?? DateTime.now();

  final String id;
  final String studentId;
  final String groupId;

  /// الشعبة التي جاء منها التسجيل. المجموعة الواحدة تشترك فيها شعب عدة، وفصل
  /// شعبة عنها كان يمسّ طلاب شعبة أخرى اسمها قريب؛ الربط الصريح يحصره في طلابها.
  String roomId;
  DateTime enrolledAt;

  /// `active | withdrawn | completed | paused`
  String status;
  double? customPrice;

  /// السعر المطبَّق فعلياً لحظة التسجيل — يُثبَّت حتى لا يتغيّر عكس القيد المالي
  /// إذا عُدّل سعر المجموعة لاحقاً.
  double? appliedPrice;
  String discountReason;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  bool get isActive => status == 'active';

  Map<String, dynamic> toCloud() => {
    'id': id,
    'student_id': studentId,
    'group_id': groupId,
    'room_id': roomId.isEmpty ? null : roomId,
    'enrolled_at': enrolledAt.toUtc().toIso8601String(),
    'status': status,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory StudentEnrollment.fromCloud(Map<String, dynamic> m) =>
      StudentEnrollment(
        id: '${m['id']}',
        studentId: '${m['student_id'] ?? ''}',
        groupId: '${m['group_id'] ?? ''}',
        roomId: '${m['room_id'] ?? ''}',
        enrolledAt:
            parseIsoDate('${m['enrolled_at'] ?? m['enrollment_date'] ?? ''}') ??
            DateTime.now(),
        status: '${m['status'] ?? 'active'}',
        customPrice: (m['custom_price'] as num?)?.toDouble(),
        appliedPrice: (m['applied_price'] as num?)?.toDouble(),
        discountReason: '${m['discount_reason'] ?? ''}',
        syncStatus: '${m['sync_status'] ?? 'synced'}',
        createdAt: m['created_at']?.toString(),
        updatedAt: m['updated_at']?.toString(),
      );
}

/// جلسة دراسية — مطابق لـ `ClassSession` في types/attendance.ts.
class ClassSession {
  ClassSession({
    required this.id,
    required this.groupId,
    required this.sessionDate,
    this.startTime = '08:00',
    this.endTime = '10:00',
    this.teacherId = '',
    this.roomId = '',
    this.status = 'scheduled',
    this.substituteTeacherId = '',
    this.notes = '',
    this.syncStatus = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  String groupId;

  /// `YYYY-MM-DD`
  String sessionDate;
  String startTime;
  String endTime;
  String teacherId;
  String roomId;

  /// `completed | scheduled | cancelled | substituted`
  String status;
  String substituteTeacherId;
  String notes;
  String syncStatus;
  String? createdAt;
  String? updatedAt;

  Map<String, dynamic> toCloud() => {
    'id': id,
    'group_id': groupId.isEmpty ? null : groupId,
    'session_date': sessionDate,
    'start_time': startTime,
    'end_time': endTime,
    'teacher_id': teacherId.isEmpty ? null : teacherId,
    'substitute_teacher_id': substituteTeacherId.isEmpty
        ? null
        : substituteTeacherId,
    'room_id': roomId.isEmpty ? null : roomId,
    'status': status,
    'notes': notes,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory ClassSession.fromCloud(Map<String, dynamic> m) => ClassSession(
    id: '${m['id']}',
    groupId: '${m['group_id'] ?? ''}',
    sessionDate: '${m['session_date'] ?? ''}'.split('T').first,
    startTime: '${m['start_time'] ?? '08:00'}',
    endTime: '${m['end_time'] ?? '10:00'}',
    teacherId: '${m['teacher_id'] ?? ''}',
    roomId: '${m['room_id'] ?? ''}',
    status: '${m['status'] ?? 'scheduled'}',
    substituteTeacherId: '${m['substitute_teacher_id'] ?? ''}',
    notes: '${m['notes'] ?? ''}',
    syncStatus: '${m['sync_status'] ?? 'synced'}',
    createdAt: m['created_at']?.toString(),
    updatedAt: m['updated_at']?.toString(),
  );
}

class DueItem {
  DueItem({
    required this.id,
    required this.student,
    required this.title,
    required this.amount,
    required this.dueDate,
    required this.late,
    this.scheduled = false,
    this.installmentId,
  });

  final String id;
  final Student student;
  final String title;
  final double amount;
  final DateTime dueDate;
  final bool late;

  /// قسط لم يحن موعده بعد: مسجَّل ومعروف، لكنه ليس مطلوباً اليوم.
  final bool scheduled;
  final String? installmentId;

  String get stageLabel {
    if (late) return 'متأخر عن السداد';
    // «قادم» لا «مجدول»: الكلمة المحاسبية لا يفهمها الأهل
    if (scheduled) return 'قادم';
    return 'مستحق';
  }
}

class SyncRow {
  SyncRow(this.table, this.count, [this.action = '']);
  final String table;
  final int count;
  final String action;
}

class PendingSync {
  PendingSync({
    required this.id,
    required this.tableName,
    required this.recordId,
    required this.action,
    this.payload,
    required this.createdAt,
    this.tenantId = '',
    this.retryCount = 0,
    this.lastError,
    this.lastAttemptAt,
  });

  int id;
  String tableName;
  String recordId;
  String action;
  Map<String, dynamic>? payload;
  String createdAt;

  /// المنشأة التي نشأت العملية تحتها. جهاز انتقل إلى منشأة أخرى قبل أن يرفع
  /// طابوره كان يرفع عمليات الأولى إلى سحابة الثانية.
  String tenantId;
  int retryCount;
  String? lastError;
  String? lastAttemptAt;

  Map<String, dynamic> toJson() => {
    'table_name': tableName,
    'record_id': recordId,
    'action': action,
    'payload': payload,
    'created_at': createdAt,
    'tenant_id': tenantId,
    'retry_count': retryCount,
    'last_error': lastError,
    'last_attempt_at': lastAttemptAt,
  };

  factory PendingSync.fromJson(Map<String, dynamic> m) => PendingSync(
    id: int.tryParse('${m['id'] ?? 0}') ?? 0,
    tableName: '${m['table_name'] ?? ''}',
    recordId: '${m['record_id'] ?? ''}',
    action: '${m['action'] ?? ''}',
    payload: m['payload'] == null
        ? null
        : Map<String, dynamic>.from(m['payload'] as Map),
    createdAt: '${m['created_at'] ?? ''}',
    tenantId: '${m['tenant_id'] ?? ''}',
    retryCount: int.tryParse('${m['retry_count'] ?? 0}') ?? 0,
    lastError: m['last_error']?.toString(),
    lastAttemptAt: m['last_attempt_at']?.toString(),
  );
}

class PendingSummary {
  PendingSummary({
    required this.total,
    required this.rows,
    required this.items,
  });
  final int total;
  final List<SyncRow> rows;
  final List<PendingSummaryItem> items;
}

class PendingSummaryItem {
  PendingSummaryItem({
    required this.table,
    required this.action,
    required this.label,
    required this.at,
  });
  final String table;
  final String action;
  final String label;
  final String at;
}

class RemoteChangeSummary {
  RemoteChangeSummary({
    required this.total,
    required this.rows,
    required this.items,
    this.since,
  });
  final int total;
  final List<SyncRow> rows;
  final List<PendingSummaryItem> items;
  final String? since;
}

/// حصيلة السحب من السحابة، مع الجداول التي تعذّر جلبها ولماذا.
class PullOutcome {
  const PullOutcome({
    required this.pulled,
    required this.removed,
    this.failedTables = const {},
  });

  final int pulled;
  final int removed;

  /// اسم الجدول السحابي ← سبب الفشل.
  final Map<String, String> failedTables;

  bool get isComplete => failedTables.isEmpty;
}

class SyncResult {
  SyncResult({
    required this.success,
    required this.message,
    this.pushed = 0,
    this.pulled = 0,
    this.failed = 0,
    this.removed = 0,
  });
  final bool success;
  final String message;
  final int pushed;
  final int pulled;
  final int failed;
  final int removed;
}
