import 'package:flutter/services.dart';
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
import 'pressable.dart';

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

    final semantic = [
      listing.title,
      listing.type == AppConstants.typePaid && listing.price != null
          ? Fmt.price(listing.price)
          : AppConstants.typeLabel(listing.type),
      if (!listing.isActive) listing.isReserved ? 'reserved' : 'swapped',
      if (listing.address.isNotEmpty) listing.address,
    ].join(', ');

    return Pressable(
      semanticLabel: semantic,
      onTap: () => context.push('/listing/${listing.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: theme.brightness == Brightness.dark ? 0.3 : 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppImage(listing.coverImage, cacheWidth: 500, placeholderIcon: category.icon),
                    // Soft gradient so the badges stay readable on bright photos.
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x33000000),
                            Color(0x00000000),
                            Color(0x00000000),
                            Color(0x40000000),
                          ],
                          stops: [0, 0.3, 0.7, 1],
                        ),
                      ),
                    ),
                    if (listing.isCompleted || listing.isReserved)
                      Container(color: Colors.black.withValues(alpha: 0.25)),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: TypeBadge(type: listing.type, price: listing.price),
                    ),
                    Positioned(left: 8, bottom: 8, child: StatusBadge(status: listing.status)),
                    if (listing.images.length > 1)
                      Positioned(right: 8, bottom: 8, child: _PhotoCount(count: listing.images.length)),
                    if (showFavorite && !isMine)
                      Positioned(right: 6, top: 6, child: FavoriteButton(listing: listing, compact: true)),
                  ],
                ),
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
          const SizedBox(height: 3),
          Row(
            children: [
              Icon(Icons.eco_rounded, size: 13, color: scheme.primary),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  'Saves ~${Fmt.co2(listing.impactKg)} CO₂',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoCount extends StatelessWidget {
  final int count;
  const _PhotoCount({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.photo_library_outlined, size: 12, color: Colors.white),
          const SizedBox(width: 3),
          Text(
            '$count',
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class FavoriteButton extends ConsumerWidget {
  /// Listings whose saved state is being written, to ignore rapid double taps
  /// that would otherwise count the same save twice.
  static final _pending = <String>{};

  final ListingModel listing;
  final bool compact;

  const FavoriteButton({super.key, required this.listing, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = ref.watch(isFavoriteProvider(listing.id));

    Future<void> toggle() async {
      final uid = ref.read(currentUidProvider);
      if (uid == null || !_pending.add(listing.id)) return;
      HapticFeedback.lightImpact();
      try {
        // Offline, the write is saved locally and synced later, so don't wait
        // for the server forever before allowing another tap.
        await ref
            .read(favoritesRepositoryProvider)
            .setFavorite(uid, listing.id, !isFav)
            .timeout(const Duration(seconds: 4), onTimeout: () {});
        if (context.mounted) {
          showSnack(
            context,
            isFav ? 'Removed from saved' : 'Saved to your favourites',
            icon: isFav ? Icons.heart_broken_rounded : Icons.favorite_rounded,
          );
        }
      } catch (e) {
        if (context.mounted) showError(context, e);
      } finally {
        _pending.remove(listing.id);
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
      child: Tooltip(
        message: isFav ? 'Remove from saved' : 'Save',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: toggle,
          child: Padding(padding: const EdgeInsets.all(7), child: icon),
        ),
      ),
    );
  }
}
