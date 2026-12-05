import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/course_review.dart';

class CourseReviewModel extends CourseReview {
  const CourseReviewModel({
    required super.id,
    required super.courseId,
    required super.userId,
    required super.userName,
    required super.rating,
    super.comment,
    super.userPhotoUrl,
    super.createdAt,
    super.updatedAt,
  });

  factory CourseReviewModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? <String, dynamic>{};
    return CourseReviewModel(
      id: doc.id,
      courseId: (d['courseId'] as String?) ?? '',
      userId: (d['userId'] as String?) ?? '',
      userName: (d['userName'] as String?) ?? '',
      rating: (d['rating'] as num?)?.toInt() ?? 0,
      comment: (d['comment'] as String?) ?? '',
      userPhotoUrl: d['userPhotoUrl'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
