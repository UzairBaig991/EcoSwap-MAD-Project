import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/listing_card.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/providers.dart';
import 'home_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(feedProvider);
    try {
      await ref.read(feedProvider.future).timeout(const Duration(seconds: 10));
    } catch (_) {
      // The error is shown by the grid itself.
    }
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final user = ref.watch(currentUserProvider).value;
    final filter = ref.watch(homeFilterProvider);
    final feed = ref.watch(filteredFeedProvider);
    final notifier = ref.read(homeFilterProvider.notifier);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              // Header
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_greeting()}${user != null ? ', ${user.firstName}' : ''}',
                              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Find something to reuse',
                              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      Pressable(
                        excludeChildSemantics: true,
                        semanticLabel: 'Open your profile',
                        onTap: () => context.go('/profile'),
                        child: UserAvatar(
                          photoUrl: user?.photoUrl,
                          name: user?.displayName ?? '?',
                          size: 46,
                          ring: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Impact banner
              if (user != null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: _ImpactBanner(
                      points: user.ecoScore,
                      co2: user.totalCo2Saved,
                      swaps: user.swapsCompleted,
                    ),
                  ),
                ),

              // Search
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _search,
                          onChanged: notifier.setQuery,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Search items or areas',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: filter.query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear search',
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () {
                                      _search.clear();
                                      notifier.setQuery('');
                                    },
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _SortButton(current: filter.sort, onSelected: notifier.setSort),
                    ],
                  ),
                ),
              ),

              // Type filter
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      for (final t in [null, ...AppConstants.listingTypes]) ...[
                        Expanded(
                          child: _TypeChip(
                            label: t == null ? 'All' : AppConstants.typeLabel(t),
                            color: t == null ? scheme.primary : AppColors.forType(t),
                            selected: filter.type == t,
                            onTap: () => notifier.setType(t),
                          ),
                        ),
                        if (t != AppConstants.listingTypes.last) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ),

              // Categories
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 92,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    scrollDirection: Axis.horizontal,
                    itemCount: AppConstants.categories.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final cat = i == 0 ? null : AppConstants.categories[i - 1];
                      return _CategoryTile(
                        icon: cat?.icon ?? Icons.apps_rounded,
                        label: cat?.name ?? 'All',
                        selected: filter.category == cat?.name,
                        onTap: () => notifier.setCategory(cat?.name),
                      );
                    },
                  ),
                ),
              ),

              // Section title
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 12, 10),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Text(
                              filter.isFiltered ? 'Results' : _sortTitle(filter.sort),
                              style: theme.textTheme.titleMedium,
                            ),
                            if (feed.value case final items? when items.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${items.length}',
                                  style: TextStyle(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (filter.isFiltered)
                        TextButton(
                          onPressed: () {
                            _search.clear();
                            notifier.reset();
                          },
                          child: const Text('Clear filters'),
                        ),
                    ],
                  ),
                ),
              ),

              // Grid
              ...feed.when(
                loading: () => [
                  const SliverPadding(padding: EdgeInsets.symmetric(horizontal: 20), sliver: ShimmerGrid()),
                ],
                error: (e, _) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ErrorView(error: e, onRetry: () => ref.invalidate(feedProvider)),
                  ),
                ],
                data: (items) => items.isEmpty
                    ? [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: filter.isFiltered
                              ? const EmptyState(
                                  icon: Icons.search_off_rounded,
                                  title: 'No matches',
                                  message: 'Try another search or clear the filters.',
                                )
                              : EmptyState(
                                  icon: Icons.inventory_2_outlined,
                                  title: 'Nothing here yet',
                                  message: 'Be the first to share something with your community.',
                                  actionLabel: 'Post an item',
                                  onAction: () => context.push('/listing/new'),
                                ),
                        ),
                      ]
                    : [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          sliver: SliverGrid(
                            gridDelegate: listingGridDelegate,
                            delegate: SliverChildBuilderDelegate(
                              (context, i) => FadeSlideIn(
                                key: ValueKey(items[i].id),
                                delay: Duration(milliseconds: 40 * (i % 8)),
                                child: ListingCard(listing: items[i]),
                              ),
                              childCount: items.length,
                            ),
                          ),
                        ),
                      ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _sortTitle(SortOption sort) => switch (sort) {
  SortOption.newest => 'Recently added',
  SortOption.priceLow => 'Lowest price first',
  SortOption.popular => 'Most saved',
};

class _ImpactBanner extends StatelessWidget {
  final int points;
  final double co2;
  final int swaps;

  const _ImpactBanner({required this.points, required this.co2, required this.swaps});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
        child: InkWell(
          onTap: () => context.push('/leaderboard'),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.eco_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        co2 > 0 ? '${Fmt.co2(co2)} CO₂ saved' : 'Start your eco journey',
                        style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$points eco points · $swaps ${swaps == 1 ? 'swap' : 'swaps'}',
                        style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const Row(
                  children: [
                    Text(
                      'Ranking',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                    Icon(Icons.chevron_right_rounded, color: Colors.white),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({required this.label, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? color : scheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : scheme.outline),
          ),
          child: Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : scheme.onSurface),
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryTile({required this.icon, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      excludeChildSemantics: true,
      semanticLabel: '$label category${selected ? ', selected' : ''}',
      onTap: onTap,
      child: SizedBox(
        width: 70,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: selected ? scheme.primary : scheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: selected ? scheme.primary : scheme.outline),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: scheme.primary.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Icon(icon, color: selected ? scheme.onPrimary : scheme.onSurfaceVariant, size: 24),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  final SortOption current;
  final ValueChanged<SortOption> onSelected;

  const _SortButton({required this.current, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopupMenuButton<SortOption>(
      tooltip: 'Sort',
      initialValue: current,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final o in SortOption.values)
          PopupMenuItem(
            value: o,
            child: Row(
              children: [
                Expanded(child: Text(o.label)),
                if (o == current) Icon(Icons.check_rounded, size: 18, color: scheme.primary),
              ],
            ),
          ),
      ],
      child: Badge(
        isLabelVisible: current != SortOption.newest,
        smallSize: 10,
        backgroundColor: scheme.primary,
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: current != SortOption.newest ? scheme.primaryContainer : scheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: current != SortOption.newest ? scheme.primary : scheme.outline),
          ),
          child: Icon(Icons.tune_rounded, color: scheme.onSurface),
        ),
      ),
    );
  }
}
