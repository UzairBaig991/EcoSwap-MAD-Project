import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF1B7A5A);
  static const Color primaryDark = Color(0xFF0F5A41);
  static const Color primaryLight = Color(0xFF4CC495);
  static const Color primarySoft = Color(0xFFE3F3EC);

  static const Color accent = Color(0xFFF2A541);

  // Listing types
  static const Color free = Color(0xFF1B7A5A);
  static const Color swap = Color(0xFF3A6FD8);
  static const Color sell = Color(0xFFDB7E14);

  // Feedback
  static const Color success = Color(0xFF1E9E63);
  static const Color warning = Color(0xFFE5A100);
  static const Color error = Color(0xFFD64545);

  // Light neutrals
  static const Color backgroundLight = Color(0xFFF5F7F4);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceAltLight = Color(0xFFEEF2EE);
  static const Color textLight = Color(0xFF16201B);
  static const Color textMutedLight = Color(0xFF66736B);
  static const Color borderLight = Color(0xFFE1E7E2);

  // Dark neutrals
  static const Color backgroundDark = Color(0xFF0E1311);
  static const Color surfaceDark = Color(0xFF161C19);
  static const Color surfaceAltDark = Color(0xFF1F2723);
  static const Color textDark = Color(0xFFE7ECE9);
  static const Color textMutedDark = Color(0xFF9AA69F);
  static const Color borderDark = Color(0xFF2A332E);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF0F5A41), Color(0xFF1B7A5A), Color(0xFF34A77A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static Color forType(String type) {
    switch (type) {
      case 'Swap':
        return swap;
      case 'Paid':
        return sell;
      default:
        return free;
    }
  }
}
