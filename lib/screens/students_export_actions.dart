import 'package:flutter/material.dart';

import '../data/doc_export.dart';
import '../data/store.dart';
import '../data/students_export.dart';
import '../data/xlsx_styled.dart';
import '../models/models.dart';

const _xlsxMime = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// سياق التصدير: أسماء الأعوام، ومجاميع الأقساط لمن يرى المالية — `exportContext`.
StudentExportContext studentExportContext(AppStore store) {
  final finance = store.can('finance');
  return StudentExportContext(
    includeFinance: finance,
    yearLabels: {for (final y in store.academicYears) y.id: y.label},
    money: finance ? moneyByStudent(store.installments) : const {},
  );
}

/// ملف شعبة واحدة باسمها: ورقة بكل طلابها — `downloadSectionStudents`.
Future<void> downloadSectionStudents(BuildContext context, AppStore store, Classroom room, List<Student> students) async {
  final sheet = sectionStudentsSheet(room, students, studentExportContext(store));
  final bytes = styledXlsx([sheet], school: store.institutionName, logo: store.institutionLogo);
  await DocExport.download(context, bytes, '${room.name}.xlsx', mime: _xlsxMime);
}

/// ملف المدرسة كلها: ورقة لكل شعبة من العام المعروض — `downloadSchoolStudents`.
Future<void> downloadSchoolStudents(BuildContext context, AppStore store) async {
  final sheets = schoolStudentSheets(store.studentsInViewedYear, store.roomsInViewedYear, store.studentsOf, studentExportContext(store));
  final bytes = styledXlsx(sheets, school: store.institutionName, logo: store.institutionLogo);
  final school = store.institutionName.trim().isEmpty ? 'المدرسة' : store.institutionName.trim();
  await DocExport.download(context, bytes, 'طلاب_$school.xlsx', mime: _xlsxMime);
}
