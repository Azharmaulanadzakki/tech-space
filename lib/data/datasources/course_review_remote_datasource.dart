import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_paths.dart';
import '../../domain/entities/course_review.dart';
import '../models/course_review_model.dart';

class CourseReviewRemoteDataSource {
  CourseReviewRemoteDataSource(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(FirestorePaths.courseReviews);

  Future<List<CourseReviewModel>> getReviews(String courseId) async {
    final snap = await _col.where('courseId', isEqualTo: courseId).get();
    final list = snap.docs.map(CourseReviewModel.fromFirestore).toList();
    list.sort((a, b) {
      final left = b.updatedAt ?? b.createdAt;
      final right = a.updatedAt ?? a.createdAt;
      if (left == null && right == null) return 0;
      if (left == null) return 1;
      if (right == null) return -1;
      return left.compareTo(right);
    });
    return list;
  }

  Future<void> save(CourseReview review) async {
    final ref = _col.doc('${review.userId}_${review.courseId}');
    final existing = await ref.get();
    await ref.set({
      'courseId': review.courseId,
      'userId': review.userId,
      'userName': review.userName,
      'userPhotoUrl': review.userPhotoUrl,
      'rating': review.rating,
      'comment': review.comment.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
