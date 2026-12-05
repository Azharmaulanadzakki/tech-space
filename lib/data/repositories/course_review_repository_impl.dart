import '../../core/errors/failure_guard.dart';
import '../../domain/entities/course_review.dart';
import '../../domain/repositories/course_review_repository.dart';
import '../datasources/course_review_remote_datasource.dart';

class CourseReviewRepositoryImpl implements CourseReviewRepository {
  CourseReviewRepositoryImpl(this._remote);

  final CourseReviewRemoteDataSource _remote;

  @override
  Future<List<CourseReview>> getReviews(String courseId) =>
      guardFirebase<List<CourseReview>>(() => _remote.getReviews(courseId));

  @override
  Future<void> saveReview(CourseReview review) =>
      guardFirebase<void>(() => _remote.save(review));
}
