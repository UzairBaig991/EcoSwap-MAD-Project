import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

class UserRepository {
  final FirebaseFirestore _db;

  UserRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');

  Stream<UserModel?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((s) => s.exists ? UserModel.fromDoc(s) : null);
  }

  Stream<List<UserModel>> watchLeaderboard({int limit = 25}) {
    return _users
        .orderBy('ecoScore', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs.map(UserModel.fromDoc).toList());
  }

  /// Updates the editable profile fields and keeps the owner name/photo shown
  /// on the user's listings in sync.
  Future<void> updateProfile({
    required String uid,
    required String displayName,
    required String bio,
    required String city,
    String? photoUrl,
    bool photoChanged = false,
  }) async {
    final batch = _db.batch();
    batch.update(_users.doc(uid), {
      'displayName': displayName,
      'bio': bio,
      'city': city,
      'location.city': city,
      if (photoChanged) 'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final listings = await _db.collection('listings').where('ownerId', isEqualTo: uid).get();
    for (final doc in listings.docs) {
      batch.update(doc.reference, {
        'ownerName': displayName,
        // Only short URLs are copied onto listings; inline photos stay on the profile.
        if (photoChanged)
          'ownerPhotoUrl': (photoUrl != null && photoUrl.startsWith('http')) ? photoUrl : null,
      });
    }
    await batch.commit();
  }
}
