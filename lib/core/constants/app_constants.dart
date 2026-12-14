import 'package:material_ui/material_ui.dart';

class AppConstants {
  AppConstants._();

  static const String appName = 'EcoSwap';
  static const String appTagline = 'Give, swap & reuse with your neighbours';
  static const String appVersion = '2.0.0';

  // Gamification
  static const int pointsPerListingCreated = 10;
  static const int pointsPerSwapCompleted = 50;
  static const int pointsPerReviewGiven = 5;

  // Listing photos
  static const int maxListingImages = 4;

  // Listing types (stored values). "Paid" is kept for compatibility with
  // existing documents and is shown to users as "Sell".
  static const String typeFree = 'Free';
  static const String typeSwap = 'Swap';
  static const String typePaid = 'Paid';
  static const List<String> listingTypes = [typeFree, typeSwap, typePaid];

  static String typeLabel(String type) => type == typePaid ? 'Sell' : type;

  // Listing statuses
  static const String statusActive = 'Active';
  static const String statusReserved = 'Reserved';
  static const String statusCompleted = 'Completed';
  static const String statusDeleted = 'Deleted';

  /// Older versions of the app used "Claimed" for reserved items.
  static String normalizeStatus(String status) => status == 'Claimed' ? statusReserved : status;

  static const List<String> conditions = ['New', 'Like New', 'Good', 'Fair'];

  static const List<ListingCategory> categories = [
    ListingCategory('Electronics', Icons.devices_other_rounded, 25),
    ListingCategory('Clothing', Icons.checkroom_rounded, 8),
    ListingCategory('Furniture', Icons.chair_rounded, 45),
    ListingCategory('Books', Icons.menu_book_rounded, 3),
    ListingCategory('Home & Kitchen', Icons.blender_rounded, 12),
    ListingCategory('Sports', Icons.sports_basketball_rounded, 15),
    ListingCategory('Kids & Toys', Icons.toys_rounded, 6),
    ListingCategory('Plants', Icons.local_florist_rounded, 2),
    ListingCategory('Food', Icons.lunch_dining_rounded, 2.5),
    ListingCategory('Other', Icons.category_rounded, 10),
  ];

  static ListingCategory categoryOf(String name) {
    return categories.firstWhere((c) => c.name == name, orElse: () => categories.last);
  }

  /// Rough estimate of CO2 (kg) avoided by re-using an item of [category]
  /// instead of buying it new.
  static double co2For(String category) => categoryOf(category).co2Kg;
}

class ListingCategory {
  final String name;
  final IconData icon;
  final double co2Kg;

  const ListingCategory(this.name, this.icon, this.co2Kg);
}
