import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/app_exception.dart';
import '../../core/utils/image_utils.dart';
import '../models/listing_model.dart';

class ListingRepository {
  final FirebaseFirestore _db;

  ListingRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _listings => _db.collection('listings');

  /// Latest listings for the marketplace feed. Filtering happens on the
  /// client so the query needs no composite index.
  Stream<List<ListingModel>> watchFeed({int limit = 150}) {
    return _listings
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs.map(ListingModel.fromDoc).where((l) => l.isActive || l.isReserved).toList());
  }

  Stream<ListingModel?> watchListing(String id) {
    return _listings.doc(id).snapshots().map((s) {
      if (!s.exists) return null;
      final listing = ListingModel.fromDoc(s);
      return listing.isVisible ? listing : null;
    });
  }

  Stream<List<ListingModel>> watchUserListings(String uid) {
    return _listings.where('ownerId', isEqualTo: uid).snapshots().map((s) {
      final items = s.docs.map(ListingModel.fromDoc).where((l) => l.isVisible).toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    });
  }

  Future<String> createListing(ListingModel listing, List<Uint8List> newPhotos) async {
    final images = newPhotos.map(ImageUtils.toDataUrl).toList();
    final data = listing.copyWith(images: images).toNewDocument();
    _checkSize(data);

    final ref = _listings.doc();
    final batch = _db.batch()
      ..set(ref, data)
      ..update(_db.collection('users').doc(listing.ownerId), {
        'ecoScore': FieldValue.increment(AppConstants.pointsPerListingCreated),
      });
    await batch.commit();
    return ref.id;
  }

  Future<void> updateListing(
    ListingModel listing, {
    required List<String> keptImages,
    required List<Uint8List> newPhotos,
  }) async {
    final images = [...keptImages, ...newPhotos.map(ImageUtils.toDataUrl)];
    final data = listing.copyWith(images: images).toEditableMap();
    _checkSize(data);
    await _listings.doc(listing.id).update(data);
  }

  Future<void> setStatus(String id, String status) {
    return _listings.doc(id).update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> deleteListing(String id) => setStatus(id, AppConstants.statusDeleted);

  /// Marks the listing as swapped/given away and rewards both people.
  Future<void> completeListing(ListingModel listing, {String? receiverId}) {
    final co2 = listing.carbonSavedEstimate > 0
        ? listing.carbonSavedEstimate
        : AppConstants.co2For(listing.category);

    final reward = {
      'ecoScore': FieldValue.increment(AppConstants.pointsPerSwapCompleted),
      'totalCo2Saved': FieldValue.increment(co2),
      'swapsCompleted': FieldValue.increment(1),
    };

    final batch = _db.batch()
      ..update(_listings.doc(listing.id), {
        'status': AppConstants.statusCompleted,
        'claimedByUserId': receiverId,
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..update(_db.collection('users').doc(listing.ownerId), reward);

    if (receiverId != null && receiverId != listing.ownerId) {
      batch.update(_db.collection('users').doc(receiverId), reward);
    }
    return batch.commit();
  }

  Future<void> incrementViews(String id) {
    return _listings.doc(id).update({'viewCount': FieldValue.increment(1)});
  }

  void _checkSize(Map<String, dynamic> data) {
    final images = (data['images'] as List).cast<String>();
    final bytes =
        images.fold<int>(0, (total, s) => total + s.length) +
        utf8.encode('${data['title']}${data['description']}').length;
    if (bytes > 950 * 1024) {
      throw const AppException('The photos are too large. Please remove one or two photos and try again.');
    }
  }
}
