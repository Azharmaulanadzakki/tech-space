import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/core/export/grade_export_files.dart';
import 'package:smk_tkj_lms/domain/usecases/admin/export_grades_usecase.dart';

void main() {
  final data = GradeExportData(
    title: 'Rekap Nilai Semua Course',
    fileNameBase: 'nilai_semua_course_2026-12-06',
    generatedAt: DateTime(2026, 12, 6, 10, 30),
    rows: const [
      GradeExportRow(
        courseTitle: 'Dasar IoT',
        studentName: 'Ahmad',
        email: 'ahmad@example.com',
        progressPercent: 80,
        status: 'Berjalan',
        preTest: 60,
        postTest: 85,
        gameScore: 90,
      ),
    ],
  );

  test('Excel export menghasilkan file xlsx yang bisa dibaca', () {
    final bytes = buildGradeExcel(data);

    expect(bytes.take(2).toList(), [0x50, 0x4B]);

    final archive = ZipDecoder().decodeBytes(bytes);
    final names = archive.files.map((file) => file.name).toSet();
    expect(names, contains('[Content_Types].xml'));
    expect(names, contains('xl/workbook.xml'));
    expect(names, contains('xl/worksheets/sheet1.xml'));

    final sheetFile = archive.files.firstWhere(
      (file) => file.name == 'xl/worksheets/sheet1.xml',
    );
    final sheet = utf8.decode(sheetFile.content);
    expect(sheet, contains('Dasar IoT'));
    expect(sheet, contains('Ahmad'));
    expect(sheet, contains('85'));
  });

  test('PDF export menghasilkan header PDF', () async {
    final bytes = await buildGradePdf(data);
    expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
  });
}
