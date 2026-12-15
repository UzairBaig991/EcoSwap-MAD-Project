import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/user_model.dart';
import '../../data/providers.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(leaderboardProvider);
    final myUid = ref.watch(currentUidProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Eco leaderboard')),
      body: board.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(leaderboardProvider)),
        data: (users) {
          if (users.isEmpty) {
            return const EmptyState(
              icon: Icons.emoji_events_outlined,
              title: 'No rankings yet',
              message: 'Post and swap items to earn eco points.',
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  const _HowToEarn(),
                  const SizedBox(height: 18),
                  if (users.length >= 3) ...[
                    _Podium(top: users.take(3).toList(), myUid: myUid),
                    const SizedBox(height: 18),
                  ],
                  for (var i = users.length >= 3 ? 3 : 0; i < users.length; i++)
                    FadeSlideIn(
                      delay: Duration(milliseconds: 30 * (i % 12)),
                      child: _RankTile(rank: i + 1, user: users[i], isMe: users[i].uid == myUid),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HowToEarn extends StatelessWidget {
  const _HowToEarn();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget row(IconData icon, String text, int pts) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(color: Colors.white)),
          ),
          Text(
            '+$pts',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How to earn eco points', style: theme.textTheme.titleMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 8),
          row(Icons.add_circle_outline_rounded, 'Post an item', AppConstants.pointsPerListingCreated),
          row(Icons.handshake_outlined, 'Complete a swap (both people)', AppConstants.pointsPerSwapCompleted),
          row(Icons.star_outline_rounded, 'Leave a review', AppConstants.pointsPerReviewGiven),
        ],
      ),
    );
  }
}

class _RankTile extends StatelessWidget {
  final int rank;
  final UserModel user;
  final bool isMe;

  const _RankTile({required this.rank, required this.user, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const medals = [Color(0xFFF5B100), Color(0xFFA8B2BD), Color(0xFFCD7F4E)];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isMe ? scheme.primaryContainer : scheme.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => isMe ? context.go('/profile') : context.push('/user/${user.uid}'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isMe ? scheme.primary : scheme.outline),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: rank <= 3
                      ? Icon(Icons.emoji_events_rounded, color: medals[rank - 1], size: 26)
                      : Text('#$rank', style: theme.textTheme.titleSmall, textAlign: TextAlign.center),
                ),
                const SizedBox(width: 10),
                UserAvatar(photoUrl: user.photoUrl, name: user.displayName, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMe ? '${user.displayName} (you)' : user.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        '${Fmt.co2(user.totalCo2Saved)} CO₂ · ${user.swapsCompleted} '
                        '${user.swapsCompleted == 1 ? 'swap' : 'swaps'}',
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      Fmt.compact(user.ecoScore),
                      style: theme.textTheme.titleMedium?.copyWith(color: scheme.primary),
                    ),
                    Text('points', style: theme.textTheme.labelSmall),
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

/// The top three, shown as a podium.
class _Podium extends StatelessWidget {
  final List<UserModel> top;
  final String? myUid;

  const _Podium({required this.top, required this.myUid});

  @override
  Widget build(BuildContext context) {
    const medals = [Color(0xFFF5B100), Color(0xFFA8B2BD), Color(0xFFCD7F4E)];
    // Visual order: 2nd, 1st, 3rd.
    const order = [1, 0, 2];
    const heights = [96.0, 70.0, 54.0];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final i in order)
          Expanded(
            child: FadeSlideIn(
              delay: Duration(milliseconds: 120 * (2 - i)),
              offset: 30,
              child: _PodiumSpot(
                user: top[i],
                rank: i + 1,
                medal: medals[i],
                height: heights[i],
                isMe: top[i].uid == myUid,
              ),
            ),
          ),
      ],
    );
  }
}

class _PodiumSpot extends StatelessWidget {
  final UserModel user;
  final int rank;
  final Color medal;
  final double height;
  final bool isMe;

  const _PodiumSpot({
    required this.user,
    required this.rank,
    required this.medal,
    required this.height,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Pressable(
      excludeChildSemantics: true,
      semanticLabel: 'Rank $rank, ${user.displayName}, ${user.ecoScore} points',
      onTap: () => isMe ? context.go('/profile') : context.push('/user/${user.uid}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: medal, width: 3),
                  ),
                  child: UserAvatar(
                    photoUrl: user.photoUrl,
                    name: user.displayName,
                    size: rank == 1 ? 68 : 56,
                  ),
                ),
                Positioned(
                  bottom: -10,
                  child: Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: medal,
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.surface, width: 2),
                    ),
                    child: Text(
                      '$rank',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              isMe ? 'You' : user.firstName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
            Text(
              '${Fmt.compact(user.ecoScore)} pts',
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.primary, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Container(
              height: height,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [medal.withValues(alpha: 0.45), medal.withValues(alpha: 0.12)],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.emoji_events_rounded, color: medal, size: rank == 1 ? 34 : 26),
            ),
          ],
        ),
      ),
    );
  }
}
