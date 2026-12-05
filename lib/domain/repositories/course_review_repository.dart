import '../entities/course_review.dart';

abstract class CourseReviewRepository {
  Future<List<CourseReview>> getReviews(String courseId);

  /// Membuat atau memperbarui ulasan milik pengguna.
  Future<void> saveReview(CourseReview review);
}
