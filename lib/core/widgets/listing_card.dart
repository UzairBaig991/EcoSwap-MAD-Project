import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/listing_model.dart';
import '../../data/providers.dart';
import '../constants/app_constants.dart';
import '../utils/formatters.dart';
import '../utils/ui_helpers.dart';
import 'app_image.dart';
import 'badges.dart';

class ListingCard extends ConsumerWidget {
  final ListingModel listing;
  final bool showFavorite;

  const ListingCard({super.key, required this.listing, this.showFavorite = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isMine = ref.watch(currentUidProvider) == listing.ownerId;
    final category = AppConstants.categoryOf(listing.category);

    return GestureDetector(
      onTap: () => context.push('/listing/${listing.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImage(listing.coverImage, cacheWidth: 500, placeholderIcon: category.icon),
                  if (listing.isCompleted || listing.isReserved)
                    Container(color: Colors.black.withValues(alpha: 0.25)),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: TypeBadge(type: listing.type, price: listing.price),
                  ),
                  Positioned(left: 8, bottom: 8, child: StatusBadge(status: listing.status)),
                  if (showFavorite && !isMine)
                    Positioned(right: 6, top: 6, child: FavoriteButton(listing: listing, compact: true)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            listing.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Icon(Icons.place_outlined, size: 13, color: scheme.onSurfaceVariant),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  [
                    if (listing.address.isNotEmpty) listing.address,
                    Fmt.timeAgo(listing.createdAt),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class FavoriteButton extends ConsumerWidget {
  final ListingModel listing;
  final bool compact;

  const FavoriteButton({super.key, required this.listing, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = ref.watch(isFavoriteProvider(listing.id));

    Future<void> toggle() async {
      final uid = ref.read(currentUidProvider);
      if (uid == null) return;
      try {
        await ref.read(favoritesRepositoryProvider).setFavorite(uid, listing.id, !isFav);
        if (context.mounted && !isFav) showSnack(context, 'Saved to your favourites');
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    final icon = AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
      child: Icon(
        isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        key: ValueKey(isFav),
        color: isFav ? const Color(0xFFE84D5B) : (compact ? Colors.black87 : null),
        size: compact ? 19 : 24,
      ),
    );

    if (!compact) {
      return IconButton(onPressed: toggle, icon: icon, tooltip: isFav ? 'Remove from saved' : 'Save');
    }
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: toggle,
        child: Padding(padding: const EdgeInsets.all(7), child: icon),
      ),
    );
  }
}
