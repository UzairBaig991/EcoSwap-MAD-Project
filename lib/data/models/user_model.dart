import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final String bio;
  final String city;
  final int ecoScore;
  final double totalCo2Saved;
  final int swapsCompleted;
  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.bio = '',
    this.city = '',
    this.ecoScore = 0,
    this.totalCo2Saved = 0,
    this.swapsCompleted = 0,
    required this.createdAt,
  });

  factory UserModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final location = readMap(d['location']);
    var city = readString(d['city'], readString(location['city']));
    if (city == 'Unknown') city = '';

    return UserModel(
      uid: doc.id,
      email: readString(d['email']),
      displayName: readString(d['displayName'], 'EcoSwapper'),
      photoUrl: readNullableString(d['photoUrl']),
      bio: readString(d['bio']),
      city: city,
      ecoScore: readInt(d['ecoScore']),
      totalCo2Saved: readDouble(d['totalCo2Saved']),
      swapsCompleted: readInt(d['swapsCompleted']),
      createdAt: readDate(d['createdAt']),
    );
  }

  /// Full document written when the profile is first created.
  Map<String, dynamic> toNewDocument() => {
    'uid': uid,
    'email': email,
    'displayName': displayName,
    'photoUrl': photoUrl,
    'bio': bio,
    'city': city,
    'ecoScore': ecoScore,
    'totalCo2Saved': totalCo2Saved,
    'swapsCompleted': swapsCompleted,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  String get firstName => displayName.trim().split(' ').first;
}
