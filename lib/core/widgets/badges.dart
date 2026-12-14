import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';

/// "Free", "Swap" or the price of a listing.
class TypeBadge extends StatelessWidget {
  final String type;
  final double? price;
  final bool large;

  const TypeBadge({super.key, required this.type, this.price, this.large = false});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forType(type);
    final label = type == AppConstants.typePaid && price != null
        ? Fmt.price(price)
        : AppConstants.typeLabel(type);
    final icon = switch (type) {
      AppConstants.typeSwap => Icons.swap_horiz_rounded,
      AppConstants.typePaid => Icons.sell_rounded,
      _ => Icons.volunteer_activism_rounded,
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: large ? 12 : 8, vertical: large ? 6 : 4),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(large ? 10 : 8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: large ? 16 : 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: large ? 14 : 11.5),
          ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    if (status == AppConstants.statusActive) return const SizedBox.shrink();
    final (color, label) = switch (status) {
      AppConstants.statusReserved => (AppColors.warning, 'Reserved'),
      AppConstants.statusCompleted => (AppColors.swap, 'Swapped'),
      _ => (Colors.grey, status),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Small pill with an icon used for metadata (category, condition, ...).
class InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const InfoPill({super.key, required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: (color ?? scheme.onSurfaceVariant).withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: c),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
