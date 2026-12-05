import '../../../core/errors/failures.dart';
import '../../../core/l10n/l10n.dart';
import '../../entities/course_review.dart';
import '../../repositories/course_review_repository.dart';

class GetCourseReviewsUseCase {
  const GetCourseReviewsUseCase(this._repo);

  final CourseReviewRepository _repo;

  Future<List<CourseReview>> call(String courseId) =>
      _repo.getReviews(courseId);
}

class SaveCourseReviewUseCase {
  const SaveCourseReviewUseCase(this._repo);

  final CourseReviewRepository _repo;

  Future<void> call(CourseReview review) async {
    if (review.rating < 1 || review.rating > 5) {
      throw Failure(L10n.t('Rating harus 1 sampai 5.'));
    }
    final comment = review.comment.trim();
    if (comment.length > 500) {
      throw Failure(
        L10n.t('Komentar terlalu panjang (maksimal 500 karakter).'),
      );
    }
    if (review.userName.trim().isEmpty) {
      throw Failure(L10n.t('Nama pengguna tidak ditemukan.'));
    }

    await _repo.saveReview(
      CourseReview(
        id: review.id,
        courseId: review.courseId,
        userId: review.userId,
        userName: review.userName.trim(),
        rating: review.rating,
        comment: comment,
        userPhotoUrl: review.userPhotoUrl,
        createdAt: review.createdAt,
        updatedAt: review.updatedAt,
      ),
    );
  }
}
