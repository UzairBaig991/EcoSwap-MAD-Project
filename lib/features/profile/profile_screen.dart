import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/listing_card.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/review_model.dart';
import '../../data/models/user_model.dart';
import '../../data/providers.dart';

/// Profile of the signed-in user (when [uid] is null) or of another user.
class ProfileScreen extends ConsumerWidget {
  final String? uid;
  const ProfileScreen({super.key, this.uid});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myUid = ref.watch(currentUidProvider);
    final targetUid = uid ?? myUid;
    final isMe = targetUid == myUid;

    if (targetUid == null) return const Scaffold(body: LoadingView());

    final userAsync = isMe ? ref.watch(currentUserProvider) : ref.watch(userProvider(targetUid));

    return userAsync.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(error: e),
      ),
      data: (user) {
        if (user == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.person_off_outlined,
              title: 'Profile not found',
              message: 'This account may have been removed.',
            ),
          );
        }
        return _ProfileView(user: user, isMe: isMe, showBack: uid != null);
      },
    );
  }
}

class _ProfileView extends ConsumerWidget {
  final UserModel user;
  final bool isMe;
  final bool showBack;

  const _ProfileView({required this.user, required this.isMe, required this.showBack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(userListingsProvider(user.uid));
    final reviews = ref.watch(reviewsForUserProvider(user.uid));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: _Header(user: user, isMe: isMe, showBack: showBack),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabBarDelegate(
                TabBar(
                  tabs: [
                    Tab(
                      text: isMe
                          ? 'My items (${listings.value?.length ?? 0})'
                          : 'Items (${listings.value?.where((l) => !l.isCompleted).length ?? 0})',
                    ),
                    Tab(text: 'Reviews (${reviews.value?.length ?? 0})'),
                  ],
                ),
                Theme.of(context).scaffoldBackgroundColor,
              ),
            ),
          ],
          body: TabBarView(
            children: [
              listings.when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView(error: e),
                data: (items) {
                  final visible = isMe ? items : items.where((l) => !l.isCompleted).toList();
                  if (visible.isEmpty) {
                    return EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: isMe ? "You haven't posted anything yet" : 'No items right now',
                      message: isMe
                          ? 'Share something you no longer need and earn eco points.'
                          : 'Check back later for new items.',
                      actionLabel: isMe ? 'Post an item' : null,
                      onAction: isMe ? () => context.push('/listing/new') : null,
                    );
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    gridDelegate: listingGridDelegate,
                    itemCount: visible.length,
                    itemBuilder: (_, i) => FadeSlideIn(
                      key: ValueKey(visible[i].id),
                      delay: Duration(milliseconds: 40 * (i % 8)),
                      child: ListingCard(listing: visible[i], showFavorite: !isMe),
                    ),
                  );
                },
              ),
              reviews.when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView(error: e),
                data: (list) => list.isEmpty
                    ? const EmptyState(
                        icon: Icons.star_outline_rounded,
                        title: 'No reviews yet',
                        message: 'Reviews appear here after completed swaps.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _ReviewTile(review: list[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  final UserModel user;
  final bool isMe;
  final bool showBack;

  const _Header({required this.user, required this.isMe, required this.showBack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final rating = ref.watch(ratingProvider(user.uid));
    final topPad = MediaQuery.paddingOf(context).top;

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Container(
              height: 150 + topPad,
              decoration: const BoxDecoration(
                gradient: AppColors.brandGradient,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
            ),
            Positioned(
              top: topPad + 4,
              left: 4,
              right: 4,
              child: Row(
                children: [
                  if (showBack) const BackButton(color: Colors.white) else const SizedBox(width: 48),
                  const Spacer(),
                  if (isMe) ...[
                    IconButton(
                      tooltip: 'Leaderboard',
                      onPressed: () => context.push('/leaderboard'),
                      icon: const Icon(Icons.emoji_events_outlined, color: Colors.white),
                    ),
                    IconButton(
                      tooltip: 'Settings',
                      onPressed: () => context.push('/settings'),
                      icon: const Icon(Icons.settings_outlined, color: Colors.white),
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              top: 150 + topPad - 52,
              child: UserAvatar(photoUrl: user.photoUrl, name: user.displayName, size: 104, ring: true),
            ),
          ],
        ),
        const SizedBox(height: 62),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Text(user.displayName, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(
                [
                  if (user.city.isNotEmpty) user.city,
                  'Member since ${Fmt.date(user.createdAt)}',
                ].join('  ·  '),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              if (user.bio.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(user.bio, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
              ],
              if (isMe) ...[
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                  onPressed: () => context.push('/profile/edit'),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit profile'),
                ),
              ],
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Row(
                  children: [
                    _Stat(
                      target: user.ecoScore.toDouble(),
                      format: (v) => Fmt.compact(v.round()),
                      label: 'Eco points',
                      icon: Icons.bolt_rounded,
                      color: AppColors.accent,
                    ),
                    _Stat(
                      target: user.totalCo2Saved,
                      format: Fmt.co2,
                      label: 'CO₂ saved',
                      icon: Icons.eco_rounded,
                      color: AppColors.primaryLight,
                    ),
                    _Stat(
                      target: user.swapsCompleted.toDouble(),
                      format: (v) => '${v.round()}',
                      label: 'Swaps',
                      icon: Icons.handshake_outlined,
                      color: AppColors.swap,
                    ),
                    _Stat(
                      target: rating.count == 0 ? null : rating.average,
                      format: (v) => v.toStringAsFixed(1),
                      label: rating.count == 0
                          ? 'Rating'
                          : '${rating.count} ${rating.count == 1 ? 'review' : 'reviews'}',
                      icon: Icons.star_rounded,
                      color: const Color(0xFFF5B100),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  /// Null shows a dash (e.g. no rating yet).
  final double? target;
  final String Function(double) format;
  final String label;
  final IconData icon;
  final Color color;

  const _Stat({
    required this.target,
    required this.format,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.outline),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(height: 6),
            FittedBox(
              child: target == null
                  ? Text('–', style: theme.textTheme.titleMedium)
                  : TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: target),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => Text(format(v), style: theme.textTheme.titleMedium),
                    ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewTile extends ConsumerWidget {
  final ReviewModel review;
  const _ReviewTile({required this.review});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final author = ref.watch(userProvider(review.fromUserId)).value;
    final isMine = ref.watch(currentUidProvider) == review.fromUserId;
    return Card(
      child: InkWell(
        onTap: review.fromUserId.isEmpty
            ? null
            : () => isMine ? context.go('/profile') : context.push('/user/${review.fromUserId}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(
                    photoUrl: author?.photoUrl,
                    name: author?.displayName ?? review.fromUserName,
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(author?.displayName ?? review.fromUserName, style: theme.textTheme.titleSmall),
                        Text(
                          Fmt.timeAgo(review.createdAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: List.generate(
                      5,
                      (i) => Icon(
                        i < review.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 18,
                        color: const Color(0xFFF5B100),
                      ),
                    ),
                  ),
                ],
              ),
              if (review.comment.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(review.comment, style: theme.textTheme.bodyMedium),
              ],
              if (review.listingTitle.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'For: ${review.listingTitle}',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color background;

  _TabBarDelegate(this.tabBar, this.background);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(color: background, child: tabBar);
  }

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) =>
      oldDelegate.tabBar != tabBar || oldDelegate.background != background;
}
