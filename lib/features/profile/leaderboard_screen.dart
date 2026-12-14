import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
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
                  for (var i = 0; i < users.length; i++)
                    _RankTile(rank: i + 1, user: users[i], isMe: users[i].uid == myUid),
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
          onTap: () => context.push(isMe ? '/profile' : '/user/${user.uid}'),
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
                        '${Fmt.co2(user.totalCo2Saved)} CO₂ · ${user.swapsCompleted} swaps',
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
