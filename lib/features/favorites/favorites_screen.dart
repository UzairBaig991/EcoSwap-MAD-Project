import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/widgets/listing_card.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/state_views.dart';
import '../../data/providers.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(favoriteIdsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(switch (ids.value?.length) {
          null || 0 => 'Saved items',
          final n => 'Saved items · $n',
        }),
      ),
      body: ids.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(favoriteIdsProvider)),
        data: (ids) {
          if (ids.isEmpty) {
            return EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'No saved items yet',
              message: 'Tap the heart on any item to keep it here for later.',
              actionLabel: 'Explore items',
              onAction: () => context.go('/'),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            gridDelegate: listingGridDelegate,
            itemCount: ids.length,
            itemBuilder: (context, i) => FadeSlideIn(
              key: ValueKey(ids[i]),
              delay: Duration(milliseconds: 40 * (i % 8)),
              child: _SavedItem(listingId: ids[i]),
            ),
          );
        },
      ),
    );
  }
}

class _SavedItem extends ConsumerWidget {
  final String listingId;
  const _SavedItem({required this.listingId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listing = ref.watch(listingProvider(listingId));
    final scheme = Theme.of(context).colorScheme;

    return listing.when(
      loading: () => Shimmer.fromColors(
        baseColor: scheme.surfaceContainerHighest,
        highlightColor: scheme.surface,
        child: Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (l) {
        if (l != null) return ListingCard(listing: l);
        // The item was deleted: offer to remove it from the saved list.
        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: scheme.outline),
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.hide_image_outlined, color: scheme.onSurfaceVariant),
              const SizedBox(height: 8),
              const Text('No longer available', textAlign: TextAlign.center),
              const SizedBox(height: 4),
              FilledButton.tonal(
                onPressed: () {
                  final uid = ref.read(currentUidProvider);
                  if (uid != null) {
                    ref.read(favoritesRepositoryProvider).setFavorite(uid, listingId, false).ignore();
                  }
                },
                child: const Text('Remove'),
              ),
            ],
          ),
        );
      },
    );
  }
}
