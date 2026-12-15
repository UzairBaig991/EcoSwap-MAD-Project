import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/ui_helpers.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/models/listing_model.dart';
import '../../../data/providers.dart';

/// Lets the owner mark a listing as swapped / given away and pick who got it.
Future<void> showCompleteSwapSheet(BuildContext context, ListingModel listing) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _CompleteSwapSheet(listing: listing),
  );
}

class _CompleteSwapSheet extends ConsumerStatefulWidget {
  final ListingModel listing;
  const _CompleteSwapSheet({required this.listing});

  @override
  ConsumerState<_CompleteSwapSheet> createState() => _CompleteSwapSheetState();
}

class _CompleteSwapSheetState extends ConsumerState<_CompleteSwapSheet> {
  String? _receiverId;
  bool _loading = false;

  Future<void> _confirm() async {
    setState(() => _loading = true);
    try {
      await ref.read(listingRepositoryProvider).completeListing(widget.listing, receiverId: _receiverId);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      showSnack(
        context,
        'Great job! +${AppConstants.pointsPerSwapCompleted} eco points and '
        '${Fmt.co2(widget.listing.impactKg)} CO₂ saved.',
        icon: Icons.eco_rounded,
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myUid = ref.watch(currentUidProvider) ?? '';
    final chats = (ref.watch(chatsProvider).value ?? const [])
        .where((c) => c.listingId == widget.listing.id)
        .toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Mark as swapped', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Who received "${widget.listing.title}"? They will earn eco points too and can leave you a review.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.eco_rounded, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'You will earn +${AppConstants.pointsPerSwapCompleted} points and save '
                      '~${Fmt.co2(widget.listing.impactKg)} CO₂.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (chats.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('Who received it?', style: theme.textTheme.titleSmall),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.4),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final chat in chats)
                    _ChoiceTile(
                      selected: _receiverId == chat.otherUserId(myUid),
                      leading: UserAvatar(
                        photoUrl: chat.otherUserPhoto(myUid),
                        name: chat.otherUserName(myUid),
                      ),
                      title: chat.otherUserName(myUid),
                      subtitle: 'From your chats',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _receiverId = chat.otherUserId(myUid));
                      },
                    ),
                  _ChoiceTile(
                    selected: _receiverId == null,
                    leading: const CircleAvatar(child: Icon(Icons.person_off_outlined)),
                    title: 'Someone outside EcoSwap',
                    subtitle: 'Only you get the points',
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _receiverId = null);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            LoadingButton(
              label: 'Confirm swap',
              icon: Icons.check_circle_rounded,
              loading: _loading,
              onPressed: _confirm,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final bool selected;
  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ChoiceTile({
    required this.selected,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: leading,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        tileColor: selected ? scheme.primaryContainer : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? scheme.primary : scheme.outline),
        ),
        trailing: Icon(
          selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
          color: selected ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Lets the receiver of a swap rate the owner.
Future<void> showReviewSheet(BuildContext context, ListingModel listing) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ReviewSheet(listing: listing),
  );
}

class _ReviewSheet extends ConsumerStatefulWidget {
  final ListingModel listing;
  const _ReviewSheet({required this.listing});

  @override
  ConsumerState<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<_ReviewSheet> {
  int _rating = 5;
  final _comment = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final me = ref.read(currentUserProvider).value;
    if (me == null) {
      showError(context, 'Your profile is still loading. Please try again in a moment.');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref
          .read(reviewRepositoryProvider)
          .submitReview(
            listingId: widget.listing.id,
            listingTitle: widget.listing.title,
            fromUserId: me.uid,
            fromUserName: me.displayName,
            toUserId: widget.listing.ownerId,
            rating: _rating,
            comment: _comment.text.trim(),
          );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      showSnack(
        context,
        'Thanks for your review! +${AppConstants.pointsPerReviewGiven} eco points',
        icon: Icons.star_rounded,
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const labels = ['Poor', 'Fair', 'Good', 'Great', 'Excellent'];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Rate ${widget.listing.ownerName}', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'How was your swap for "${widget.listing.title}"?',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              return IconButton(
                iconSize: 40,
                tooltip: '${i + 1} ${i == 0 ? 'star' : 'stars'}',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _rating = i + 1);
                },
                icon: AnimatedScale(
                  scale: i < _rating ? 1.08 : 0.92,
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    i < _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: const Color(0xFFF5B100),
                  ),
                ),
              );
            }),
          ),
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              child: Text(
                labels[_rating - 1],
                key: ValueKey(_rating),
                style: theme.textTheme.titleSmall?.copyWith(color: const Color(0xFFDB9A00)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _comment,
            maxLines: 3,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Share a few words (optional)'),
          ),
          const SizedBox(height: 8),
          LoadingButton(
            label: 'Submit review',
            icon: Icons.send_rounded,
            loading: _loading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
