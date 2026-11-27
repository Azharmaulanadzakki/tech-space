import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/domain/entities/course_progress.dart';
import 'package:smk_tkj_lms/domain/entities/progress_weights.dart';
import 'package:smk_tkj_lms/domain/usecases/progress/progress_calculator.dart';

void main() {
  const calc = ProgressCalculator();

  // Course A: ada pre-test, materi, simulasi. Post-test berbobot 0.
  const weights = ProgressWeights(preTest: 25, materials: 40, game: 35, postTest: 0);

  double pct({
    bool pre = false,
    int materials = 0,
    bool game = false,
    bool post = false,
  }) =>
      calc.percentage(
        progress: CourseProgress(
          courseId: 'a',
          preTestCompleted: pre,
          materialProgress: materials,
          gameCompleted: game,
          postTestCompleted: post,
        ),
        totalMaterials: 2,
        hasGame: true,
        weights: weights,
      );

  test('semua aktivitas berbobot selesai tanpa post-test mencapai 100', () {
    expect(pct(pre: true, materials: 2, game: true), closeTo(100, 1e-9));
  });

  test('simulasi belum selesai: berhenti di 65', () {
    expect(pct(pre: true, materials: 2), closeTo(65, 1e-9));
  });

  test('post-test berbobot 0 tidak mengubah persentase', () {
    expect(
      pct(pre: true, materials: 2, game: true, post: true),
      pct(pre: true, materials: 2, game: true),
    );
  });

  test('genapkan: bobot yang berlaku berjumlah tepat 100', () {
    final balanced = const ProgressWeights(
      preTest: 20,
      materials: 40,
      game: 30,
      postTest: 0,
    ).balanced(hasGame: true);
    expect(balanced.applicableTotal(hasGame: true), closeTo(100, 1e-9));
    expect(balanced.postTest, 0);
  });
}