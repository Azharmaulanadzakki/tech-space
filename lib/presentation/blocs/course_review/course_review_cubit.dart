import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/failures.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/entities/course_review.dart';
import '../../../domain/usecases/course_review/course_review_usecases.dart';

enum CourseReviewStatus { initial, loading, success, failure }

class CourseReviewState extends Equatable {
  const CourseReviewState({
    this.status = CourseReviewStatus.initial,
    this.reviews = const [],
    this.error,
    this.isSubmitting = false,
  });

  final CourseReviewStatus status;
  final List<CourseReview> reviews;
  final String? error;
  final bool isSubmitting;

  double? get averageRating {
    if (reviews.isEmpty) return null;
    final total = reviews.fold<int>(0, (sum, review) => sum + review.rating);
    return total / reviews.length;
  }

  CourseReview? reviewOf(String userId) {
    for (final review in reviews) {
      if (review.userId == userId) return review;
    }
    return null;
  }

  @override
  List<Object?> get props => [status, reviews, error, isSubmitting];
}

class CourseReviewCubit extends Cubit<CourseReviewState> {
  CourseReviewCubit(this._getReviews, this._saveReview)
    : super(const CourseReviewState());

  final GetCourseReviewsUseCase _getReviews;
  final SaveCourseReviewUseCase _saveReview;

  Future<void> load(String courseId) async {
    emit(
      CourseReviewState(
        status: CourseReviewStatus.loading,
        reviews: state.reviews,
        isSubmitting: state.isSubmitting,
      ),
    );
    try {
      final reviews = await _getReviews(courseId);
      if (isClosed) return;
      emit(
        CourseReviewState(status: CourseReviewStatus.success, reviews: reviews),
      );
    } on Failure catch (f) {
      if (isClosed) return;
      emit(
        CourseReviewState(
          status: CourseReviewStatus.failure,
          reviews: state.reviews,
          error: f.message,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        CourseReviewState(
          status: CourseReviewStatus.failure,
          reviews: state.reviews,
          error: L10n.t('Gagal memuat ulasan. Coba lagi.'),
        ),
      );
    }
  }

  Future<bool> submit(CourseReview review) async {
    if (state.isSubmitting) return false;
    emit(
      CourseReviewState(
        status: state.status,
        reviews: state.reviews,
        isSubmitting: true,
      ),
    );
    try {
      await _saveReview(review);
      final reviews = await _getReviews(review.courseId);
      if (isClosed) return true;
      emit(
        CourseReviewState(status: CourseReviewStatus.success, reviews: reviews),
      );
      return true;
    } on Failure catch (f) {
      if (isClosed) return false;
      emit(
        CourseReviewState(
          status: CourseReviewStatus.success,
          reviews: state.reviews,
          error: f.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) return false;
      emit(
        CourseReviewState(
          status: CourseReviewStatus.success,
          reviews: state.reviews,
          error: L10n.t('Gagal menyimpan ulasan. Coba lagi.'),
        ),
      );
      return false;
    }
  }
}
