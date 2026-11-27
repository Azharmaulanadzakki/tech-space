import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/domain/entities/course.dart';
import 'package:smk_tkj_lms/domain/entities/course_item.dart';
import 'package:smk_tkj_lms/domain/entities/course_progress.dart';
import 'package:smk_tkj_lms/domain/entities/progress_weights.dart';
import 'package:smk_tkj_lms/domain/usecases/progress/progress_calculator.dart';

Course course({bool hasGame = false}) => Course(
      id: 'c1',
      title: 'Course',
      description: '',
      thumbnailUrl: '',
      level: 'Dasar',
      duration: 30,
      order: 1,
      hasGame: hasGame,
    );

CourseItem item({
  required ProgressWeights weights,
  CourseProgress? progress,
  int materials = 2,
  bool hasGame = false,
}) =>
    CourseItem(
      course: course(hasGame: hasGame),
      materialCount: materials,
      progress: progress,
      weights: weights,
    );

void main() {
  const calc = ProgressCalculator();

  group('syarat membuka post-test mengikuti bobot', () {
    test('bobot bawaan: pre-test tidak mengunci post-test', () {
      final i = item(weights: ProgressWeights.defaults);
      expect(i.postTestLock, PostTestLock.materials);

      final materialsDone = item(
        weights: ProgressWeights.defaults,
        progress: const CourseProgress(courseId: 'c1', materialProgress: 2),
      );
      expect(materialsDone.postTestLock, PostTestLock.none);
    });

    test('pre-test berbobot 0: post-test tidak butuh pre-test', () {
      const w = ProgressWeights(preTest: 0, materials: 40, game: 30, postTest: 30);

      final noMaterials = item(weights: w);
      expect(noMaterials.postTestLock, PostTestLock.materials);

      final done = item(
        weights: w,
        progress: const CourseProgress(courseId: 'c1', materialProgress: 2),
      );
      expect(done.postTestLock, PostTestLock.none);
    });

    test('pre-test dan materi berbobot 0: post-test langsung terbuka', () {
      const w = ProgressWeights(preTest: 0, materials: 0, game: 0, postTest: 100);
      expect(item(weights: w).postTestLock, PostTestLock.none);
    });

    test('simulasi berbobot 0 tidak mengunci post-test, berbobot menguncinya', () {
      const done = CourseProgress(
        courseId: 'c1',
        preTestCompleted: true,
        materialProgress: 2,
      );

      final zeroGame = item(
        weights: const ProgressWeights(preTest: 10, materials: 40, game: 0, postTest: 50),
        progress: done,
        hasGame: true,
      );
      expect(zeroGame.postTestLock, PostTestLock.none);

      final withGame = item(
        weights: ProgressWeights.defaults,
        progress: done,
        hasGame: true,
      );
      expect(withGame.postTestLock, PostTestLock.game);
    });
  });

  group('progress dengan bobot khusus course', () {
    const postOnly = ProgressWeights(preTest: 0, materials: 40, game: 30, postTest: 30);

    test('hanya post-test: semua selesai tanpa pre-test mencapai 100', () {
      final withGame = calc.percentage(
        progress: const CourseProgress(
          courseId: 'c1',
          materialProgress: 2,
          gameCompleted: true,
          postTestCompleted: true,
        ),
        totalMaterials: 2,
        hasGame: true,
        weights: postOnly,
      );
      expect(withGame, closeTo(100, 1e-9));

      final noGame = calc.percentage(
        progress: const CourseProgress(
          courseId: 'c1',
          materialProgress: 2,
          postTestCompleted: true,
        ),
        totalMaterials: 2,
        hasGame: false,
        weights: postOnly,
      );
      expect(noGame, closeTo(100, 1e-9));
    });

    test('mengerjakan pre-test berbobot 0 tidak mengubah persentase', () {
      double pct(bool preDone) => calc.percentage(
            progress: CourseProgress(
              courseId: 'c1',
              preTestCompleted: preDone,
              materialProgress: 1,
            ),
            totalMaterials: 2,
            hasGame: false,
            weights: postOnly,
          );
      expect(pct(true), pct(false));
    });

    test('course dengan satu-satunya bobot di post-test', () {
      const w = ProgressWeights(preTest: 0, materials: 0, game: 0, postTest: 100);
      double pct(bool post) => calc.percentage(
            progress: CourseProgress(courseId: 'c1', postTestCompleted: post),
            totalMaterials: 0,
            hasGame: false,
            weights: w,
          );
      expect(pct(false), 0);
      expect(pct(true), 100);
    });

    test('course tanpa test: materi dan simulasi saja mencapai 100', () {
      const w = ProgressWeights(preTest: 0, materials: 60, game: 40, postTest: 0);
      final p = calc.percentage(
        progress: const CourseProgress(
          courseId: 'c1',
          materialProgress: 2,
          gameCompleted: true,
        ),
        totalMaterials: 2,
        hasGame: true,
        weights: w,
      );
      expect(p, closeTo(100, 1e-9));
    });
  });
}