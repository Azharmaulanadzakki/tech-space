import 'package:equatable/equatable.dart';

/// Ulasan satu siswa untuk satu course.
class CourseReview extends Equatable {
  const CourseReview({
    required this.id,
    required this.courseId,
    required this.userId,
    required this.userName,
    required this.rating,
    this.comment = '',
    this.userPhotoUrl,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String courseId;
  final String userId;
  final String userName;

  /// 1 sampai 5.
  final int rating;
  final String comment;
  final String? userPhotoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasComment => comment.trim().isNotEmpty;

  @override
  List<Object?> get props => [
    id,
    courseId,
    userId,
    userName,
    rating,
    comment,
    userPhotoUrl,
    createdAt,
    updatedAt,
  ];
}
