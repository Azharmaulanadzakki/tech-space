import 'package:equatable/equatable.dart';

import '../../core/l10n/l10n.dart';
import 'course.dart';
import 'course_progress.dart';
import 'progress_weights.dart';

enum CourseStatus { notStarted, inProgress, completed }

/// Syarat yang belum terpenuhi untuk membuka post-test.
enum PostTestLock { none, preTest, materials, game }

extension PostTestLockX on PostTestLock {
  String get message {
    switch (this) {
      case PostTestLock.none:
        return '';
      case PostTestLock.preTest:
        return L10n.t('Kerjakan pre-test dulu');
      case PostTestLock.materials:
        return L10n.t('Selesaikan semua materi dulu');
      case PostTestLock.game:
        return L10n.t('Selesaikan simulasi 3D dulu');
    }
  }
}

/// Gabungan course + jumlah materi + progress siswa + bobot yang berlaku.
class CourseItem extends Equatable {
  const CourseItem({
    required this.course,
    required this.materialCount,
    this.progress,
    this.weights = ProgressWeights.defaults,
  });

  final Course course;
  final int materialCount;
  final CourseProgress? progress;

  /// Bobot yang berlaku untuk course ini (khusus course atau bawaan).
  final ProgressWeights weights;

  int get percentage =>
      (progress?.progressPercentage ?? 0).clamp(0, 100).round();

  int get materialsDone => progress?.materialProgress ?? 0;

  CourseStatus get status {
    final p = progress;
    if (p == null) return CourseStatus.notStarted;
    if (p.isCompleted) return CourseStatus.completed;
    if (p.isStarted) return CourseStatus.inProgress;
    return CourseStatus.notStarted;
  }

  /// Post-test tidak mewajibkan siswa mengerjakan pre-test.
  ///
  /// Syarat yang masih berlaku:
  /// 1. Semua materi selesai jika bobot materi lebih dari 0.
  /// 2. Simulasi game selesai jika course memiliki game
  ///    dan bobot game lebih dari 0.
  ///
  /// Pre-test bersifat opsional dan tidak mengunci post-test.
  PostTestLock get postTestLock {
    final materialsRequired = weights.materials > 0 && materialCount > 0;

    if (materialsRequired && materialsDone < materialCount) {
      return PostTestLock.materials;
    }

    final gameRequired = course.hasGame && weights.game > 0;

    if (gameRequired && !(progress?.gameCompleted ?? false)) {
      return PostTestLock.game;
    }

    return PostTestLock.none;
  }

  @override
  List<Object?> get props => [course, materialCount, progress, weights];
}
