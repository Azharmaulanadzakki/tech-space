import '../../entities/course.dart';
import '../../entities/course_item.dart';
import '../../entities/course_progress.dart';
import '../../entities/progress_weights.dart';
import '../../repositories/course_repository.dart';
import '../../repositories/progress_repository.dart';
import '../../repositories/settings_repository.dart';
import '../progress/progress_calculator.dart';

/// Semua course + jumlah materi + progress siswa.
/// Persentase dihitung ulang dengan bobot yang berlaku untuk tiap course
/// (bobot khusus course, atau bobot bawaan jika tidak ada).
class GetCourseItemsUseCase {
  const GetCourseItemsUseCase(
    this._courses,
    this._progress,
    this._settings, [
    this._calculator = const ProgressCalculator(),
  ]);

  final CourseRepository _courses;
  final ProgressRepository _progress;
  final SettingsRepository _settings;
  final ProgressCalculator _calculator;

  Future<List<CourseItem>> call(String userId) async {
    final courses = await _courses.getPublishedCourses();
    final counts = await _courses.getPublishedMaterialCounts();
    final progress = await _progress.getUserProgress(userId);
    final fallback = await _settings.getProgressWeights();

    return [
      for (final c in courses)
        _build(c, counts[c.id] ?? 0, progress[c.id], c.weights ?? fallback),
    ];
  }

  CourseItem _build(
    Course course,
    int materialCount,
    CourseProgress? raw,
    ProgressWeights weights,
  ) {
    return CourseItem(
      course: course,
      materialCount: materialCount,
      weights: weights,
      progress: raw == null
          ? null
          : _calculator.withPercentage(
              progress: raw,
              totalMaterials: materialCount,
              hasGame: course.hasGame,
              weights: weights,
            ),
    );
  }
}
