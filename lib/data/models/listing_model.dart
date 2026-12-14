import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import 'model_utils.dart';

class ListingModel {
  final String id;
  final String ownerId;
  final String ownerName;
  final String? ownerPhotoUrl;
  final String title;
  final String description;
  final String category;
  final String condition;
  final String type; // Free | Swap | Paid
  final double? price;
  final String swapFor;
  final List<String> images;
  final String address;
  final String status; // Active | Reserved | Completed | Deleted
  final String? claimedByUserId;
  final double carbonSavedEstimate;
  final int viewCount;
  final int favoriteCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ListingModel({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    this.ownerPhotoUrl,
    required this.title,
    required this.description,
    required this.category,
    required this.condition,
    required this.type,
    this.price,
    this.swapFor = '',
    this.images = const [],
    this.address = '',
    this.status = AppConstants.statusActive,
    this.claimedByUserId,
    this.carbonSavedEstimate = 0,
    this.viewCount = 0,
    this.favoriteCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ListingModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final location = readMap(d['location']);
    final rawImages = d['images'];

    return ListingModel(
      id: doc.id,
      ownerId: readString(d['ownerId']),
      ownerName: readString(d['ownerName'], 'EcoSwapper'),
      ownerPhotoUrl: readNullableString(d['ownerPhotoUrl']),
      title: readString(d['title'], 'Untitled item'),
      description: readString(d['description']),
      category: readString(d['category'], 'Other'),
      condition: readString(d['condition'], 'Good'),
      type: readString(d['type'], AppConstants.typeFree),
      price: d['price'] is num ? (d['price'] as num).toDouble() : null,
      swapFor: readString(d['swapFor']),
      images: rawImages is List ? rawImages.whereType<String>().toList() : const [],
      address: readString(d['address'], readString(location['address'])),
      status: AppConstants.normalizeStatus(readString(d['status'], AppConstants.statusActive)),
      claimedByUserId: readNullableString(d['claimedByUserId']),
      carbonSavedEstimate: readDouble(d['carbonSavedEstimate']),
      viewCount: readInt(d['viewCount']),
      favoriteCount: readInt(d['favoriteCount']),
      createdAt: readDate(d['createdAt']),
      updatedAt: readDate(d['updatedAt']),
    );
  }

  /// Fields the owner may edit. Counters and status are managed separately.
  Map<String, dynamic> toEditableMap() => {
    'title': title,
    'description': description,
    'category': category,
    'condition': condition,
    'type': type,
    'price': type == AppConstants.typePaid ? price : null,
    'swapFor': type == AppConstants.typeSwap ? swapFor : '',
    'images': images,
    'address': address,
    // Kept for compatibility with documents written by older app versions.
    'location': {'address': address},
    'carbonSavedEstimate': AppConstants.co2For(category),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  Map<String, dynamic> toNewDocument() => {
    ...toEditableMap(),
    'ownerId': ownerId,
    'ownerName': ownerName,
    'ownerPhotoUrl': ownerPhotoUrl,
    'status': AppConstants.statusActive,
    'claimedByUserId': null,
    'viewCount': 0,
    'favoriteCount': 0,
    'createdAt': FieldValue.serverTimestamp(),
  };

  bool get isActive => status == AppConstants.statusActive;
  bool get isReserved => status == AppConstants.statusReserved;
  bool get isCompleted => status == AppConstants.statusCompleted;
  bool get isVisible => status != AppConstants.statusDeleted;

  String? get coverImage => images.isEmpty ? null : images.first;

  /// Estimated kg of CO₂ saved by reusing this item.
  double get impactKg => carbonSavedEstimate > 0 ? carbonSavedEstimate : AppConstants.co2For(category);

  ListingModel copyWith({
    String? title,
    String? description,
    String? category,
    String? condition,
    String? type,
    double? price,
    String? swapFor,
    List<String>? images,
    String? address,
  }) {
    return ListingModel(
      id: id,
      ownerId: ownerId,
      ownerName: ownerName,
      ownerPhotoUrl: ownerPhotoUrl,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      condition: condition ?? this.condition,
      type: type ?? this.type,
      price: price ?? this.price,
      swapFor: swapFor ?? this.swapFor,
      images: images ?? this.images,
      address: address ?? this.address,
      status: status,
      claimedByUserId: claimedByUserId,
      carbonSavedEstimate: carbonSavedEstimate,
      viewCount: viewCount,
      favoriteCount: favoriteCount,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
