import 'package:cloud_firestore/cloud_firestore.dart';

/// Saved items live at `favorites/{uid}/listings/{listingId}`.
class FavoritesRepository {
  final FirebaseFirestore _db;

  FavoritesRepository(this._db);

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('favorites').doc(uid).collection('listings');

  /// Saved listing ids, newest first.
  Stream<List<String>> watchFavoriteIds(String uid) {
    return _col(uid).snapshots().map((s) {
      final docs = s.docs.toList()
        ..sort((a, b) {
          final ta = a.data()['addedAt'];
          final tb = b.data()['addedAt'];
          if (ta is Timestamp && tb is Timestamp) return tb.compareTo(ta);
          return 0;
        });
      return docs.map((d) => d.id).toList();
    });
  }

  Future<void> setFavorite(String uid, String listingId, bool favorite) async {
    final batch = _db.batch();
    final listingRef = _db.collection('listings').doc(listingId);
    if (favorite) {
      batch.set(_col(uid).doc(listingId), {'addedAt': FieldValue.serverTimestamp()});
      batch.update(listingRef, {'favoriteCount': FieldValue.increment(1)});
    } else {
      batch.delete(_col(uid).doc(listingId));
      batch.update(listingRef, {'favoriteCount': FieldValue.increment(-1)});
    }
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      // The listing document is gone entirely: still let the user unsave it.
      if (!favorite && e.code == 'not-found') {
        await _col(uid).doc(listingId).delete();
        return;
      }
      rethrow;
    }
  }
}
