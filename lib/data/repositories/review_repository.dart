import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../models/review_model.dart';

class ReviewRepository {
  final FirebaseFirestore _db;

  ReviewRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _reviews => _db.collection('reviews');

  Stream<List<ReviewModel>> watchReviewsFor(String uid) {
    return _reviews.where('toUserId', isEqualTo: uid).snapshots().map((s) {
      final list = s.docs.map(ReviewModel.fromDoc).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<bool> watchHasReviewed(String listingId, String fromUid) {
    return _reviews.doc(ReviewModel.idFor(listingId, fromUid)).snapshots().map((s) => s.exists);
  }

  Future<void> submitReview({
    required String listingId,
    required String listingTitle,
    required String fromUserId,
    required String fromUserName,
    required String toUserId,
    required int rating,
    required String comment,
  }) {
    final batch = _db.batch()
      ..set(_reviews.doc(ReviewModel.idFor(listingId, fromUserId)), {
        'listingId': listingId,
        'listingTitle': listingTitle,
        'fromUserId': fromUserId,
        'fromUserName': fromUserName,
        'toUserId': toUserId,
        'rating': rating,
        'comment': comment,
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..update(_db.collection('users').doc(fromUserId), {
        'ecoScore': FieldValue.increment(AppConstants.pointsPerReviewGiven),
      });
    return batch.commit();
  }
}
