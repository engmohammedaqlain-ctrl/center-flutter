import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'supabase.dart';
import 'error_report.dart';
import 'user_message.dart';

import 'off_thread.dart';
import 'sliced_work.dart';

/// مطابق لـ TABLE_ALLOWED_COLUMNS في sync.ts
const tableAllowedColumns = <String, List<String>>{
  'tenants': [
    'id',
    'code',
    'name',
    'plan_type',
    'status',
    'expires_at',
    'owner_name',
    'owner_phone',
    'app_username',
    'app_password',
    'notes',
    'created_at',
    'updated_at',
  ],
  'users': [
    'id',
    'name',
    'email',
    'role',
    'is_active',
    'capabilities',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'subjects': [
    'id',
    'name',
    'code',
    'grade_level',
    'grade_levels',
    'description',
    'exclude_from_average',
    'order_index',
    'academic_year_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'rooms': [
    'id',
    'name',
    'capacity',
    'grade_level',
    'stage_tier',
    'homeroom_teacher_id',
    'notes',
    'division_id',
    'academic_year_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'teachers': [
    'id',
    'name',
    'phone',
    'email',
    'subject_ids',
    'payment_rate',
    'national_id',
    'portal_code',
    'notes',
    'job_title',
    'specialization',
    'graduation_year',
    'grade_levels',
    'contract_type',
    'contract_start',
    'birth_date',
    'weekly_periods',
    'pay_profile',
    'salary_history',
    'user_id',
    'academic_year_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'groups': [
    'id',
    'name',
    'subject_id',
    'teacher_id',
    'room_id',
    'room_ids',
    'weekly_periods',
    'grade_level',
    'status',
    'academic_year_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'grade_fees': [
    'id',
    'grade_name',
    'monthly_fee',
    'order_index',
    'is_custom',
    'stage_tier',
    'term_1_start',
    'term_1_end',
    'term_2_start',
    'term_2_end',
    'plan_items',
    'fee_mode',
    'academic_year_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'students': [
    'id',
    'first_name',
    'last_name',
    'full_name',
    'phone',
    'phone_prefix',
    'parent_name',
    'guardian_relationship',
    'parent_phone',
    'parent_phone_prefix',
    'national_id',
    'grade_level',
    'gender',
    'status',
    'balance',
    'neighborhood',
    'detailed_address',
    'referral_source',
    'section',
    'school_name',
    'enrollment_date',
    'birth_date',
    'birth_place',
    'nationality',
    'previous_school',
    'gpa',
    'housing_status',
    'original_area',
    'health_status',
    'orphan_status',
    'unpaid_hold_exempt',
    'medical_condition',
    'parent_job',
    'parent_secondary_phone',
    'email',
    'guardian_declaration',
    'initial_rating',
    'seat_reservation_paid',
    'seat_reservation_discounted',
    'payment_plan',
    'payment_status',
    'academic_discount_applied',
    'academic_discount_rate',
    'exception_reason',
    'custom_monthly_fee',
    'uses_custom_plan',
    'plan_discount_type',
    'plan_discount_value',
    'plan_discount_reason',
    'plan_discount_from',
    'portal_code',
    'parent_portal_code',
    'parent_national_id',
    'notes',
    'academic_year_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'academic_years': [
    'id',
    'label',
    'starts_on',
    'ends_on',
    'term_1_start',
    'term_1_end',
    'term_2_start',
    'term_2_end',
    'status',
    'is_current',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'student_years': [
    'id',
    'student_id',
    'academic_year_id',
    'grade_level',
    'section',
    'status',
    'plan_discount_type',
    'plan_discount_value',
    'plan_discount_reason',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'finance_requests': [
    'id',
    'kind',
    'status',
    'summary',
    'student_id',
    'student_name',
    'target_id',
    'payload',
    'amount',
    'reason',
    'requested_by_id',
    'requested_by_name',
    'decided_by_id',
    'decided_by_name',
    'decided_at',
    'decision_note',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'payment_methods': [
    'id',
    'name',
    'owner',
    'type',
    'account_number',
    'show_in_portal',
    'is_default',
    'enabled',
    'order_index',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'payment_requests': [
    'id',
    'student_id',
    'student_name',
    'amount',
    'sender_name',
    'payment_method',
    'transfer_channel',
    'transfer_date',
    'reference_number',
    'notes',
    'image_paths',
    'allocations',
    'payment_ids',
    'status',
    'rejection_reason',
    'decided_by_id',
    'decided_by_name',
    'decided_at',
    'payment_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'audit_log': [
    'id',
    'action',
    'summary',
    'student_id',
    'student_name',
    'entity_id',
    'amount',
    'reason',
    'user_id',
    'user_name',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'student_sections': [
    'id',
    'student_id',
    'academic_year_id',
    'grade_level',
    'section',
    'from_date',
    'to_date',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'student_attachments': [
    'id',
    'student_id_photo_path',
    'birth_certificate_path',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'finance_attachments': [
    'id',
    'record_type',
    'storage_path',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'institution_settings': [
    'id',
    'institution_type',
    'institution_name',
    'logo',
    'colors',
    'settings',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'enrollments': [
    'id',
    'student_id',
    'group_id',
    'room_id',
    'enrollment_date',
    'enrolled_at',
    'status',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'installments': [
    'id',
    'student_id',
    'title',
    'amount',
    'original_amount',
    'due_date',
    'paid_amount',
    'status',
    'is_exempt',
    'exempt_reason',
    'discount_amount',
    'discount_reason',
    'plan_discount_share',
    'seat_deduction',
    'academic_year_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'payments': [
    'id',
    'receipt_number',
    'student_id',
    'enrollment_id',
    'group_id',
    'installment_id',
    'amount',
    'original_amount',
    'discount_amount',
    'discount_reason',
    'payment_method',
    'payment_date',
    'received_by_user_id',
    'payment_purpose',
    'transfer_channel',
    'transfer_date',
    'custom_method_notes',
    'sender_name',
    'reference_number',
    'total_due_at_payment',
    'remaining_balance_after',
    'is_cancelled',
    'cancelled_reason',
    'payer_name',
    'income_category',
    'student_name',
    'received_by_name',
    'reverses_payment_id',
    'reversed_by_payment_id',
    'notes',
    'division_id',
    'academic_year_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'sessions': [
    'id',
    'group_id',
    'teacher_id',
    'substitute_teacher_id',
    'room_id',
    'session_date',
    'start_time',
    'end_time',
    'status',
    'notes',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'attendance': [
    'id',
    'session_id',
    'student_id',
    'status',
    'marked_by_user_id',
    'notes',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'teacher_payouts': [
    'id',
    'teacher_id',
    'teacher_name',
    'group_id',
    'amount',
    'payout_type',
    'period_start',
    'period_end',
    'payment_date',
    'paid_by_user_id',
    'paid_by_name',
    'payment_method',
    'notes',
    'paid_to',
    'is_cancelled',
    'cancelled_reason',
    'division_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'expenses': [
    'id',
    'category',
    'description',
    'amount',
    'expense_date',
    'recorded_by_user_id',
    'recorded_by_name',
    'payment_method',
    'notes',
    'kind',
    'to_payment_method',
    'is_cancelled',
    'cancelled_reason',
    'division_id',
    'tenant_id',
    'created_at',
    'updated_at',
  ],
  'class_announcements': [
    'id',
    'tenant_id',
    'teacher_id',
    'group_id',
    'title',
    'content',
    'image_url',
    'created_at',
  ],
  'student_evaluations': [
    'id',
    'tenant_id',
    'student_id',
    'group_id',
    'teacher_id',
    'subject_id',
    'title',
    'score',
    'max_score',
    'evaluation_date',
    'type',
    'notes',
    'term',
    'component_id',
    'recorded_by',
    'updated_by',
    'score_status',
    'created_at',
    'updated_at',
  ],
};

const nonTextColumns = <String, List<String>>{
  'audit_log': ['amount', 'created_at', 'tenant_id', 'updated_at'],
  'attendance': ['created_at', 'tenant_id', 'updated_at'],
  'enrollments': [
    'created_at',
    'enrolled_at',
    'enrollment_date',
    'tenant_id',
    'updated_at',
  ],
  'expenses': [
    'amount',
    'created_at',
    'division_id',
    'expense_date',
    'is_cancelled',
    'tenant_id',
    'updated_at',
  ],
  'finance_requests': [
    'amount',
    'created_at',
    'decided_at',
    'payload',
    'tenant_id',
    'updated_at',
  ],
  'student_sections': [
    'created_at',
    'from_date',
    'tenant_id',
    'to_date',
    'updated_at',
  ],
  'payment_methods': [
    'created_at',
    'enabled',
    'is_default',
    'order_index',
    'show_in_portal',
    'tenant_id',
    'updated_at',
  ],
  'payment_requests': [
    'amount',
    'created_at',
    'decided_at',
    'image_paths',
    'allocations',
    'payment_ids',
    'tenant_id',
    'transfer_date',
    'updated_at',
  ],
  'grade_fees': [
    'created_at',
    'is_custom',
    'monthly_fee',
    'order_index',
    'plan_items',
    'tenant_id',
    'term_1_end',
    'term_1_start',
    'term_2_end',
    'term_2_start',
    'updated_at',
  ],
  'groups': [
    'created_at',
    'room_ids',
    'tenant_id',
    'updated_at',
    'weekly_periods',
  ],
  'installments': [
    'amount',
    'created_at',
    'discount_amount',
    'due_date',
    'exempt_reason',
    'is_exempt',
    'original_amount',
    'paid_amount',
    'plan_discount_share',
    'seat_deduction',
    'server_updated_at',
    'tenant_id',
    'updated_at',
  ],
  'institution_settings': [
    'colors',
    'created_at',
    'server_updated_at',
    'settings',
    'tenant_id',
    'updated_at',
  ],
  'payments': [
    'amount',
    'created_at',
    'discount_amount',
    'division_id',
    'is_cancelled',
    'original_amount',
    'payment_date',
    'remaining_balance_after',
    'server_updated_at',
    'tenant_id',
    'total_due_at_payment',
    'transfer_date',
    'updated_at',
  ],
  'rooms': ['capacity', 'created_at', 'division_id', 'server_updated_at', 'tenant_id', 'updated_at'],
  'sessions': [
    'created_at',
    'end_time',
    'session_date',
    'server_updated_at',
    'start_time',
    'tenant_id',
    'updated_at',
  ],
  'student_attachments': ['created_at', 'server_updated_at', 'tenant_id', 'updated_at'],
  'finance_attachments': ['created_at', 'server_updated_at', 'tenant_id', 'updated_at'],
  'students': [
    'academic_discount_applied',
    'academic_discount_rate',
    'balance',
    'birth_date',
    'created_at',
    'custom_monthly_fee',
    'enrollment_date',
    'guardian_declaration',
    'initial_rating',
    'seat_reservation_discounted',
    'plan_discount_from',
    'plan_discount_value',
    'seat_reservation_paid',
    'server_updated_at',
    'tenant_id',
    'unpaid_hold_exempt',
    'updated_at',
    'uses_custom_plan',
  ],
  'academic_years': [
    'created_at',
    'ends_on',
    'is_current',
    'starts_on',
    'tenant_id',
    'term_1_end',
    'term_1_start',
    'term_2_end',
    'term_2_start',
    'updated_at',
  ],
  'student_years': [
    'created_at',
    'plan_discount_value',
    'tenant_id',
    'updated_at',
  ],
  'subjects': ['created_at', 'exclude_from_average', 'grade_levels', 'order_index', 'tenant_id', 'updated_at'],
  'teacher_payouts': [
    'amount',
    'created_at',
    'division_id',
    'is_cancelled',
    'payment_date',
    'period_end',
    'period_start',
    'tenant_id',
    'updated_at',
  ],
  'teachers': [
    'birth_date',
    'contract_start',
    'created_at',
    'grade_levels',
    'graduation_year',
    'pay_profile',
    'payment_rate',
    'salary_history',
    'subject_ids',
    'tenant_id',
    'updated_at',
    'weekly_periods',
  ],
  'tenants': ['created_at', 'expires_at', 'id', 'updated_at'],
  'users': [
    'auth_user_id',
    'capabilities',
    'created_at',
    'is_active',
    'tenant_id',
    'updated_at',
  ],
  'class_announcements': ['created_at', 'id', 'tenant_id'],
  'student_evaluations': [
    'created_at',
    'evaluation_date',
    'id',
    'max_score',
    'score',
    'tenant_id',
    'updated_at',
  ],
};

const tableLabelsAr = <String, String>{
  'users': 'المستخدمون',
  'subjects': 'المواد',
  'rooms': 'الصفوف والقاعات',
  'teachers': 'المعلمون',
  'grade_fees': 'رسوم الصفوف',
  'groups': 'المجموعات',
  'students': 'الطلاب',
  'academic_years': 'الأعوام الدراسية',
  'student_years': 'سجل أعوام الطلاب',
  'student_sections': 'سجل شعب الطلاب',
  'student_attachments': 'مرفقات الطلاب',
  'finance_attachments': 'إشعارات التحويل',
  'institution_settings': 'هوية المنشأة',
  'enrollments': 'التسجيلات',
  'installments': 'الأقساط',
  'payments': 'سندات القبض',
  'sessions': 'الحصص',
  'attendance': 'الحضور والغياب',
  'teacher_payouts': 'مستحقات المعلمين',
  'expenses': 'المصروفات',
  'class_announcements': 'إعلانات الصفوف',
  'student_evaluations': 'العلامات',
  'finance_requests': 'طلبات الموافقة',
  'payment_requests': 'طلبات الدفع من أولياء الأمور',
  'payment_methods': 'وسائل الدفع',
  'audit_log': 'سجل الحركات المالية',
};

/// أسماء العمليات كما تُعرض — مطابق لـ `ACTION_LABELS` في SyncDetails.tsx
const actionLabelsAr = <String, String>{
  'INSERT': 'إضافة',
  'UPDATE': 'تعديل',
  'DELETE': 'حذف',
};

const syncedTables = [
  'users',
  'academic_years',
  'subjects',
  'rooms',
  'teachers',
  'grade_fees',
  'groups',
  'students',
  'student_years',
  'student_sections',
  'student_attachments',
  'institution_settings',
  'payment_methods',
  'enrollments',
  'installments',
  'payments',
  'finance_attachments',
  'sessions',
  'attendance',
  'teacher_payouts',
  'expenses',
  'audit_log',
  'finance_requests',
  'payment_requests',
  'student_evaluations',
];

/// عدد الجداول التي تُسأل عنها السحابة معاً.
///
/// الويب يسحب جدولاً بعد جدول (`sync.ts` / `pullFromCloud`). التزامن العالي على
/// الجوال كان يُسقِط صفحاتاً (مهلة/ضغط شبكة) فيصل الجهاز بآلاف السجلات أقل من
/// السحابة، والمؤشّر يتقدّم فيبدو السحب «ناجحاً». واحدٌ كالوطّ يضمن نفس الاكتمال.
const pullConcurrency = 1;

/// محاولات إعادة جلب الصفحة عند خطأ شبكة عابر قبل اعتبار الجدول فاشلاً.
const pullPageRetries = 3;

/// تشغيل [task] على [items] بحدٍّ أقصى [limit] معاً، والنتائج بترتيب العناصر.
Future<List<R>> mapPooled<T, R>(
  List<T> items,
  int limit,
  Future<R> Function(T item) task,
) async {
  final results = List<R?>.filled(items.length, null);
  var next = 0;
  Future<void> worker() async {
    while (next < items.length) {
      final i = next++;
      results[i] = await task(items[i]);
    }
  }

  final workers = items.isEmpty ? 0 : limit.clamp(1, items.length);
  await Future.wait([for (var w = 0; w < workers; w++) worker()]);
  return [for (final r in results) r as R];
}

/// هل ردّ الخادم أن الجدول غير موجود في القاعدة؟ (PostgREST: `PGRST205`)
///
/// يحدث حين تُضاف ميزة في الكود ولم تُطبَّق هجرتها على قاعدة المنشأة بعد —
/// كجدول `class_announcements`. يُميَّز عن بقية الأعطال لأنه لا يُصلَح بإعادة المحاولة.
bool isMissingTableError(int status, String body) =>
    status == 404 && body.contains('PGRST205');

/// بصمة أعمدة المزامنة — تتغير متى أُضيف جدول أو عمود إلى [tableAllowedColumns].
///
/// السحب التزايدي لا يعيد إلا ما تغيّر بعد الختم، فالعمود المضاف حديثاً لا يصل في
/// السجلات القديمة أبداً: جهاز سحب الطلاب قبل `parent_portal_code` يبقى بلا كلمة
/// مرور ولي الأمر وهي في السحابة — ثم يعرض «توليد»، وأي تعديل على الطالب يرفع
/// الحقل فارغاً فيمحوها. البصمة تُحفظ مع الختم، فيعود أول سحب بعد التحديث كاملاً.
final String pullColumnsSignature = columnsSignature(tableAllowedColumns);

/// بصمة أعمدة مجموعة جداول.
String columnsSignature(Map<String, List<String>> columns) {
  // FNV-1a بـ 32 بت: ثابتة بين التشغيلات والإصدارات، بخلاف `hashCode`
  var hash = 0x811c9dc5;
  for (final entry in columns.entries) {
    for (final unit in '${entry.key}:${entry.value.join(',')};'.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
  }
  return hash.toRadixString(16);
}

/// بصمة كل جدول وحده: عمودٌ جديد في جدول يعيد جلبه هو، لا جداول المدرسة كلها.
final Map<String, String> tableColumnSignatures = {
  for (final e in tableAllowedColumns.entries) e.key: columnsSignature({e.key: e.value}),
};

/// أعمدة أُضيفت بعد آخر إصدار حفظ بصمة واحدة للجداول كلها (2.12): بها تُعرف جداول
/// التحديث الأول وحدها، ولا يُضاف إليها شيء بعده.
const _columnsSinceSingleSignature = <String, List<String>>{
  'subjects': ['exclude_from_average'],
  'rooms': ['division_id'],
  'payments': ['division_id'],
  'teacher_payouts': ['division_id'],
  'expenses': ['division_id'],
};

/// البصمة الواحدة كما حفظها إصدار 2.12.
final String singleSignatureBefore = columnsSignature({
  for (final e in tableAllowedColumns.entries)
    e.key: [
      for (final c in e.value)
        if (!(_columnsSinceSingleSignature[e.key]?.contains(c) ?? false)) c,
    ],
});

/// الجداول التي تغيّرت أعمدتها منذ آخر سحب: [stored] بصمات الجداول المحفوظة، و[single]
/// البصمة الواحدة من إصدار أقدم. `null` = غير معروف، فتُعاد كلها.
Set<String>? tablesWithNewColumns(Map<String, String>? stored, String? single) {
  if (stored != null) {
    return {
      for (final e in tableColumnSignatures.entries)
        if (stored[e.key] != e.value) e.key,
    };
  }
  if (single == pullColumnsSignature) return {};
  if (single == singleSignatureBefore) return _columnsSinceSingleSignature.keys.toSet();
  return null;
}

/// هل يحمل الجدول عمود `updated_at`؟
///
/// السحب التزايدي يرشّح بـ `updated_at=gt.<الختم>`، وسؤال جدول لا يملك العمود
/// يردّه PostgREST بخطأ 400 فيسقط الجدول كله من السحب. `class_announcements`
/// مثلاً لا يحمل إلا `created_at`، فيُسحب كاملاً في كل مرة.
bool tableHasUpdatedAt(String table) =>
    tableAllowedColumns[table]?.contains('updated_at') ?? true;

/// عمود التصالح عند الرفع لكل جدول يختلف مفتاحه الطبيعي عن `id`.
///
/// بعد المعرّفات الحتمية للحضور (`att_<session>_<student>`) يُتصالح على `id`
/// كبقية الجداول — التصالح على المفتاح الطبيعي كان يكتب فوق `id` القائم.
const tableConflictTarget = <String, String>{
  'attendance': 'tenant_id,session_id,student_id',
  // معرّفها فريد داخل المنشأة لا على مستوى المنصة: «cash» لكل مدرسة
  'payment_methods': 'tenant_id,id',
};

const maxSyncRetries = 5;
const pushChunk = 50;
/// حجم صفحة السحب من السحابة. تصغيره إلى 10 مع عشرات الآلاف من السجلات
/// كان يضاعف الرحلات مئات المرات فيبدو التنزيل الأول نصف ساعة.
///
/// 1000 هو سقف Supabase الافتراضي للصفوف في الطلب (`max_rows`): لا يُتجاوز،
/// فصفحةٌ يقصّها السيرفر تبدو أخيرةً (أقصر من الحجم) فيتوقف الجلب ناقصاً.
const pullPageSize = 1000;
const stampToleranceMs = 1000;

/// تقدّم سحب حقيقي — نسبة من جداول اكتملت، لا مؤشرٌ عامّ بلا قيمة.
class PullProgress {
  const PullProgress({
    required this.percent,
    required this.tableLabel,
    required this.tablesDone,
    required this.tablesTotal,
    this.recordsPulled = 0,
    this.phase = PullProgressPhase.fetching,
  });

  /// 0–100
  final int percent;
  final String tableLabel;
  final int tablesDone;
  final int tablesTotal;
  final int recordsPulled;
  final PullProgressPhase phase;
}

enum PullProgressPhase { fetching, applying, finishing }

// ── JSON خارج خيط الواجهة ──────────────────────────────────────────────────
//
// صفحة سحب من ألف صف نصٌّ بمئات الكيلوبايتات، وفكّه على خيط الرسم يوقف الإطار
// أثناء المزامنة ولو كان المستخدم يمرّر شاشته. النص يُنسخ إلى الخيط المنفصل
// نسخاً سريعاً، والنتيجة تعود بلا نسخ.

/// ما دون هذا الحجم يُفكّ هنا: إنشاء خيطٍ أغلى من فكّ ردٍّ صغير.
const _offThreadBytes = 16 * 1024;

List<Map<String, dynamic>> _decodeRows(String body) {
  final data = jsonDecode(body);
  if (data is! List) return const [];
  return [for (final e in data) if (e is Map) Map<String, dynamic>.from(e)];
}

/// صفوف ردٍّ من السحابة، مفكوكةً خارج خيط الواجهة إن كان الردّ كبيراً.
Future<List<Map<String, dynamic>>> decodeRowsOffThread(String body) {
  if (body.length < _offThreadBytes) return Future.value(_decodeRows(body));
  return offThread(() => _decodeRows(body));
}

/// ترميز جسم الرفع خارج خيط الواجهة إن كان كبيراً.
Future<String> encodeRowsOffThread(List<Map<String, dynamic>> rows) {
  if (rows.length < 100) return Future.value(jsonEncode(rows));
  return offThread(() => jsonEncode(rows));
}

typedef PullProgressCallback = void Function(PullProgress progress);

String get supabaseUrl => SupabaseConfig.url;
String get supabaseKey => SupabaseConfig.key;

String localDateStr([DateTime? d]) {
  final x = d ?? DateTime.now();
  return isoDate(x);
}

int toTimestamp(dynamic value) {
  if (value == null) return 0;
  final s = value.toString().trim();
  if (s.isEmpty) return 0;
  final parsed = DateTime.tryParse(s);
  if (parsed == null) return 0;
  return parsed.millisecondsSinceEpoch;
}

/// عدّل جهاز آخر السجل في السحابة بعد آخر نسخة وصلتنا منه — `editedElsewhere`.
bool editedElsewhere(String? cloudStamp, String? localStamp) =>
    (cloudStamp ?? '').isNotEmpty && (localStamp ?? '').isNotEmpty && toTimestamp(cloudStamp) > toTimestamp(localStamp);

/// حمولة رفع جزئية لسجل هوية المنشأة — `identityPatch`: ما غيّره هذا الجهاز من أجزائه وحده
/// مع المعرّف والختم.
Map<String, dynamic> institutionPatch(Map<String, dynamic> row, Set<String> changed) => {
      'id': row['id'],
      for (final key in changed)
        if (row.containsKey(key)) key: row[key],
      'updated_at': row['updated_at'],
    };

/// الحقول التي عدّلناها وحدها، جاهزة للرفع: بلا مفاتيح ولا قيم افتراضية أضافها
/// التنظيف — `changedFieldsPatch`.
Map<String, dynamic> changedFieldsPatch(String tableName, Map<String, dynamic>? payload, String tenantId) {
  final source = {...?payload};
  final clean = sanitizePayload(tableName, source, tenantId);
  clean.removeWhere((key, _) {
    final mapped = tableName == 'enrollments' && key == 'enrollment_date' && source.containsKey('enrolled_at');
    return !source.containsKey(key) && !mapped;
  });
  for (final key in const ['id', 'tenant_id', 'created_at', 'server_updated_at']) {
    clean.remove(key);
  }
  return clean;
}

Map<String, dynamic> sanitizePayload(
  String tableName,
  Map<String, dynamic>? payload,
  String tenantId,
) {
  if (payload == null) return {'tenant_id': tenantId};
  final allowed = tableAllowedColumns[tableName];
  final clean = <String, dynamic>{};

  if (allowed != null) {
    for (final key in allowed) {
      if (payload.containsKey(key)) {
        clean[key] = payload[key];
      }
    }
  } else {
    for (final e in payload.entries) {
      if (e.key == 'sync_status' || e.key == 'synced_at') continue;
      clean[e.key] = e.value;
    }
  }

  if (tableName == 'enrollments') {
    if (clean['enrollment_date'] == null ||
        '${clean['enrollment_date']}'.isEmpty) {
      if (payload['enrolled_at'] != null) {
        clean['enrollment_date'] = payload['enrolled_at']
            .toString()
            .split('T')
            .first;
      } else {
        clean['enrollment_date'] = localDateStr();
      }
    }
  }

  final nonText = nonTextColumns[tableName];
  if (nonText != null) {
    for (final key in nonText) {
      // عمود غائب عن الحمولة يُترك لقيمته الافتراضية — تصفيره يفشل NOT NULL
      if (!clean.containsKey(key)) continue;
      final v = clean[key];
      if (v == '' || v == null) {
        if (key == 'created_at' || key == 'updated_at' || key == 'server_updated_at') {
          clean.remove(key);
        } else {
          clean[key] = null;
        }
      }
    }
  }

  // كشف الشعبة اليومي بلا أوقات: العمودان إلزاميان في قواعد قديمة
  if (tableName == 'sessions') {
    if ('${clean['start_time'] ?? ''}'.isEmpty) clean['start_time'] = '00:00';
    if ('${clean['end_time'] ?? ''}'.isEmpty) clean['end_time'] = '23:59';
  }

  clean['tenant_id'] = tenantId;
  return clean;
}

int _pendingSeq = 1;

/// مطابق لـ queuePendingSync في sync.ts
void queuePendingSync(
  List<PendingSync> queue, {
  required String tableName,
  required String recordId,
  required String action,
  Map<String, dynamic>? payload,
  String tenantId = '',
}) {
  final now = DateTime.now().toUtc().toIso8601String();
  // الدمج لا يتخطى حدود المنشأة: عملية منشأة أخرى على المعرّف نفسه تبقى لها
  final existingIdx = queue.indexWhere(
    (e) =>
        e.tableName == tableName &&
        e.recordId == recordId &&
        (tenantId.isEmpty || e.tenantId.isEmpty || e.tenantId == tenantId),
  );

  if (existingIdx >= 0) {
    final existing = queue[existingIdx];
    if (action == 'DELETE') {
      if (existing.action == 'INSERT') {
        queue.removeAt(existingIdx);
        return;
      }
      existing.action = 'DELETE';
      existing.payload = null;
      existing.createdAt = now;
      existing.retryCount = 0;
      existing.lastError = null;
      return;
    }

    existing.payload = {...?existing.payload, ...?payload, 'id': recordId};
    // حذف معلّق ثم إعادة إنشاء بنفس المعرّف (أقساط/حصص حتمية): الكتابة تحلّ محل الحذف
    if (existing.action == 'DELETE') {
      existing.action = 'INSERT';
    }
    existing.createdAt = now;
    existing.retryCount = 0;
    existing.lastError = null;
    return;
  }

  queue.add(
    PendingSync(
      id: _pendingSeq++,
      tenantId: tenantId,
      tableName: tableName,
      recordId: recordId,
      action: action,
      payload: payload,
      createdAt: now,
    ),
  );
}

void cleanupBogusDemoUserSyncs(List<PendingSync> queue) {
  queue.removeWhere(
    (a) =>
        a.tableName == 'users' &&
        a.action == 'DELETE' &&
        (a.payload == null || a.payload!['name'] == null),
  );
}

String describeRecord(
  String table,
  Map<String, dynamic>? payload,
  Map<String, dynamic>? fallback,
) {
  final r = payload ?? fallback ?? const <String, dynamic>{};
  switch (table) {
    case 'students':
      final full = '${r['full_name'] ?? ''}'.trim();
      if (full.isNotEmpty) return full;
      final name = '${r['first_name'] ?? ''} ${r['last_name'] ?? ''}'.trim();
      return name.isEmpty ? 'طالب' : name;
    case 'payments':
      return r['receipt_number'] != null
          ? 'سند ${r['receipt_number']}'
          : 'سند قبض';
    case 'teachers':
    case 'users':
    case 'subjects':
    case 'rooms':
    case 'groups':
      return '${r['name'] ?? '—'}';
    case 'installments':
      return '${r['title'] ?? 'قسط'}';
    case 'expenses':
      return '${r['description'] ?? r['category'] ?? 'مصروف'}';
    case 'finance_requests':
    case 'audit_log':
      return '${r['summary'] ?? '—'}';
    case 'payment_requests':
      return '${r['student_name'] ?? ''}'.trim().isEmpty ? 'طلب دفع' : 'طلب دفع — ${r['student_name']}';
    case 'grade_fees':
      return '${r['grade_name'] ?? 'رسوم صف'}';
    case 'sessions':
      return r['session_date'] != null ? 'حصة ${r['session_date']}' : 'حصة';
    case 'attendance':
      return 'سجل حضور';
    case 'enrollments':
      return 'تسجيل في مجموعة';
    case 'teacher_payouts':
      return 'مستحق معلم';
    case 'student_attachments':
      return 'مرفقات طالب';
    case 'student_evaluations':
      return '${r['title'] ?? ''}'.trim().isEmpty
          ? 'اختبار طالب'
          : 'اختبار ${r['title']}';
    case 'class_announcements':
      return '${r['title'] ?? 'إعلان صفّي'}';
    case 'institution_settings':
      return 'الشعار والألوان';
    default:
      return '—';
  }
}

/// أخطاء النقل: انقطاع شبكة أو تعذّر وصول، لا عيب في البيانات.
final _transientError = RegExp(
  r'Failed to fetch|NetworkError|fetch failed|SocketException|ClientException|'
  r'Connection (closed|refused|reset|timed out)|HandshakeException|TimeoutException|'
  r'HTTP 5\d\d|HTTP 429|Broken pipe|Software caused connection abort',
  caseSensitive: false,
);

/// هل هذا الخطأ عابر (شبكة/خادم) بحيث لا يُحتسب على رصيد المحاولات؟
///
/// احتسابه كان يحرق المحاولات الخمس على جهاز بشبكة ضعيفة، فتُركن سجلات
/// سليمة تماماً في «المتعثرة» ولا يُعاد رفعها تلقائياً أبداً.
bool isTransientSyncError(Object error) =>
    _transientError.hasMatch(error.toString());

/// تعارض رقم سند صدر مرتين من جهازين كانا يعملان بلا اتصال —
/// قيد `uq_payments_tenant_receipt` في السحابة.
bool isDuplicateReceiptError(Object error) {
  final raw = error.toString().toLowerCase();
  final duplicate = raw.contains('duplicate key') || raw.contains('23505');
  return duplicate && raw.contains('receipt');
}

String describeSupabaseError(Object error, String tableName) {
  final table = tableLabelsAr[tableName] ?? tableName;
  return syncTableMessage(table, error);
}

/// تراجعٌ عن المؤشر قبل الجلب: ساعة السيرفر قد تسبق كتابة صفٍّ بلحظة، فسجل
/// كُتب أثناء السحب السابق كان يُفوَّت إلى الأبد.
const cursorOverlapMs = 60 * 1000;

/// بعد هذه المدة من رؤية المؤشر أول مرة لا كتابة معلّقة بختم أقدم منه: سحبٌ ناجح
/// بعدها يثبّته، فلا يُتراجع عنه ثانيةً ([SyncService._setCursor]).
const cursorSettleMs = 2 * cursorOverlapMs;

/// معرّفات الطلب الواحد عند الجلب بالمعرّفات، وما زاد عن الحد يُجلب صفحاتٍ.
const idFetchChunk = 100;
const maxIdFetch = 1000;

/// مؤشر سجل المحذوفات — يُحفظ كما تُحفظ مؤشرات الجداول.
const deletesCursor = '__deleted_records';

/// ما يستحق الجلب: السجل الذي يختلف ختم السيرفر عليه عمّا عندنا.
///
/// يُقارن ختم السيرفر لا `updated_at`: الأخير يكتبه الجهاز بساعته لحظة التعديل،
/// فتعديلٌ رُفع متأخراً يحمل وقتاً أقدم من آخر سحب للأجهزة الأخرى فلا تراه أبداً.
List<String> pickChangedIds(
  List<Map<String, dynamic>> remote,
  Map<String, String> localStamps,
) => [
  for (final r in remote)
    if (toTimestamp(localStamps['${r['id']}']) !=
        toTimestamp(r['server_updated_at']))
      '${r['id']}',
];

/// فحص النقص — `healMissing` في الويب: كل كم يُنظر فيه، وكل كم تُقارَن معرّفات الجداول كلها
/// وأختامها بالسحابة ولو تساوى العدد. العدّ نفسه يجري بعد كل سحب (`_flagShortTables`).
const healCheckMs = 6 * 60 * 60 * 1000;
const healFullMs = 7 * 24 * 60 * 60 * 1000;

/// مقارنة لم تكتمل (انقطاع أو مهلة): تُعاد بعد نصف ساعة بما بقي منها، لا بعد ست ساعات.
const healRetryMs = 30 * 60 * 1000;

/// ما زاد عن هذا من الناقص يُجلب الجدول كله صفحاتٍ بدل طلبات المعرّفات.
const healFetchAll = 5000;

/// فحص النقص المستحق الآن — `healMode`: لا شيء، أو عدّ (`count`)، أو مقارنة المعرّفات كلها
/// (`full`). أول فحص على الجهاز كامل، ثم أسبوعياً: سجل زائد محلياً قد يغطي في العدد سجلاً
/// ناقصاً، ونسخة أقدم من السحابة لا يكشفها العدد. [force] (سحب يدوي) لا ينتظر موعده.
String healMode(int now, int? nextCheckAt, int? lastFullAt, {bool force = false}) {
  if (!force && nextCheckAt != null && now < nextCheckAt) return 'none';
  return lastFullAt == null || now - lastFullAt >= healFullMs ? 'full' : 'count';
}

/// ما يجلبه فحص النقص — `pickHealIds`: ما في السحابة وغاب عن الجهاز أو اختلف ختمه عنده، عدا
/// ما في طابور الرفع (تعديله المحلي لم يصل السحابة بعد، فنسخة السحابة أقدم منه).
List<String> pickHealIds(
  List<Map<String, dynamic>> remote,
  Map<String, String> localStamps,
  Set<String> pendingIds,
) => [
  for (final id in pickChangedIds(remote, localStamps))
    if (!pendingIds.contains(id)) id,
];

/// حذف قادم من السحابة يُطبَّق ما لم يكن للسجل تعديل معلّق، أو نسخة أُنشئت بعده.
bool shouldApplyRemoteDelete({
  required bool existsLocally,
  required String? localStamp,
  required String deletedAt,
  required bool isPending,
}) {
  if (!existsLocally || isPending) return false;
  return toTimestamp(localStamp) <= toTimestamp(deletedAt);
}

/// الأحدث بين ختمين.
String? laterStamp(String? current, String? candidate) {
  if (candidate == null || candidate.isEmpty) return current;
  if (current == null || current.isEmpty) return candidate;
  return toTimestamp(candidate) > toTimestamp(current) ? candidate : current;
}

/// السجلات التي حُذفت من السحابة فيجب أن تُحذف من الجهاز.
///
/// القاعدة — مطابقة لتوفيق الحذف في `pullFromCloud` بالنسخة المكتبية:
///  - `synced` وحدها تُحذف: ما لم يُرفع بعد شغلٌ للمستخدم لا نسخةٌ من السحابة.
///  - ما له عملية في الطابور يُترك لها.
///  - وبعد أول سحب: ما عُدّل بعد آخر ختم يُترك لجولة قادمة، فقد يكون سبق الحذف.
List<String> rowsDeletedInCloud({
  required Iterable<Map<String, dynamic>> local,
  required Set<String> cloudIds,
  required Set<String> pendingIds,
  required String? lastPullAt,
}) {
  return [
    for (final r in local)
      if (r['sync_status'] == 'synced' &&
          !cloudIds.contains('${r['id']}') &&
          !pendingIds.contains('${r['id']}') &&
          (lastPullAt == null ||
              r['updated_at'] == null ||
              toTimestamp(r['updated_at']) < toTimestamp(lastPullAt)))
        '${r['id']}',
  ];
}

/// مخزن محلي يوفّر لخدمة المزامنة ما يوفّره Dexie في التطبيق المكتبي.
abstract class SyncLocalStore {
  String? get tenantId;

  /// المنشأة التي تخصّها البيانات المحفوظة على هذا الجهاز، أو `null` لجهاز جديد.
  String? get dbTenantId;
  bool get isMaster;
  List<PendingSync> get pendingSyncs;
  Map<String, dynamic>? recordOf(String table, String id);
  List<Map<String, dynamic>> allOf(String table);
  void putRows(String table, List<Map<String, dynamic>> rows);

  /// إن false يُكتب السحب للقرص فقط بلا حشو الذاكرة (جداول مؤجّلة غير مفتوحة).
  bool hydrateOnPull(String table) => true;

  /// حفظ صفوف سحب لجدول غير محمّل في الذاكرة.
  Future<void> persistPullOnly(String table, List<Map<String, dynamic>> rows) async {}

  /// عدد صفوف الجدول محلياً (القرص إن وُجد، وإلا الذاكرة) — لمطابقة عدّ السحابة.
  Future<int> countOf(String table) async => allOf(table).length;

  /// ختم السيرفر المحفوظ لسجل، أو `null` إن لم يصل من السحابة بعد.
  String? serverStamp(String table, String id);

  /// أختام جدول كامل — لمقارنة ما تغيّر في السحابة بما عندنا.
  Map<String, String> serverStampsOf(String table);

  /// الأختام تُحمَّل من القرص عند أول حاجة لا مع الإقلاع: السحب والرفع ينتظرانها.
  Future<void> ensureStampsLoaded() async {}

  void rememberServerStamps(String table, Map<String, String> stamps);

  void forgetServerStamps(String table, Iterable<String> ids);
  void removeIds(String table, List<String> ids);
  void markSynced(String table, String id);
  void notifySync();

  /// تهيئة تطبيق جدولٍ قبل دفعاته: بناء ما يلزم على شرائح تُفسح للإطار.
  /// بلا ذلك تتحمّل أول دفعة كلفة البناء كلها في إطار واحد.
  Future<void> prepareApply(String table) async {}

  /// بداية تطبيق دفعات السحب: إيقاف تفريغ القرص وإشعارات الواجهة لكل صف.
  void beginPullApply() {}

  /// نهاية التطبيق: تفريغ واحد للقرص وإشعار واحد للواجهة.
  Future<void> endPullApply() async {}

  /// ما يجري بعد اكتمال سحب: قراءة الإعدادات التي وصلت مع الصفوف.
  Future<void> onPulled();

  /// إعادة حساب أرصدة الطلاب من سجلاتهم بعد السحب. تعيد عدد ما صُحِّح.
  int recalculateAllBalances();

  /// كالسابق مع إفساح أطر الواجهة — للسحب الثقيل.
  Future<int> recalculateAllBalancesYielding() async => recalculateAllBalances();

  /// منح سند رقماً جديداً متاحاً بعد تعارض رقمه مع سند آخر. يعيد الرقم الجديد،
  /// أو `null` إن لم يعد السند موجوداً.
  String? reissueReceiptNumber(String paymentId);
}

class SyncService {
  SyncService(this.local);

  final SyncLocalStore local;
  bool _syncing = false;
  final remotePendingIds = <String>{};

  /// جداول غير منشورة في قاعدة هذه المنشأة — هجرتها لم تُطبَّق بعد. تُتخطّى في
  /// السحب والفحص بدل أن تُعدّ عطلاً: وإلا بقي كل سحب «ناقصاً» فلا يتقدّم ختمه،
  /// ويُعاد جلب التعديلات نفسها في كل مرة، ولا يُعلَن «متزامن» أبداً.
  final missingTables = <String>{};

  int get remotePendingCount => remotePendingIds.length;
  bool get isSyncing => _syncing;

  /// آخر مرة سُئلت فيها السحابة عن تغييرات.
  DateTime? lastRemoteCheck;

  /// هل نعرف حالة السحابة الآن؟ يقادم العهد يجعل «متزامن» ادّعاءً لا خبراً.
  bool get remoteStateKnown {
    final at = lastRemoteCheck;
    if (at == null) return false;
    return DateTime.now().difference(at) < const Duration(minutes: 3);
  }

  int getPendingCount() {
    cleanupBogusDemoUserSyncs(local.pendingSyncs);
    return local.pendingSyncs.length;
  }

  PendingSummary getPendingSummary() {
    cleanupBogusDemoUserSyncs(local.pendingSyncs);
    final actions = [...local.pendingSyncs]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final bucket = <String, int>{};
    final items = <PendingSummaryItem>[];

    for (final a in actions) {
      final key = '${a.tableName}|${a.action}';
      bucket[key] = (bucket[key] ?? 0) + 1;
      if (items.length < 40) {
        items.add(
          PendingSummaryItem(
            table: a.tableName,
            action: a.action,
            label: describeRecord(
              a.tableName,
              a.payload,
              local.recordOf(a.tableName, a.recordId),
            ),
            at: a.createdAt,
          ),
        );
      }
    }

    final rows = bucket.entries.map((e) {
      final parts = e.key.split('|');
      return SyncRow(parts[0], e.value, parts.length > 1 ? parts[1] : '');
    }).toList()..sort((a, b) => b.count.compareTo(a.count));

    return PendingSummary(total: actions.length, rows: rows, items: items);
  }

  String lastPullKey(String tenantId) => 'last_pull_at_$tenantId';

  /// نوع الجلسة وبصمة الأعمدة اللذان سحب بهما الجهاز آخر مرة — يُحفظان بجوار الختم.
  String lastPullAuthKey(String tenantId) => 'last_pull_auth_$tenantId';

  /// علامة السحب: `session` أو `anon`، ومعها [pullColumnsSignature].
  String pullMarkFor({required bool signedIn}) =>
      '${signedIn ? 'session' : 'anon'}:$pullColumnsSignature';

  String get _pullAuthMark => pullMarkFor(signedIn: SupabaseAuth.signedIn);

  /// ختم آخر سحب ناجح، أو `null` لسحب كامل.
  ///
  /// الختم الذي سُجّل بجلسة غير الجلسة الحالية لا يُعتمد: سحبٌ بلا دخول يُعاد له
  /// من القاعدة المحمية صفرُ سجل بلا خطأ، فيُسجَّل ختماً «ناجحاً» — ثم يطلب كل سحب
  /// تزايدي بعده ما تغيّر بعد ذلك الختم وحده، فلا تصل السجلات القديمة أبداً.
  /// أول سحب بعد الدخول يعود كاملاً فيُصلح الجهاز من تلقاء نفسه.
  ///
  /// ولا يُعتمد كذلك ختمٌ سُجّل بأعمدة غير الأعمدة الحالية — انظر [pullColumnsSignature].
  Future<String?> getLastPullAt() async {
    final tenantId = local.tenantId;
    if (tenantId == null) return null;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(lastPullAuthKey(tenantId)) != _pullAuthMark)
      return null;
    return prefs.getString(lastPullKey(tenantId));
  }

  Future<void> _setLastPullAt(String tenantId, String iso) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(lastPullKey(tenantId), iso);
    await prefs.setString(lastPullAuthKey(tenantId), _pullAuthMark);
  }

  Future<RemoteChangeSummary> checkRemoteChanges() async {
    final tenantId = local.tenantId;
    if (tenantId == null) {
      return RemoteChangeSummary(total: 0, rows: [], items: [], since: null);
    }

    final rows = <SyncRow>[];
    final items = <PendingSummaryItem>[];
    final allNewKeys = <String>[];
    var total = 0;
    var failed = false;

    // الجداول تُسأل معاً، والنتائج تُجمع بترتيبها
    final checks = await mapPooled(syncedTables, pullConcurrency, (
      cloud,
    ) async {
      String? cursor;
      final newIds = <String>[];
      final samples = <PendingSummaryItem>[];
      var tableFailed = false;
      try {
        cursor = await _cursor(tenantId, cloud);
        await local.ensureStampsLoaded();
        final localStamps = local.serverStampsOf(cloud);
        var from = 0;
        while (true) {
          // ختم السيرفر هو الفيصل: `updated_at` يكتبه الجهاز بساعته، فتعديلٌ
          // رُفع متأخراً كان يبدو «قديماً» فلا يُحسب تغييراً قادماً
          final page = await _select(
            cloud,
            tenantId,
            columns: 'id,server_updated_at',
            since: cursor,
            from: from,
            to: from + pullPageSize - 1,
            order: 'server_updated_at.desc',
          );
          if (page == null) {
            if (!missingTables.contains(cloud)) tableFailed = true;
            break;
          }
          newIds.addAll(pickChangedIds(page, localStamps));
          if (page.length < pullPageSize) break;
          from += page.length;
        }

        if (newIds.isNotEmpty) {
          final full = await _selectIn(
            cloud,
            tenantId,
            newIds.take(10).toList(),
          );
          if (full == null) {
            tableFailed = true;
          } else {
            for (final row in full) {
              samples.add(
                PendingSummaryItem(
                  table: cloud,
                  action: local.recordOf(cloud, '${row['id']}') != null
                      ? 'UPDATE'
                      : 'INSERT',
                  label: describeRecord(cloud, row, null),
                  at: '${row['updated_at'] ?? ''}',
                ),
              );
            }
          }
        }
      } catch (_) {
        tableFailed = true;
      }
      return (
        cloud: cloud,
        cursor: cursor,
        newIds: newIds,
        samples: samples,
        failed: tableFailed,
      );
    });

    // أقدم مؤشر جدول: يُعرض للمستخدم «منذ متى» لم يصله شيء
    String? since;
    for (final check in checks) {
      if (check.failed) failed = true;
      final cursor = check.cursor;
      since = since == null
          ? cursor
          : (toTimestamp(cursor) < toTimestamp(since) ? cursor : since);
      if (check.newIds.isEmpty) continue;
      rows.add(SyncRow(check.cloud, check.newIds.length));
      total += check.newIds.length;
      for (final id in check.newIds) {
        allNewKeys.add('${check.cloud}:$id');
      }
      items.addAll(check.samples);
    }

    // الحذف القادم تغييرٌ كبقيته: عدّه يمنع «متزامن» وفي السحابة حذفٌ لم يصل
    try {
      final deletes = await _pendingRemoteDeletes(tenantId);
      if (deletes.isNotEmpty) {
        rows.add(SyncRow('deleted_records', deletes.length));
        total += deletes.length;
        allNewKeys.addAll(deletes);
      }
    } catch (_) {
      failed = true;
    }

    items.sort((a, b) => b.at.compareTo(a.at));
    if (items.length > 40) items.removeRange(40, items.length);
    if (failed) {
      // فحص ناقص لا يُثبت خلوّ السحابة: يُضاف ما وُجد ولا يُمسح ما عُرف، ولا
      // يُسجَّل وقت فحص كان سيُظهر «متزامن» على غير حقيقة.
      remotePendingIds.addAll(allNewKeys);
    } else {
      lastRemoteCheck = DateTime.now();
      remotePendingIds
        ..clear()
        ..addAll(allNewKeys);
    }

    return RemoteChangeSummary(
      total: total,
      rows: rows..sort((a, b) => b.count.compareTo(a.count)),
      items: items,
      since: since,
    );
  }

  /// مفاتيح ما حُذف في السحابة ولم يُطبَّق على الجهاز بعد.
  Future<List<String>> _pendingRemoteDeletes(String tenantId) async {
    final since = await _cursor(tenantId, deletesCursor);
    final keys = <String>[];
    final pending = {for (final p in local.pendingSyncs) '${p.tableName}:${p.recordId}'};
    await local.ensureStampsLoaded();
    var n = 0;

    for (var from = 0; ; from += pullPageSize) {
      final page = await _select(
        'deleted_records',
        tenantId,
        columns: 'table_name,record_id,deleted_at',
        since: since,
        sinceColumn: 'deleted_at',
        from: from,
        to: from + pullPageSize - 1,
        order: 'deleted_at.asc',
      );
      if (page == null) return keys;

      for (final row in page) {
        if (++n % 128 == 0) await UiBudget.yieldIfNeeded();
        final table = '${row['table_name'] ?? ''}';
        final id = '${row['record_id'] ?? ''}';
        if (table.isEmpty || id.isEmpty) continue;
        final stamp = local.serverStamp(table, id);
        final applies = shouldApplyRemoteDelete(
          existsLocally: stamp != null || local.recordOf(table, id) != null,
          localStamp: stamp,
          deletedAt: '${row['deleted_at'] ?? ''}',
          isPending: pending.contains('$table:$id'),
        );
        if (applies) keys.add('$table:$id');
      }

      if (page.length < pullPageSize) return keys;
    }
  }

  List<PendingSync> getFailedActions() {
    return local.pendingSyncs
        .where((a) => a.retryCount >= maxSyncRetries)
        .toList();
  }

  /// كل عملية معلّقة سجّلت خطأً، سواء استنفدت محاولاتها أم لا.
  List<PendingSync> getStuckActions() {
    return local.pendingSyncs.where((a) => a.lastError != null).toList();
  }

  /// أسباب التعثّر مجمّعة: السبب → عدد السجلات المتأثرة به.
  Map<String, int> failureReasons() {
    final out = <String, int>{};
    for (final a in getStuckActions()) {
      final key = a.lastError ?? '';
      if (key.isEmpty) continue;
      out[key] = (out[key] ?? 0) + 1;
    }
    return out;
  }

  /// [refreshRemote] يفحص بعد الرفع ما تغيّر في السحابة لعدّاد الواجهة — جولة
  /// على كل الجداول. الرفع التلقائي يستغني عنها: السحب يليه عند أي إشارة.
  Future<SyncResult> push({bool refreshRemote = true}) async {
    await local.ensureStampsLoaded();
    if (_syncing)
      return SyncResult(success: false, message: 'عملية مزامنة أخرى جارية');
    if (local.isMaster) {
      return SyncResult(
        success: false,
        message: 'وضع المطور لا يقوم بمزامنة بيانات المدارس',
      );
    }
    final tenantId = local.tenantId;
    if (tenantId == null)
      return SyncResult(success: false, message: 'لا توجد منشأة محددة');
    // القاعدة المحلية لمنشأة أخرى: لا يُرفع إليها ولا يُسحب فوقها قبل تبديلها
    final dbTenant = local.dbTenantId;
    if (dbTenant != null && dbTenant != tenantId) {
      return SyncResult(
        success: false,
        message: 'البيانات المحلية تخص منشأة أخرى. أعد تسجيل الدخول.',
      );
    }

    _syncing = true;
    try {
      final result = await pushPendingChanges(tenantId);
      if (result.pushed > 0 && refreshRemote) {
        try {
          await checkRemoteChanges();
        } catch (_) {}
      }
      local.notifySync();
      String message;
      if (result.failed > 0) {
        // السبب يُذكر هنا مباشرةً: تبويب الإعدادات قد يكون محجوباً عن صلاحية
        // المستخدم، فإحالته إليه تتركه بلا تفسير لما جرى.
        final stuck = local.pendingSyncs
            .where((a) => a.lastError != null)
            .toList();
        final reason = stuck.firstOrNull?.lastError;
        message =
            'تم رفع ${result.pushed} تعديلاً، وتعذّر رفع ${result.failed}.'
            '${reason != null ? '\nالسبب: $reason' : ''}';
      } else {
        message = 'تم رفع ${result.pushed} تعديلاً بنجاح';
      }
      return SyncResult(
        success: result.failed == 0,
        message: message,
        pushed: result.pushed,
        failed: result.failed,
      );
    } catch (err) {
      return SyncResult(success: false, message: err.toString());
    } finally {
      _syncing = false;
    }
  }

  /// [forceHeal]: السحب اليدوي يفحص النقص بلا انتظار موعده — هو ما يضغطه من فقد بياناته.
  Future<SyncResult> pull({bool forceHeal = false}) async {
    if (_syncing)
      return SyncResult(success: false, message: 'عملية مزامنة أخرى جارية');
    if (local.isMaster) {
      return SyncResult(
        success: false,
        message: 'وضع المطور لا يقوم بمزامنة بيانات المدارس',
      );
    }
    final tenantId = local.tenantId;
    if (tenantId == null)
      return SyncResult(success: false, message: 'لا توجد منشأة محددة');
    // القاعدة المحلية لمنشأة أخرى: لا يُرفع إليها ولا يُسحب فوقها قبل تبديلها
    final dbTenant = local.dbTenantId;
    if (dbTenant != null && dbTenant != tenantId) {
      return SyncResult(
        success: false,
        message: 'البيانات المحلية تخص منشأة أخرى. أعد تسجيل الدخول.',
      );
    }

    _syncing = true;
    try {
      final result = await pullFromCloud(tenantId);
      // ما فات الجهاز ولا يعود بالسحب التدريجي: مقارنة كاملة أول مرة ثم أسبوعياً
      final pulled = result.pulled + await healIfDue(tenantId, force: forceHeal);
      // هوية المنشأة تصل ضمن السحب: تُقرأ فوراً ليظهر الشعار واللون المعتمد
      await local.onPulled();
      final removedNote = result.removed > 0
          ? ' وحُذف ${result.removed} سجلاً محذوفاً من السحابة'
          : '';
      local.notifySync();

      if (!result.isComplete) {
        final names = result.failedTables.keys
            .map((t) => tableLabelsAr[t] ?? t)
            .join('، ');
        return SyncResult(
          success: false,
          message:
              'سحب ناقص: تم سحب $pulled سجلاً$removedNote، '
              'وتعذّر جلب ($names). ${result.failedTables.values.first}',
          pulled: pulled,
          removed: result.removed,
        );
      }

      return SyncResult(
        success: true,
        message: 'تم سحب $pulled سجلاً$removedNote',
        pulled: pulled,
        removed: result.removed,
      );
    } catch (err) {
      return SyncResult(success: false, message: err.toString());
    } finally {
      _syncing = false;
    }
  }

  /// مزامنة كاملة: رفع ثم سحب — المقابل لـ `syncAll` في النسخة المكتبية.
  ///
  /// الرفع يسبق السحب دائماً: السحب أولاً كان يجلب النسخة السحابية الأقدم
  /// فوق تعديل محلي لم يُرفع بعد، فيبدو للمستخدم أن تعديله «رجع».
  Future<SyncResult> syncAll() async {
    final pushResult = await push();
    if (!pushResult.success &&
        pushResult.pushed == 0 &&
        getPendingCount() > 0) {
      return pushResult;
    }
    final pullResult = await pull(forceHeal: true);
    return SyncResult(
      success: pushResult.success && pullResult.success,
      message: '${pushResult.message} · ${pullResult.message}',
      pushed: pushResult.pushed,
      pulled: pullResult.pulled,
      failed: pushResult.failed,
      removed: pullResult.removed,
    );
  }

  Future<({int pushed, int failed})> pushPendingChanges(String tenantId) async {
    await local.ensureStampsLoaded();
    // عمليات منشأة أخرى لا تُرفع إلى سحابة هذه: بقايا جهاز انتقل بين منشأتين
    final all = [
      ...local.pendingSyncs.where(
        (a) => a.tenantId.isEmpty || a.tenantId == tenantId,
      ),
    ];
    final actions = all.where((a) => a.retryCount < maxSyncRetries).toList();
    if (actions.isEmpty) return (pushed: 0, failed: all.length);

    var pushed = 0;
    var failed = 0;

    final deletesByTable = <String, List<PendingSync>>{};
    final writesByTable = <String, List<PendingSync>>{};
    for (final a in actions) {
      final bucket = a.action == 'DELETE' ? deletesByTable : writesByTable;
      bucket.putIfAbsent(a.tableName, () => []).add(a);
    }

    // ترتيب الجداول حسب تبعية المفاتيح الأجنبية.
    //
    // `syncedTables` مرتّبة من الأصل إلى الفرع (المعلمون ثم المجموعات ثم
    // الطلاب ثم الدفعات). ترك الترتيب على ترتيب الطابور كان يرفع الدفعة قبل
    // صاحبها فيرفضها القيد الأجنبي، ويُحتسب ذلك فشلاً على سجل سليم.
    // الحذف يسير عكس ذلك: الفروع أولاً حتى لا نحذف أصلاً ما زال مرتبطاً.
    List<String> ordered(Iterable<String> names, {required bool reverse}) {
      final list = names.toList()
        ..sort((a, b) {
          final ia = syncedTables.indexOf(a);
          final ib = syncedTables.indexOf(b);
          return (ia < 0 ? syncedTables.length : ia).compareTo(
            ib < 0 ? syncedTables.length : ib,
          );
        });
      return reverse ? list.reversed.toList() : list;
    }

    for (final tableName in ordered(deletesByTable.keys, reverse: true)) {
      final list = deletesByTable[tableName]!;
      for (var i = 0; i < list.length; i += pushChunk) {
        final chunk = list.sublist(i, (i + pushChunk).clamp(0, list.length));
        final ids = chunk
            .map((a) => a.recordId)
            .where((id) => id.isNotEmpty)
            .toList();
        if (ids.isEmpty) continue;
        try {
          await _deleteIds(tableName, tenantId, ids);
          pushed += chunk.length;
          _completeActions(chunk, markSynced: false);
        } catch (err) {
          failed += chunk.length;
          _markFailed(
            chunk,
            describeSupabaseError(err, tableName),
            transient: isTransientSyncError(err),
          );
        }
      }
    }

    for (final tableName in ordered(writesByTable.keys, reverse: false)) {
      final list = writesByTable[tableName]!;
      for (var i = 0; i < list.length; i += pushChunk) {
        final chunk = list.sublist(i, (i + pushChunk).clamp(0, list.length));
        final rows = <Map<String, dynamic>>[];
        final kept = <PendingSync>[];
        final cloudStamps = await _cloudStampsOf(tableName, tenantId, chunk);
        for (final action in chunk) {
          final recordId = action.recordId.isNotEmpty
              ? action.recordId
              : '${action.payload?['id'] ?? ''}';
          if (recordId.isEmpty) continue;
          // عدّل جهاز آخر السجل بعد آخر نسخة وصلتنا: رفعه كاملاً يعيد حقوله القديمة
          // فيمحو تعديل ذلك الجهاز. يُرفع ما عدّلناه وحده، ويُسحب الناتج المدمج
          //
          // سجل هوية المنشأة واحد يجمع الاسم والشعار والألوان والإعدادات، تعدّل أجزاءه أجهزة
          // مختلفة والمطور: يُرفع منه ما عدّلناه دائماً لا السجل كاملاً، فلا يعيد جهاز لم
          // يسحب بعدُ اسماً غيّره المطور الاسمَ القديم فوقه (مدرسة المستر 11/2026)
          if (action.action == 'UPDATE' &&
              (tableName == 'institution_settings' || editedElsewhere(cloudStamps[recordId], local.serverStamp(tableName, recordId)))) {
            if (await _pushChangedFields(tableName, tenantId, action)) {
              pushed++;
            } else {
              failed++;
            }
            continue;
          }
          var fullRecord = {...?action.payload};
          final localRec = local.recordOf(tableName, recordId);
          if (localRec != null) {
            fullRecord = {...localRec, ...?action.payload, 'id': recordId};
          } else {
            fullRecord = {...fullRecord, 'id': recordId};
          }
          // حصة بلا مجموعة ولا شعبة لا مكان لها في السحابة — تبقى ظاهرة كفاشلة
          if (tableName == 'sessions' &&
              '${fullRecord['group_id'] ?? ''}'.isEmpty &&
              '${fullRecord['room_id'] ?? ''}'.isEmpty) {
            failed += 1;
            _markFailed(
              [action],
              'الحصص والحضور: حصة بلا مادة ولا شعبة.',
            );
            continue;
          }

          rows.add(sanitizePayload(tableName, fullRecord, tenantId));
          kept.add(action);
        }
        if (rows.isEmpty) continue;

        try {
          await _upsert(tableName, rows);
          pushed += kept.length;
          _completeActions(kept, markSynced: true);
        } catch (err) {
          // الشبكة مقطوعة: إعادة المحاولة صفاً صفاً تعني 50 نداءً فاشلاً بلا
          // فائدة. نُسجّل السبب بلا استهلاك محاولات ونتوقف — الطابور سليم
          // وسيُرفع كما هو عند عودة الاتصال.
          if (isTransientSyncError(err)) {
            _markFailed(
              kept,
              describeSupabaseError(err, tableName),
              transient: true,
            );
            failed += kept.length;
            return (
              pushed: pushed,
              failed: failed + (all.length - actions.length),
            );
          }

          // صف واحد معطوب يُسقط الدفعة كلها، فتُعاد صفاً صفاً لعزله وحده
          var rowFailed = 0;
          for (var k = 0; k < rows.length; k++) {
            try {
              await _upsert(tableName, [rows[k]]);
              pushed++;
              _completeActions([kept[k]], markSynced: true);
            } catch (rowErr) {
              // سندان برقم واحد صدرا من جهازين بلا اتصال: يُمنح هذا السند رقماً
              // متاحاً ويُحفظ رقمه الورقي في بيانه، بدل انتظار تدخل يدوي من المدير
              if (tableName == 'payments' && isDuplicateReceiptError(rowErr)) {
                final reissued = await _retryWithFreshReceipt(
                  kept[k],
                  tenantId,
                );
                if (reissued) {
                  pushed++;
                  continue;
                }
              }
              rowFailed++;
              _markFailed(
                [kept[k]],
                describeSupabaseError(rowErr, tableName),
                transient: isTransientSyncError(rowErr),
              );
            }
          }
          failed += rowFailed;
        }
      }
    }

    return (pushed: pushed, failed: failed + (all.length - actions.length));
  }

  /// أختام السحابة لسجلات التعديل في دفعة، لكشف ما عدّله جهاز آخر منذ آخر سحب.
  /// تعذّر الفحص: يُرفع كما كان، فلا يعلق الطابور بسببه.
  Future<Map<String, String>> _cloudStampsOf(String tableName, String tenantId, List<PendingSync> chunk) async {
    final ids = [for (final a in chunk) if (a.action == 'UPDATE' && a.recordId.isNotEmpty) a.recordId];
    if (ids.isEmpty) return const {};
    try {
      await SupabaseAuth.ensureFresh();
      final uri = Uri.parse('$supabaseUrl/rest/v1/$tableName').replace(
        queryParameters: {
          'select': 'id,server_updated_at',
          'tenant_id': 'eq.$tenantId',
          'id': 'in.(${ids.join(',')})',
        },
      );
      final res = await cloudRequest('GET', uri, headers: _headers);
      if (res.statusCode >= 400) return const {};
      final decoded = jsonDecode(res.body);
      return {
        if (decoded is List)
          for (final r in decoded)
            if (r is Map && r['server_updated_at'] != null) '${r['id']}': '${r['server_updated_at']}',
      };
    } catch (_) {
      return const {};
    }
  }

  /// رفع الحقول المعدَّلة وحدها على سجل تغيّر في السحابة. لا يُحفظ ختم السيرفر
  /// محلياً، فيجلب السحب التالي السجل المدمج بتعديل الجهازين.
  Future<bool> _pushChangedFields(String tableName, String tenantId, PendingSync action) async {
    final clean = changedFieldsPatch(tableName, action.payload, tenantId);
    if (clean.isEmpty) {
      _completeActions([action], markSynced: true);
      return true;
    }
    try {
      await SupabaseAuth.ensureFresh();
      final uri = Uri.parse('$supabaseUrl/rest/v1/$tableName').replace(
        queryParameters: {'id': 'eq.${action.recordId}', 'tenant_id': 'eq.$tenantId'},
      );
      final res = await cloudRequest('PATCH', uri, headers: _headers, body: jsonEncode(clean));
      if (res.statusCode >= 400) throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
      _completeActions([action], markSynced: true);
      return true;
    } catch (err) {
      _markFailed([action], describeSupabaseError(err, tableName), transient: isTransientSyncError(err));
      return false;
    }
  }

  /// إعادة رفع سند برقم جديد بعد تعارض رقمه. يعيد `true` إن نجح الرفع.
  Future<bool> _retryWithFreshReceipt(
    PendingSync action,
    String tenantId,
  ) async {
    if (local.reissueReceiptNumber(action.recordId) == null) return false;
    final updated = local.recordOf('payments', action.recordId);
    if (updated == null) return false;
    try {
      await _upsert('payments', [
        sanitizePayload('payments', updated, tenantId),
      ]);
      // رقم جديد غيّر الطابور: أكمل الصف الحالي لا اللقطة القديمة
      final current = local.pendingSyncs.where((p) => p.id == action.id).firstOrNull;
      if (current != null) _completeActions([current], markSynced: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// إنهاء عمليات رُفعت بنجاح — لا يُحذف صف الطابور إن تغيّر أثناء الانتظار.
  void _completeActions(List<PendingSync> actions, {required bool markSynced}) {
    // مرور واحد على الطابور لا مرور لكل عملية: طابور بالآلاف كان يجمّد الشاشة
    final queued = {for (final p in local.pendingSyncs) p.id: p};
    final done = [
      for (final a in actions)
        if (queued[a.id] case final current?)
          if (current.createdAt == a.createdAt && current.action == a.action) a,
    ];
    if (done.isEmpty) return;
    final ids = {for (final a in done) a.id};
    local.pendingSyncs.removeWhere((p) => ids.contains(p.id));
    if (!markSynced) return;
    for (final a in done) {
      local.markSynced(a.tableName, a.recordId);
    }
  }

  /// تسجيل فشل محاولة رفع.
  ///
  /// [transient] يعني خطأ نقل (شبكة أو خادم): تُحفظ الرسالة ولا يُستهلك رصيد
  /// المحاولات، لأن السجل سليم ولا ذنب له في انقطاع الاتصال.
  void _markFailed(
    List<PendingSync> actions,
    String message, {
    bool transient = false,
  }) {
    final now = DateTime.now().toUtc().toIso8601String();
    final queued = {for (final p in local.pendingSyncs) p.id: p};
    for (final a in actions) {
      final current = queued[a.id];
      // تعديل جديد وصل أثناء الرفع صفّر العداد عمداً: لا يُحمَّل فشل الحمولة القديمة
      if (current == null || current.createdAt != a.createdAt) continue;
      if (!transient) current.retryCount = current.retryCount + 1;
      current.lastError = message;
      current.lastAttemptAt = now;
    }
    if (!transient) {
      for (final table in {for (final a in actions) a.tableName}) {
        ErrorReport.instance.reportSyncFailure('SyncPushError', table, message);
      }
    }
  }

  /// إعادة السجلات المتعثرة إلى الطابور النشط — المقابل لزر إعادة المحاولة
  /// في `FailedSyncPanel`. يعيد عدد ما أُعيد تفعيله.
  int retryFailedActions() {
    final failed = getFailedActions();
    for (final a in failed) {
      a.retryCount = 0;
      a.lastError = null;
    }
    if (failed.isNotEmpty) local.notifySync();
    return failed.length;
  }

  /// إسقاط سجل متعثر نهائياً بعد أن يقرر المستخدم التخلي عنه.
  void discardAction(PendingSync action) {
    local.pendingSyncs.removeWhere((a) => a.id == action.id);
    local.notifySync();
  }

  /// جلب ما تغيّر في السحابة ودمجه محلياً — مطابق لـ `pullFromCloud`.
  ///
  /// لكل جدول مؤشر بختم السيرفر: أول سحب يجلب الجدول كاملاً، وما بعده يجلب
  /// المعرّفات والأختام منذ المؤشر ثم السجلات المختلفة عمّا عندنا وحدها. والحذف
  /// يصل من سجل المحذوفات الذي تملؤه القاعدة، فلا تُجلب معرّفات الجداول كلها.
  ///
  /// ختم السيرفر هو الفيصل لا `updated_at`: الأخير يكتبه الجهاز بساعته، فتعديلٌ
  /// رُفع متأخراً كان يحمل وقتاً أقدم من آخر سحب لجهاز آخر فلا يصله أبداً.
  ///
  /// ولا يُكتب فوق سجل له تعديل معلّق محلياً، ولا فوق نسخة معلّقة أحدث.
  Future<PullOutcome> pullFromCloud(
    String tenantId, {
    PullProgressCallback? onProgress,
  }) async {
    await local.ensureStampsLoaded();
    var totalPulled = 0;
    var totalRemoved = 0;
    final failedTables = <String, String>{};

    // عمودٌ جديد في التطبيق لا يغيّر ختم السيرفر لسجل قديم، فلا يصل أبداً:
    // تغيّر بصمة الأعمدة يُصفّر المؤشرات فيعود السحب التالي كاملاً مرة واحدة
    await _resetCursorsIfColumnsChanged(tenantId);
    await _skipOldDeletesOnFreshDevice(tenantId);

    // الجلب شبكيٌّ فيُطلب للجداول معاً، والتطبيق محليٌّ فيسير بترتيب الجداول بعده
    // المرفقات لا تُسحب دورياً: صورها تُجلب عند فتح السجل الذي تخصه وحده
    final tables = syncedTables
        .where((t) => t != 'student_attachments' && t != 'finance_attachments')
        .toList();

    // كل دفعة سجلات كانت تُبلغ الشاشة فتُرسم من جديد مئات المرات على جهاز ضعيف:
    // إبلاغٌ كل 250ms على الأكثر، وتغيّر المرحلة والنهاية يُبلغان دائماً
    var lastReportAt = 0;
    PullProgressPhase? lastPhase;

    void report({
      required int percent,
      required String table,
      required int done,
      required PullProgressPhase phase,
      int records = 0,
    }) {
      if (onProgress == null) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (phase == lastPhase && percent < 100 && now - lastReportAt < 250) return;
      lastReportAt = now;
      lastPhase = phase;
      onProgress(
        PullProgress(
          percent: percent.clamp(0, 100),
          tableLabel: tableLabelsAr[table] ?? table,
          tablesDone: done,
          tablesTotal: tables.length,
          recordsPulled: records,
          phase: phase,
        ),
      );
    }

    report(percent: 1, table: tables.first, done: 0, phase: PullProgressPhase.fetching);

    // أوزان الجلب بعدد السجلات المتوقع (عدّ السحابة) لا بالتساوي بين الجداول:
    // جدول المالية بـ 10 آلاف كان يُحسب ~2٪ فيتجمّد الشريط، والصغير يقفز بسرعة.
    var expectedFetchRows = 0;
    for (final cloud in tables) {
      final since = await _cursor(tenantId, cloud);
      if (since != null) continue; // تزايدي: حجمه غير معروف مسبقاً
      final n = await _cloudExactCount(cloud, tenantId);
      expectedFetchRows += n ?? 0;
      report(
        percent: 2,
        table: cloud,
        done: 0,
        phase: PullProgressPhase.fetching,
      );
    }

    var fetchedCount = 0;
    var fetchedRowsSoFar = 0;

    int fetchPercent() {
      if (expectedFetchRows > 0) {
        // 3–70٪ بنسبة ما نُزِّل من المتوقع: التنزيل قرابة ثلثي الوقت على جهاز حقيقي
        final ratio = (fetchedRowsSoFar / expectedFetchRows).clamp(0.0, 1.0);
        return (3 + ratio * 67).floor().clamp(3, 70);
      }
      // سحب تزايدي بلا عدّ: تقدّم بعدد الجداول
      if (tables.isEmpty) return 3;
      return (3 + (fetchedCount / tables.length) * 67).floor().clamp(3, 70);
    }

    void onFetchRows(String cloud, int n) {
      if (n <= 0) return;
      fetchedRowsSoFar += n;
      report(
        percent: fetchPercent(),
        table: cloud,
        done: fetchedCount,
        phase: PullProgressPhase.fetching,
        records: fetchedRowsSoFar,
      );
    }

    final fetchStartedAt = clockMs();
    final fetched = await mapPooled(
      tables,
      pullConcurrency,
      (cloud) async {
        final result = await _fetchTableChanges(
          cloud,
          tenantId,
          onRows: (n) => onFetchRows(cloud, n),
        );
        fetchedCount++;
        // إن لم يُبلَّغ أثناء الصفحات (جدول فارغ/فشل): ثبّت موضع الجدول
        final got = result.rows?.length ?? 0;
        if (got == 0) {
          report(
            percent: fetchPercent(),
            table: cloud,
            done: fetchedCount,
            phase: PullProgressPhase.fetching,
            records: fetchedRowsSoFar,
          );
        } else {
          report(
            percent: fetchPercent(),
            table: cloud,
            done: fetchedCount,
            phase: PullProgressPhase.fetching,
            records: fetchedRowsSoFar,
          );
        }
        return result;
      },
    );

    // جهاز جديد جلب كل جدول كاملاً: هذا السحب نفسه فحص نقص كامل، فلا يُعاد بعده
    final everyTableFull = fetched.every((f) => f.since == null);
    final totalRows = fetched.fold<int>(0, (sum, f) => sum + (f.rows?.length ?? 0));
    final rowDenom = totalRows > 0 ? totalRows : tables.length;
    var rowsApplied = 0;
    var applied = 0;

    local.beginPullApply();
    try {
    for (final f in fetched) {
      final cloud = f.cloud;
      applied++;
      final tableRows = f.rows?.length ?? 0;

      int applyPercent() {
        // التطبيق 70–95٪ بوزن السجلات الفعلي
        if (totalRows > 0) {
          return (70 + (rowsApplied / rowDenom) * 25).floor().clamp(70, 95);
        }
        return (70 + (applied / tables.length) * 25).floor().clamp(70, 95);
      }

      // انقطاعٌ في منتصف الجدول: يُسجَّل عطلاً ويُطبَّق ما وصل (أقدم السجلات بالختم)
      if (f.error != null) failedTables[cloud] = f.error!;
      if (f.error != null && !f.partial) {
        rowsApplied += tableRows;
        report(
          percent: applyPercent(),
          table: cloud,
          done: applied,
          phase: PullProgressPhase.applying,
          records: totalPulled,
        );
        await UiBudget.yieldIfNeeded();
        continue;
      }
      final rows = f.rows;
      if (rows == null) {
        rowsApplied += tableRows;
        report(
          percent: applyPercent(),
          table: cloud,
          done: applied,
          phase: PullProgressPhase.applying,
          records: totalPulled,
        );
        await UiBudget.yieldIfNeeded();
        continue;
      }

      try {
        final pendingIds = local.pendingSyncs
            .where((p) => p.tableName == cloud)
            .map((p) => p.recordId)
            .toSet();
        final toWrite = <Map<String, dynamic>>[];
        final stamps = <String, String>{};

        for (final record in rows) {
          final id = '${record['id']}';
          if (pendingIds.contains(id)) continue;

          final loc = local.recordOf(cloud, id);
          if (loc != null &&
              loc['sync_status'] == 'pending' &&
              toTimestamp(loc['updated_at']) >
                  toTimestamp(record['updated_at']) + stampToleranceMs) {
            continue;
          }

          final rest = Map<String, dynamic>.from(record)..remove('tenant_id');
          final stamp = '${rest.remove('server_updated_at') ?? ''}';
          if (stamp.isNotEmpty) stamps[id] = stamp;
          if (cloud == 'enrollments' &&
              (rest['enrolled_at'] == null ||
                  '${rest['enrolled_at']}'.isEmpty) &&
              rest['enrollment_date'] != null) {
            rest['enrolled_at'] = rest['enrollment_date'];
          }
          rest['sync_status'] = 'synced';
          toWrite.add(rest);
        }

        // دفعات أصغر مع إفساح للإطار: لا يحبس الواجهة أثناء عمل المستخدم
        const chunkSize = 120;
        final baseRows = rowsApplied;
        if (!local.hydrateOnPull(cloud)) {
          // مؤجّل وغير مفتوح: قرص فقط — الشاشة تحمّله لاحقاً بـ ensureTables
          if (toWrite.isNotEmpty) {
            await local.persistPullOnly(cloud, toWrite);
            totalPulled += toWrite.length;
            local.rememberServerStamps(cloud, stamps);
          }
          rowsApplied = baseRows + tableRows;
          report(
            percent: applyPercent(),
            table: cloud,
            done: applied,
            phase: PullProgressPhase.applying,
            records: totalPulled,
          );
          await _setCursor(tenantId, cloud, f.maxStamp, startedAt: f.partial ? null : fetchStartedAt);
          await UiBudget.yieldIfNeeded();
          continue;
        }
        if (toWrite.isNotEmpty) await local.prepareApply(cloud);
        if (toWrite.isEmpty) {
          rowsApplied = baseRows + tableRows;
          report(
            percent: applyPercent(),
            table: cloud,
            done: applied,
            phase: PullProgressPhase.applying,
            records: totalPulled,
          );
        } else {
          for (var i = 0; i < toWrite.length; i += chunkSize) {
            final end = i + chunkSize > toWrite.length ? toWrite.length : i + chunkSize;
            final chunk = toWrite.sublist(i, end);
            local.putRows(cloud, chunk);
            totalPulled += chunk.length;
            rowsApplied = baseRows + ((end / toWrite.length) * tableRows).floor();
            report(
              percent: applyPercent(),
              table: cloud,
              done: applied,
              phase: PullProgressPhase.applying,
              records: totalPulled,
            );
            await UiBudget.yieldIfNeeded();
          }
          rowsApplied = baseRows + tableRows;
          local.rememberServerStamps(cloud, stamps);
        }

        // الجلب الكامل يعرف السحابة كلها: سجلٌ مُزامَن غائب عنها حُذف هناك. وما
        // كُتب محلياً قُبيل بدء الجلب قد يكون رُفع للتوّ فلا يُحكم عليه.
        // والجلب المنقطع لا يعرفها كلها، فلا يُحذف بغيابه شيء.
        if (f.since == null && !f.partial) {
          final cloudIds = rows.map((r) => '${r['id']}').toSet();
          final toRemove = [
            for (final r in local.allOf(cloud))
              if (r['sync_status'] == 'synced' &&
                  !cloudIds.contains('${r['id']}') &&
                  !pendingIds.contains('${r['id']}') &&
                  toTimestamp(r['updated_at']) < f.startedAt - cursorOverlapMs)
                '${r['id']}',
          ];
          if (toRemove.isNotEmpty) {
            local.removeIds(cloud, toRemove);
            totalRemoved += toRemove.length;
          }
        }

        await _setCursor(tenantId, cloud, f.maxStamp, startedAt: f.partial ? null : fetchStartedAt);
      } catch (err) {
        failedTables[cloud] = describeSupabaseError(err, cloud);
        rowsApplied += tableRows;
        report(
          percent: applyPercent(),
          table: cloud,
          done: applied,
          phase: PullProgressPhase.applying,
          records: totalPulled,
        );
      }

      await UiBudget.yieldIfNeeded();
    }

    report(
      percent: 96,
      table: 'students',
      done: tables.length,
      phase: PullProgressPhase.finishing,
      records: totalPulled,
    );
    totalRemoved += await _applyRemoteDeletes(tenantId);
    await UiBudget.yieldIfNeeded();

    // مطابقة العدد مع السحابة: أي جدول أقل من `count:exact` يُصفَّر مؤشّره ويُعدّ ناقصاً
    report(
      percent: 97,
      table: 'students',
      done: tables.length,
      phase: PullProgressPhase.finishing,
      records: totalPulled,
    );
    await _flagShortTables(tenantId, tables, failedTables);

    // إصلاح فوري لمرة واحدة: الجداول التي نقصت يُعاد جلبها كاملاً في نفس السحب
    final short = [
      for (final e in failedTables.entries)
        if (e.value.startsWith('نقص في')) e.key,
    ];
    if (short.isNotEmpty) {
      for (final cloud in short) {
        final why = failedTables.remove(cloud);
        final again = await _fetchTableChanges(cloud, tenantId);
        if (again.error != null || again.rows == null) {
          failedTables[cloud] =
              again.error ??
              'تعذّر إعادة جلب ${tableLabelsAr[cloud] ?? cloud}';
          continue;
        }
        final rows = again.rows!;
        try {
          final pendingIds = local.pendingSyncs
              .where((p) => p.tableName == cloud)
              .map((p) => p.recordId)
              .toSet();
          final toWrite = <Map<String, dynamic>>[];
          final stamps = <String, String>{};
          for (final record in rows) {
            final id = '${record['id']}';
            if (pendingIds.contains(id)) continue;
            final loc = local.recordOf(cloud, id);
            if (loc != null &&
                loc['sync_status'] == 'pending' &&
                toTimestamp(loc['updated_at']) >
                    toTimestamp(record['updated_at']) + stampToleranceMs) {
              continue;
            }
            final rest = Map<String, dynamic>.from(record)..remove('tenant_id');
            final stamp = '${rest.remove('server_updated_at') ?? ''}';
            if (stamp.isNotEmpty) stamps[id] = stamp;
            if (cloud == 'enrollments' &&
                (rest['enrolled_at'] == null ||
                    '${rest['enrolled_at']}'.isEmpty) &&
                rest['enrollment_date'] != null) {
              rest['enrolled_at'] = rest['enrollment_date'];
            }
            rest['sync_status'] = 'synced';
            toWrite.add(rest);
          }
          if (!local.hydrateOnPull(cloud)) {
            if (toWrite.isNotEmpty) {
              await local.persistPullOnly(cloud, toWrite);
              totalPulled += toWrite.length;
              local.rememberServerStamps(cloud, stamps);
            }
          } else if (toWrite.isNotEmpty) {
            await local.prepareApply(cloud);
            local.putRows(cloud, toWrite);
            totalPulled += toWrite.length;
            local.rememberServerStamps(cloud, stamps);
          }
          // كم جهازاً فاته ماذا: يصل قائمة أعطال المطور كفحص النقص في الويب
          ErrorReport.instance.reportSyncFailure('SyncHealed', cloud, '${why ?? 'نقص'}، فجُلب الجدول كاملاً');
          await _setCursor(tenantId, cloud, again.maxStamp);
        } catch (err) {
          failedTables[cloud] = describeSupabaseError(err, cloud);
        }
      }
      await _flagShortTables(tenantId, short, failedTables);
    }

    // أرصدة الطلاب تُعاد من السجلات بعد كل سحب — بإفساح أطر كي لا تتجمّد الواجهة
    if (totalPulled > 0 || totalRemoved > 0) {
      await local.recalculateAllBalancesYielding();
    }
    remotePendingIds.clear();
    lastRemoteCheck = DateTime.now();
    if (failedTables.isEmpty) {
      await _setLastPullAt(tenantId, DateTime.now().toUtc().toIso8601String());
      if (everyTableFull) await _markHealFull(tenantId, DateTime.now().millisecondsSinceEpoch);
    }
    report(
      percent: 100,
      table: 'students',
      done: tables.length,
      phase: PullProgressPhase.finishing,
      records: totalPulled,
    );
    return PullOutcome(
      pulled: totalPulled,
      removed: totalRemoved,
      failedTables: failedTables,
    );
    } finally {
      await local.endPullApply();
    }
  }

  /// يقارن عدد الصفوف المحلية بعد السحابة (`Prefer: count=exact`) ويُسقط مؤشّر
  /// أي جدول ناقص كي يُعاد جلبه كاملاً في السحب التالي — بدل الاكتفاء بصفحةٍ
  /// ناجحة جزئياً والختم يتقدّم.
  Future<void> _flagShortTables(
    String tenantId,
    List<String> tables,
    Map<String, String> failedTables,
  ) async {
    for (final cloud in tables) {
      if (failedTables.containsKey(cloud) || missingTables.contains(cloud)) {
        continue;
      }
      final remote = await _cloudExactCount(cloud, tenantId);
      if (remote == null) continue;
      final localCount = await local.countOf(cloud);
      if (localCount >= remote) continue;
      await _clearCursor(tenantId, cloud);
      failedTables[cloud] =
          'نقص في ${tableLabelsAr[cloud] ?? cloud}: '
          'محلي $localCount / سحابة $remote';
    }
  }

  /// عدد صفوف الجدول في السحابة لهذه المنشأة، أو `null` إن تعذّر العدّ.
  Future<int?> _cloudExactCount(String table, String tenantId) async {
    await SupabaseAuth.ensureFresh();
    final uri = Uri.parse('$supabaseUrl/rest/v1/$table').replace(
      queryParameters: {
        'select': 'id',
        'tenant_id': 'eq.$tenantId',
      },
    );
    try {
      final res = await SupabaseAuth.withRetryOnExpiry(
        () => cloudRequest(
          'GET',
          uri,
          headers: {
            ...SupabaseConfig.headers,
            'Prefer': 'count=exact',
            'Range': '0-0',
          },
        ),
        expired: (r) => SupabaseAuth.isExpiredResponse(r.statusCode, r.body),
      );
      if (res.statusCode >= 400) {
        if (isMissingTableError(res.statusCode, res.body)) {
          missingTables.add(table);
        }
        return null;
      }
      final range =
          res.headers['content-range'] ?? res.headers['Content-Range'] ?? '';
      final slash = range.lastIndexOf('/');
      if (slash < 0 || slash + 1 >= range.length) return null;
      final total = range.substring(slash + 1).trim();
      if (total == '*') return null;
      return int.tryParse(total);
    } catch (_) {
      return null;
    }
  }

  /// الشقّ الشبكي من سحب جدول: ما تغيّر منذ مؤشره، بلا لمس للبيانات المحلية.
  ///
  /// [rows] `null` مع [error] فارغ يعني جدولاً غير موجود في قاعدة المنشأة بعد.
  /// [onRows] يُستدعى بكل دفعة صفوف أثناء التصفّح — لتقدّم الشريط بوزن السجلات.
  Future<
    ({
      String cloud,
      String? since,
      int startedAt,
      String? maxStamp,
      List<Map<String, dynamic>>? rows,
      String? error,
      bool partial,
    })
  >
  _fetchTableChanges(
    String cloud,
    String tenantId, {
    void Function(int rows)? onRows,
  }) async {
    final startedAt = DateTime.now().millisecondsSinceEpoch;
    String? since;
    try {
      since = await _cursor(tenantId, cloud);
      var maxStamp = since;
      List<Map<String, dynamic>>? rows;

      var partial = false;

      /// صفحات ناقصة: ما وصل يُطبَّق والمؤشر عند آخر ختم فيه لا عند أحدث ما في السحابة.
      void takePages(({List<Map<String, dynamic>> rows, bool complete}) got) {
        if (got.complete) {
          rows = got.rows;
          return;
        }
        if (got.rows.isEmpty) return;
        rows = got.rows;
        partial = true;
        maxStamp = since;
        for (final r in got.rows) {
          maxStamp = laterStamp(maxStamp, '${r['server_updated_at'] ?? ''}');
        }
      }

      if (since == null) {
        takePages(await _fetchPages(cloud, tenantId, null, onRows: onRows));
        for (final r in rows ?? const <Map<String, dynamic>>[]) {
          maxStamp = laterStamp(maxStamp, '${r['server_updated_at'] ?? ''}');
        }
      } else {
        final changed = await _findChanged(cloud, tenantId, since);
        if (changed == null) {
          final error = missingTables.contains(cloud)
              ? null
              : 'تعذّر جلب بيانات ${tableLabelsAr[cloud] ?? cloud} من السحابة.';
          return (
            cloud: cloud,
            since: since,
            startedAt: startedAt,
            maxStamp: maxStamp,
            rows: null,
            error: error,
            partial: false,
          );
        }
        maxStamp = changed.maxStamp;
        if (changed.ids.isEmpty) {
          rows = <Map<String, dynamic>>[];
        } else if (changed.ids.length > maxIdFetch) {
          takePages(await _fetchPages(cloud, tenantId, since, onRows: onRows));
        } else {
          rows = await _fetchByIds(cloud, tenantId, changed.ids, onRows: onRows);
        }
      }

      final label = tableLabelsAr[cloud] ?? cloud;
      final error = partial
          ? 'انقطع جلب $label بعد ${rows!.length} سجل، ويُكمَل في المزامنة التالية.'
          : rows == null && !missingTables.contains(cloud)
          ? 'تعذّر جلب بيانات $label من السحابة.'
          : null;
      return (
        cloud: cloud,
        since: since,
        startedAt: startedAt,
        maxStamp: maxStamp,
        rows: rows,
        error: error,
        partial: partial,
      );
    } catch (err) {
      return (
        cloud: cloud,
        since: since,
        startedAt: startedAt,
        maxStamp: since,
        rows: null,
        error: describeSupabaseError(err, cloud),
        partial: false,
      );
    }
  }

  /// جهاز فارغ لا شيء عليه ليُحذف: يبدأ سجل المحذوفات من آخر ما فيه الآن بدل تنزيله كله
  /// (70 ألف صف عند المستر). يُؤخذ قبل السحب، فما يُحذف أثناءه يصل بعده.
  Future<void> _skipOldDeletesOnFreshDevice(String tenantId) async {
    if (await _cursor(tenantId, deletesCursor) != null) return;
    if (syncedTables.any((t) => local.serverStampsOf(t).isNotEmpty)) return;
    for (final t in syncedTables) {
      if (await local.countOf(t) > 0) return;
    }
    final last = await _select('deleted_records', tenantId, columns: 'deleted_at', from: 0, to: 0, order: 'deleted_at.desc');
    if (last == null || last.isEmpty) return;
    await _setCursor(tenantId, deletesCursor, '${last.first['deleted_at'] ?? ''}');
  }

  /// ما حُذف في السحابة منذ آخر سحب، من سجل المحذوفات الذي تملؤه القاعدة.
  ///
  /// إعادة تطبيق حذف قديم لا تضرّ: سجلٌ أُعيد إنشاؤه بعده يحمل ختماً أحدث فيبقى.
  Future<int> _applyRemoteDeletes(String tenantId) async {
    final startedAt = clockMs();
    var since = await _cursor(tenantId, deletesCursor);
    var maxStamp = since;
    var removed = 0;
    await local.ensureStampsLoaded();

    for (var from = 0; ; from += pullPageSize) {
      final page = await _select(
        'deleted_records',
        tenantId,
        columns: 'table_name,record_id,deleted_at',
        since: since,
        sinceColumn: 'deleted_at',
        from: from,
        to: from + pullPageSize - 1,
        order: 'deleted_at.asc',
      );
      // الجدول غير منشور بعد (هجرة لم تُنفَّذ): الحذف يُكتشف بالسحب الكامل
      if (page == null) return removed;

      final pending = {for (final p in local.pendingSyncs) '${p.tableName}:${p.recordId}'};
      // الحذف جملةً لكل جدول: حذف كل سجل وحده كان مسحاً للجدول كله
      final gone = <String, Set<String>>{};
      var n = 0;
      for (final row in page) {
        if (++n % 128 == 0) await UiBudget.yieldIfNeeded();
        final table = '${row['table_name'] ?? ''}';
        final id = '${row['record_id'] ?? ''}';
        final deletedAt = '${row['deleted_at'] ?? ''}';
        maxStamp = laterStamp(maxStamp, deletedAt);
        if (table.isEmpty || id.isEmpty || !syncedTables.contains(table)) continue;
        final stamp = local.serverStamp(table, id);
        final applies = shouldApplyRemoteDelete(
          // الجدول غير المفتوح ليس في الذاكرة: ختمه المحفوظ يدل أنه على القرص
          existsLocally: stamp != null || local.recordOf(table, id) != null,
          localStamp: stamp,
          deletedAt: deletedAt,
          isPending: pending.contains('$table:$id'),
        );
        if (applies) gone.putIfAbsent(table, () => {}).add(id);
      }
      // ما عُدّل أثناء الإفساح صار له عملية في الطابور: يُترك لها
      final nowPending = {for (final p in local.pendingSyncs) '${p.tableName}:${p.recordId}'};
      for (final e in gone.entries) {
        final ids = [for (final id in e.value) if (!nowPending.contains('${e.key}:$id')) id];
        if (ids.isEmpty) continue;
        local.removeIds(e.key, ids);
        removed += ids.length;
      }

      if (page.length < pullPageSize) break;
    }

    await _setCursor(tenantId, deletesCursor, maxStamp, startedAt: startedAt);
    return removed;
  }

  /// ما تغيّر في جدول منذ المؤشر ولا نملك نسخته، بجلب المعرّفات والأختام وحدها.
  /// ما رفعناه نحن يعود بالختم المحفوظ عندنا نفسه فلا يُجلب ثانيةً.
  Future<({List<String> ids, String? maxStamp})?> _findChanged(
    String cloud,
    String tenantId,
    String since,
  ) async {
    final localStamps = local.serverStampsOf(cloud);
    final ids = <String>[];
    String? maxStamp = since;

    for (var from = 0; ; from += pullPageSize) {
      final page = await _select(
        cloud,
        tenantId,
        columns: 'id,server_updated_at',
        since: since,
        sinceColumn: 'server_updated_at',
        from: from,
        to: from + pullPageSize - 1,
        order: 'server_updated_at.asc',
      );
      if (page == null) return null;

      ids.addAll(pickChangedIds(page, localStamps));
      for (final row in page) {
        maxStamp = laterStamp(maxStamp, '${row['server_updated_at'] ?? ''}');
      }
      if (page.length < pullPageSize) return (ids: ids, maxStamp: maxStamp);
    }
  }

  /// صفحات جدول بترتيب ختم السيرفر، فما جُلب قبل انقطاعٍ هو أقدم السجلات
  /// كلها: يُطبَّق ويتقدّم المؤشر إلى آخر ختم فيه، ويُكمَل الباقي في المزامنة
  /// التالية بدل إعادة الجدول من أوله على شبكة تنقطع. [complete] `false` يعني
  /// انقطاعاً في منتصفه، و[rows] ما وصل قبله.
  Future<({List<Map<String, dynamic>> rows, bool complete})> _fetchPages(
    String cloud,
    String tenantId,
    String? since, {
    void Function(int rows)? onRows,
  }) async {
    final all = <Map<String, dynamic>>[];
    for (var from = 0; ; from += pullPageSize) {
      final page = await _select(
        cloud,
        tenantId,
        since: since,
        sinceColumn: 'server_updated_at',
        from: from,
        to: from + pullPageSize - 1,
        // المعرّف يفصل الأختام المتساوية فلا يتبدّل ترتيبها بين صفحة وأخرى
        order: 'server_updated_at.asc,id.asc',
      );
      if (page == null) return (rows: all, complete: false);
      all.addAll(page);
      onRows?.call(page.length);
      if (page.length < pullPageSize) return (rows: all, complete: true);
    }
  }

  Future<List<Map<String, dynamic>>?> _fetchByIds(
    String cloud,
    String tenantId,
    List<String> ids, {
    void Function(int rows)? onRows,
  }) async {
    final all = <Map<String, dynamic>>[];
    for (var i = 0; i < ids.length; i += idFetchChunk) {
      final chunk = ids.sublist(
        i,
        i + idFetchChunk > ids.length ? ids.length : i + idFetchChunk,
      );
      final page = await _selectIn(cloud, tenantId, chunk);
      // كالويب: أي دفعة فاشلة تُلغي الجلب كله — لا يُقدَّم المؤشّر على نقص
      if (page == null) return null;
      all.addAll(page);
      onRows?.call(page.length);
    }
    return all;
  }

  /// مفاتيح فحص النقص — `healKey`: `next` موعد الفحص التالي، `full` آخر مقارنة كاملة اكتملت،
  /// `left` جداول بقيت من مقارنة كاملة لم تكتمل.
  String healKey(String tenantId, String what) => 'sync_heal_${what}_$tenantId';

  Future<void> _markHealFull(String tenantId, int now) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(healKey(tenantId, 'full'), now);
    await prefs.setInt(healKey(tenantId, 'next'), now + healCheckMs);
    await prefs.remove(healKey(tenantId, 'left'));
  }

  /// فحص النقص إن حان موعده (أو [force] للسحب اليدوي) — `healIfDue`. يعيد عدد ما جُلب.
  ///
  /// العدّ يجري بعد كل سحب، فما يبقى هنا المقارنة الكاملة: أول مرة على الجهاز ثم أسبوعياً.
  /// المقارنة التي تعذّر فيها جدول (مهلة على شبكة ضعيفة) تُكمَل بعد نصف ساعة بما بقي منها
  /// وحده، لا بالجداول كلها من جديد: حضور مدرسة كبيرة عشرات آلاف المعرّفات.
  Future<int> healIfDue(String tenantId, {bool force = false}) async {
    final prefs = await SharedPreferences.getInstance();
    int? read(String what) {
      final n = prefs.getInt(healKey(tenantId, what));
      return n != null && n > 0 ? n : null;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final mode = healMode(now, read('next'), read('full'), force: force);
    if (mode != 'full') return 0;
    final left = prefs.getStringList(healKey(tenantId, 'left'));
    final r = await _healStale(tenantId, left == null || left.isEmpty ? null : left.toSet());
    if (r.failed.isEmpty) {
      await _markHealFull(tenantId, now);
    } else {
      await prefs.setInt(healKey(tenantId, 'next'), now + healRetryMs);
      await prefs.setStringList(healKey(tenantId, 'left'), r.failed);
    }
    return r.healed;
  }

  String? _healError;

  /// معرّفات الجدول كله وأختامها في السحابة، صفحاتٍ بعد آخر معرّف (لا بإزاحة: إضافة أو حذف
  /// أثناء الجلب لا يُسقط سجلاً بين صفحتين). `null` عند أي فشل.
  Future<List<Map<String, dynamic>>?> _cloudIdStamps(String cloud, String tenantId) async {
    final all = <Map<String, dynamic>>[];
    String? after;
    for (;;) {
      await SupabaseAuth.ensureFresh();
      final uri = Uri.parse('$supabaseUrl/rest/v1/$cloud').replace(queryParameters: {
        'select': 'id,server_updated_at',
        'tenant_id': 'eq.$tenantId',
        if (after != null) 'id': 'gt.$after',
        'order': 'id.asc',
        'limit': '$pullPageSize',
      });
      try {
        final res = await SupabaseAuth.withRetryOnExpiry(
          () => cloudRequest('GET', uri, headers: _headers),
          expired: (r) => SupabaseAuth.isExpiredResponse(r.statusCode, r.body),
        );
        if (res.statusCode >= 400) {
          _healError = 'HTTP ${res.statusCode} ${res.body}';
          return null;
        }
        final page = await decodeRowsOffThread(res.body);
        all.addAll(page);
        if (page.length < pullPageSize) return all;
        after = '${page.last['id']}';
      } catch (err) {
        _healError = '$err';
        return null;
      }
    }
  }

  /// سجلات من السحابة إلى الجهاز بقواعد السحب — `writePulled`: لا فوق سجل له تعديل معلّق،
  /// ولا فوق نسخة محلية معلّقة أحدث. يعيد معرّفات ما كُتب.
  Future<List<String>> _writeHealed(String cloud, List<Map<String, dynamic>> rows, Set<String> pendingIds) async {
    final toWrite = <Map<String, dynamic>>[];
    final stamps = <String, String>{};
    for (final record in rows) {
      final id = '${record['id']}';
      if (pendingIds.contains(id)) continue;
      final loc = local.recordOf(cloud, id);
      if (loc != null &&
          loc['sync_status'] == 'pending' &&
          toTimestamp(loc['updated_at']) > toTimestamp(record['updated_at']) + stampToleranceMs) {
        continue;
      }
      final rest = Map<String, dynamic>.from(record)..remove('tenant_id');
      final stamp = '${rest.remove('server_updated_at') ?? ''}';
      if (stamp.isNotEmpty) stamps[id] = stamp;
      if (cloud == 'enrollments' &&
          (rest['enrolled_at'] == null || '${rest['enrolled_at']}'.isEmpty) &&
          rest['enrollment_date'] != null) {
        rest['enrolled_at'] = rest['enrollment_date'];
      }
      rest['sync_status'] = 'synced';
      toWrite.add(rest);
    }
    if (toWrite.isEmpty) return const [];
    if (!local.hydrateOnPull(cloud)) {
      await local.persistPullOnly(cloud, toWrite);
    } else {
      await local.prepareApply(cloud);
      local.putRows(cloud, toWrite);
    }
    local.rememberServerStamps(cloud, stamps);
    return [for (final r in toWrite) '${r['id']}'];
  }

  /// سجلات في السحابة غابت عن الجهاز، أو بقيت عليه بنسخة أقدم، ومؤشر السحب تجاوزها: السحب
  /// التدريجي لا يعود إليها أبداً، ولا تظهر إلا على جهاز جديد — `healMissing('full')`. كان حضور
  /// شعبة شهراً كاملاً في السحابة وغائباً عن ديسكتوب المدرسة (المستر، 11/2026).
  ///
  /// تُقارن معرّفات كل جدول وأختامه بما على الجهاز، والمختلف وحده يُجلب بقواعد السحب نفسها،
  /// فلا يُمسّ تعديل لم يُرفع. [only]: الجداول الباقية من مقارنة لم تكتمل.
  Future<({int healed, List<String> failed})> _healStale(String tenantId, Set<String>? only) async {
    await local.ensureStampsLoaded();
    var healed = 0;
    final failed = <String>[];
    // المرفقات تُجلب عند فتح سجلها، فغيابها عن الجهاز مقصود
    final tables = [
      for (final t in syncedTables)
        if (t != 'student_attachments' &&
            t != 'finance_attachments' &&
            !missingTables.contains(t) &&
            (only == null || only.contains(t)))
          t,
    ];
    local.beginPullApply();
    try {
      for (var i = 0; i < tables.length; i++) {
        final cloud = tables[i];
        try {
          _healError = null;
          final remote = await _cloudIdStamps(cloud, tenantId);
          if (remote == null) {
            // انقطاع: الباقي كله يُعاد بعد نصف ساعة، بدل طلب كل جدول على شبكة غائبة
            if (isTransientSyncError(_healError ?? '')) {
              failed.addAll(tables.sublist(i));
              break;
            }
            failed.add(cloud);
            continue;
          }
          final pendingIds = {
            for (final p in local.pendingSyncs)
              if (p.tableName == cloud) p.recordId,
          };
          final ids = pickHealIds(remote, local.serverStampsOf(cloud), pendingIds);
          if (ids.isEmpty) continue;
          // الغائب عن الجهاز غير الموجود عليه بنسخة أقدم (أو بلا ختم من إصدار قديم): الأول هو الضياع
          final absent = {
            for (final id in ids)
              if (!local.serverStampsOf(cloud).containsKey(id) && local.recordOf(cloud, id) == null) id,
          };

          List<Map<String, dynamic>>? rows;
          if (ids.length > healFetchAll) {
            final wanted = ids.toSet();
            final pages = await _fetchPages(cloud, tenantId, null);
            rows = pages.complete ? [for (final r in pages.rows) if (wanted.contains('${r['id']}')) r] : null;
          } else {
            rows = await _fetchByIds(cloud, tenantId, ids);
          }
          if (rows == null) {
            failed.add(cloud);
            continue;
          }
          final written = await _writeHealed(cloud, rows, pendingIds);
          if (written.isEmpty) continue;
          healed += written.length;
          final missing = written.where(absent.contains).length;
          // كم جهازاً فاته ماذا: يصل قائمة أعطال المطور بجدوله وعدده
          ErrorReport.instance.reportSyncFailure(
            'SyncHealed',
            cloud,
            'جُلب $missing سجلاً غاب عن الجهاز و${written.length - missing} كان عليه بنسخة أقدم',
          );
        } catch (_) {
          failed.add(cloud);
        }
        await UiBudget.yieldIfNeeded();
      }
      if (healed > 0) await local.recalculateAllBalancesYielding();
    } finally {
      await local.endPullApply();
    }
    return (healed: healed, failed: failed);
  }

  /// مؤشر الجدول: ختم السيرفر لآخر ما وصلنا منه.
  String cursorKey(String tenantId, String table) =>
      'sync_cursor_${tenantId}_$table';

  String columnsSignatureKey(String tenantId) => 'sync_columns_$tenantId';

  /// تصفير المؤشرات حين تتغيّر أعمدة التطبيق — انظر [pullColumnsSignature].
  Future<void> _resetCursorsIfColumnsChanged(String tenantId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = columnsSignatureKey(tenantId);
    final tablesKey = '${key}_tables';
    Map<String, String>? stored;
    try {
      final raw = prefs.getString(tablesKey);
      if (raw != null) stored = Map<String, String>.from(jsonDecode(raw) as Map);
    } catch (_) {
      stored = null;
    }
    final changed = tablesWithNewColumns(stored, prefs.getString(key));
    if (stored != null && changed!.isEmpty) return;

    // سجل المحذوفات لا يُعاد: أعمدته لا تتغيّر، وإعادته عشرات آلاف الصفوف بلا فائدة
    for (final table in changed ?? syncedTables) {
      await prefs.remove(cursorKey(tenantId, table));
    }
    await prefs.setString(key, pullColumnsSignature);
    await prefs.setString(tablesKey, jsonEncode(tableColumnSignatures));
  }

  Future<String?> _cursor(String tenantId, String table) async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(cursorKey(tenantId, table));
    return value == null || value.isEmpty ? null : value;
  }

  /// يحفظ مؤشر الجدول بعد سحبٍ طُبّق، و[startedAt] لحظة بدء طلبه ([clockMs]).
  ///
  /// التراجع دقيقةً عن المؤشر كان يعيد مع كل سحب كل ما كُتب في آخر دقيقة: بعد استعادة
  /// نسخة أو تعديل جماعي هي آلاف الصفوف كل ثلاث دقائق إلى الأبد. مؤشرٌ لم يتغيّر في
  /// سحبٍ بدأ بعد [cursorSettleMs] من رؤيته ثابت، فيُطلب بعده ما هو أحدث منه فقط.
  Future<void> _setCursor(String tenantId, String table, String? stamp, {int? startedAt}) async {
    if (stamp == null || stamp.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = cursorKey(tenantId, table);
    await prefs.setString(key, stamp);
    final seen = _cursorSeen[key];
    if (seen == null || seen.stamp != stamp) {
      _cursorSeen[key] = (stamp: stamp, at: clockMs());
    } else if (startedAt != null &&
        startedAt - seen.at >= cursorSettleMs &&
        prefs.getString(settledKey(key)) != stamp) {
      await prefs.setString(settledKey(key), stamp);
    }
  }

  final _cursorSeen = <String, ({String stamp, int at})>{};

  static String settledKey(String cursorKey) => '${cursorKey}_settled';

  /// ساعة لا تتأثر بتغيير وقت الجهاز — تُستبدل في الاختبارات.
  @visibleForTesting
  int Function() clockMs = () => _monotonic.elapsedMilliseconds;
  static final _monotonic = Stopwatch()..start();

  Future<void> _clearCursor(String tenantId, String table) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(cursorKey(tenantId, table));
  }

  /// يصفر كل مؤشرات السحب (والحذوفات) ليجلب السحب التالي الجداول كاملةً —
  /// لاسترجاع جهاز وصل بناقص بعد سحب جزئي وختم متقدّم.
  Future<void> resetAllPullCursors(String tenantId) async {
    final prefs = await SharedPreferences.getInstance();
    for (final table in [...syncedTables, deletesCursor]) {
      await prefs.remove(cursorKey(tenantId, table));
    }
    await prefs.remove(lastPullKey(tenantId));
  }

  /// سحب كامل بعد تصفير المؤشرات — بنفس قفل [pull] حتى لا يتداخل سحبان.
  Future<SyncResult> pullAllFresh({PullProgressCallback? onProgress}) async {
    if (_syncing) {
      return SyncResult(success: false, message: 'عملية مزامنة أخرى جارية');
    }
    if (local.isMaster) {
      return SyncResult(
        success: false,
        message: 'وضع المطور لا يقوم بمزامنة بيانات المدارس',
      );
    }
    final tenantId = local.tenantId;
    if (tenantId == null) {
      return SyncResult(success: false, message: 'لا توجد منشأة محددة');
    }
    final dbTenant = local.dbTenantId;
    if (dbTenant != null && dbTenant != tenantId) {
      return SyncResult(
        success: false,
        message: 'البيانات المحلية تخص منشأة أخرى. أعد تسجيل الدخول.',
      );
    }

    _syncing = true;
    try {
      await resetAllPullCursors(tenantId);
      final result = await pullFromCloud(tenantId, onProgress: onProgress);
      await local.onPulled();
      local.notifySync();
      if (!result.isComplete) {
        final names = result.failedTables.keys
            .map((t) => tableLabelsAr[t] ?? t)
            .join('، ');
        return SyncResult(
          success: false,
          message:
              'تنزيل ناقص: ${result.pulled} سجلاً — تعذّر ($names). '
              '${result.failedTables.values.first}',
          pulled: result.pulled,
          removed: result.removed,
        );
      }
      return SyncResult(
        success: true,
        message: 'تم تنزيل ${result.pulled} سجلاً بالكامل',
        pulled: result.pulled,
        removed: result.removed,
      );
    } catch (err) {
      return SyncResult(success: false, message: err.toString());
    } finally {
      _syncing = false;
    }
  }

  /// تراجعٌ عن المؤشر قبل الجلب — انظر [cursorOverlapMs].
  static String overlapped(String since) => DateTime.fromMillisecondsSinceEpoch(
    toTimestamp(since) - cursorOverlapMs,
    isUtc: true,
  ).toIso8601String();

  /// ترويسات الجلسة لا المفتاح المنشور: القاعدة محمية بـ RLS، والزائر المجهول
  /// يُعاد له جدول فارغ بلا خطأ — فكان السحب «ينجح» بصفر سجل والرفع يُرفض.
  Map<String, String> get _headers => {
    ...SupabaseConfig.headers,
    'Prefer': 'return=representation',
  };

  Future<List<Map<String, dynamic>>?> _select(
    String table,
    String tenantId, {
    String columns = '*',
    String? since,

    /// العمود الذي يُرشَّح به [since] — ختم السيرفر، أو وقت الحذف في سجل المحذوفات.
    String sinceColumn = 'server_updated_at',
    required int from,
    required int to,
    required String order,
  }) async {
    await SupabaseAuth.ensureFresh();
    final params = <String, String>{
      'select': columns,
      'tenant_id': 'eq.$tenantId',
      'order': order,
    };
    if (since != null && since.isNotEmpty) {
      // تراجعٌ عن المؤشر بلحظة: صفٌّ كُتب أثناء السحب السابق كان يُفوَّت للأبد
      final key = cursorKey(tenantId, sinceColumn == 'deleted_at' ? deletesCursor : table);
      final settled = (await SharedPreferences.getInstance()).getString(settledKey(key)) == since;
      params[sinceColumn] = 'gt.${settled ? since : overlapped(since)}';
    }
    final uri = Uri.parse(
      '$supabaseUrl/rest/v1/$table',
    ).replace(queryParameters: params);

    Object? lastError;
    for (var attempt = 0; attempt < pullPageRetries; attempt++) {
      try {
        final res = await SupabaseAuth.withRetryOnExpiry(
          () => cloudRequest('GET', uri, headers: {..._headers, 'Range': '$from-$to'}),
          expired: (r) => SupabaseAuth.isExpiredResponse(r.statusCode, r.body),
        );
        if (res.statusCode >= 400) {
          if (isMissingTableError(res.statusCode, res.body)) {
            missingTables.add(table);
            return null;
          }
          lastError = 'HTTP ${res.statusCode} ${res.body}';
          if (attempt + 1 < pullPageRetries && isTransientSyncError(lastError)) {
            await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
            continue;
          }
          if (!isTransientSyncError(lastError)) ErrorReport.instance.reportSyncFailure('SyncPullError', table, '$lastError');
          return null;
        }
        return await decodeRowsOffThread(res.body);
      } catch (err) {
        lastError = err;
        if (attempt + 1 < pullPageRetries && isTransientSyncError(err)) {
          await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
          continue;
        }
        if (!isTransientSyncError(err)) ErrorReport.instance.reportSyncFailure('SyncPullError', table, '$err');
        return null;
      }
    }
    return null;
  }

  /// جلب صفوف بمعرّفاتها. يعيد `null` عند الفشل — كالويب — لا قائمة فارغة تُخفي العطل.
  Future<List<Map<String, dynamic>>?> _selectIn(
    String table,
    String tenantId,
    List<String> ids,
  ) async {
    if (ids.isEmpty) return [];
    await SupabaseAuth.ensureFresh();
    final uri = Uri.parse('$supabaseUrl/rest/v1/$table').replace(
      queryParameters: {
        'select': '*',
        'tenant_id': 'eq.$tenantId',
        'id': 'in.(${ids.join(',')})',
      },
    );
    Object? lastError;
    for (var attempt = 0; attempt < pullPageRetries; attempt++) {
      try {
        final res = await SupabaseAuth.withRetryOnExpiry(
          () => cloudRequest('GET', uri, headers: _headers),
          expired: (r) => SupabaseAuth.isExpiredResponse(r.statusCode, r.body),
        );
        if (res.statusCode >= 400) {
          lastError = 'HTTP ${res.statusCode} ${res.body}';
          if (attempt + 1 < pullPageRetries && isTransientSyncError(lastError)) {
            await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
            continue;
          }
          if (!isTransientSyncError(lastError)) ErrorReport.instance.reportSyncFailure('SyncPullError', table, '$lastError');
          return null;
        }
        return await decodeRowsOffThread(res.body);
      } catch (err) {
        lastError = err;
        if (attempt + 1 < pullPageRetries && isTransientSyncError(err)) {
          await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
          continue;
        }
        if (!isTransientSyncError(err)) ErrorReport.instance.reportSyncFailure('SyncPullError', table, '$err');
        return null;
      }
    }
    return null;
  }

  /// رفع دفعة، وحفظ ختم السيرفر الذي تعيده القاعدة لكل صف.
  ///
  /// بلا حفظه يظن الجهاز أن ما رفعه للتوّ تغييرٌ قادم من السحابة: ختم الصف تغيّر
  /// هناك وما عنده ختمٌ يطابقه — فيقول «سحب 1» لتعديل هو صاحبه.
  Future<void> _upsert(String table, List<Map<String, dynamic>> rows) async {
    await SupabaseAuth.ensureFresh();
    final conflict = tableConflictTarget[table] ?? 'id';
    final uri = Uri.parse('$supabaseUrl/rest/v1/$table').replace(
      queryParameters: {
        'on_conflict': conflict,
        'select': 'id,server_updated_at',
      },
    );
    final body = await encodeRowsOffThread(rows);
    final res = await SupabaseAuth.withRetryOnExpiry(
      // دمجٌ بالمعرّف: إعادة الرفع بعد مهلةٍ وصل طلبها لا تكرّر سجلاً
      () => cloudRequest(
        'POST',
        uri,
        headers: {
          ..._headers,
          'Prefer': 'resolution=merge-duplicates,return=representation',
        },
        body: body,
      ),
      expired: (r) => SupabaseAuth.isExpiredResponse(r.statusCode, r.body),
    );
    if (res.statusCode >= 400) {
      throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
    }
    await _rememberStampsFrom(table, res.body);
  }

  /// أختام السيرفر من ردّ الرفع — تُتجاهَل بصمت إن لم يعدها الردّ.
  Future<void> _rememberStampsFrom(String table, String body) async {
    if (body.isEmpty) return;
    try {
      final data = await decodeRowsOffThread(body);
      final stamps = <String, String>{};
      for (final row in data) {
        final id = '${row['id'] ?? ''}';
        final stamp = '${row['server_updated_at'] ?? ''}';
        if (id.isNotEmpty && stamp.isNotEmpty) stamps[id] = stamp;
      }
      local.rememberServerStamps(table, stamps);
    } catch (_) {
      // ردٌّ بلا تمثيل: السحب التالي سيجلب الختم
    }
  }

  Future<void> _deleteIds(
    String table,
    String tenantId,
    List<String> ids,
  ) async {
    await SupabaseAuth.ensureFresh();
    final uri = Uri.parse('$supabaseUrl/rest/v1/$table').replace(
      queryParameters: {
        'id': 'in.(${ids.join(',')})',
        'tenant_id': 'eq.$tenantId',
      },
    );
    final res = await SupabaseAuth.withRetryOnExpiry(
      () => cloudRequest('DELETE', uri, headers: _headers),
      expired: (r) => SupabaseAuth.isExpiredResponse(r.statusCode, r.body),
    );
    if (res.statusCode >= 400) {
      throw Exception(res.body.isEmpty ? 'HTTP ${res.statusCode}' : res.body);
    }
  }
}
