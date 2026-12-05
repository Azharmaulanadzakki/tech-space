import '../../entities/admin_entities.dart';
import '../../entities/course_item.dart';

class GradeExportRow {
  const GradeExportRow({
    required this.courseTitle,
    required this.studentName,
    required this.email,
    required this.progressPercent,
    required this.status,
    this.preTest,
    this.postTest,
    this.gameScore,
  });

  final String courseTitle;
  final String studentName;
  final String email;
  final int progressPercent;
  final String status;
  final double? preTest;
  final double? postTest;
  final double? gameScore;
}

class GradeExportData {
  const GradeExportData({
    required this.title,
    required this.fileNameBase,
    required this.rows,
    required this.generatedAt,
  });

  final String title;
  final String fileNameBase;
  final List<GradeExportRow> rows;
  final DateTime generatedAt;
}

/// Menyusun baris nilai dari data kelas yang sudah dimuat.
/// Tidak melakukan query tambahan.
class BuildGradeExportUseCase {
  const BuildGradeExportUseCase();

  GradeExportData call(
    ClassOverview overview, {
    String? courseId,
    String? courseTitle,
  }) {
    final rows = <GradeExportRow>[];
    for (final student in overview.students) {
      for (final item in student.overview.items) {
        if (courseId != null && item.course.id != courseId) continue;
        rows.add(
          GradeExportRow(
            courseTitle: item.course.title,
            studentName: student.user.name,
            email: student.user.email,
            progressPercent: item.percentage,
            status: _statusLabel(item.status),
            preTest: item.progress?.preTestScore,
            postTest: item.progress?.postTestScore,
            gameScore: item.progress?.gameScore,
          ),
        );
      }
    }

    rows.sort((a, b) {
      final byCourse = a.courseTitle.toLowerCase().compareTo(
        b.courseTitle.toLowerCase(),
      );
      if (byCourse != 0) return byCourse;
      return a.studentName.toLowerCase().compareTo(b.studentName.toLowerCase());
    });

    final title = courseId == null
        ? 'Rekap Nilai Semua Course'
        : 'Nilai ${courseTitle ?? 'Course'}';
    final base = courseId == null
        ? 'nilai_semua_course'
        : 'nilai_${_slug(courseTitle ?? 'course')}';
    final now = DateTime.now();

    return GradeExportData(
      title: title,
      fileNameBase: '${base}_${_dateStamp(now)}',
      rows: rows,
      generatedAt: now,
    );
  }

  static String _statusLabel(CourseStatus status) {
    switch (status) {
      case CourseStatus.notStarted:
        return 'Belum mulai';
      case CourseStatus.inProgress:
        return 'Berjalan';
      case CourseStatus.completed:
        return 'Selesai';
    }
  }

  static String _slug(String value) {
    final lower = value.toLowerCase();
    final cleaned = lower
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    if (cleaned.isEmpty) return 'course';
    return cleaned.length > 40 ? cleaned.substring(0, 40) : cleaned;
  }

  static String _dateStamp(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}
