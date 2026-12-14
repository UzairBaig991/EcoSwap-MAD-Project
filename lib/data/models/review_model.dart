import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

class ReviewModel {
  final String id;
  final String listingId;
  final String listingTitle;
  final String fromUserId;
  final String fromUserName;
  final String toUserId;
  final int rating;
  final String comment;
  final DateTime createdAt;

  const ReviewModel({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.fromUserId,
    required this.fromUserName,
    required this.toUserId,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory ReviewModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return ReviewModel(
      id: doc.id,
      listingId: readString(d['listingId']),
      listingTitle: readString(d['listingTitle']),
      fromUserId: readString(d['fromUserId']),
      fromUserName: readString(d['fromUserName'], 'EcoSwapper'),
      toUserId: readString(d['toUserId']),
      rating: readDouble(d['rating'], 5).round().clamp(1, 5),
      comment: readString(d['comment']),
      createdAt: readDate(d['createdAt']),
    );
  }

  /// Deterministic id: one review per reviewer per listing.
  static String idFor(String listingId, String fromUserId) => '${listingId}_$fromUserId';
}
