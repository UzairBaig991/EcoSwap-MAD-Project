import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/listing_card.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/listing_model.dart';
import '../../data/providers.dart';
import 'widgets/listing_sheets.dart';

class ListingDetailScreen extends ConsumerStatefulWidget {
  final String listingId;
  const ListingDetailScreen({super.key, required this.listingId});

  @override
  ConsumerState<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {
  bool _viewCounted = false;
  bool _openingChat = false;

  void _countView(ListingModel listing, String? uid) {
    if (_viewCounted || uid == null || uid == listing.ownerId) return;
    _viewCounted = true;
    ref.read(listingRepositoryProvider).incrementViews(listing.id).ignore();
  }

  Future<void> _message(ListingModel listing) async {
    final me = ref.read(currentUserProvider).value;
    if (me == null) {
      showError(context, 'Your profile is still loading. Please try again in a moment.');
      return;
    }
    setState(() => _openingChat = true);
    try {
      final chatId = await ref.read(chatRepositoryProvider).openChat(listing: listing, me: me);
      if (mounted) context.push('/chat/$chatId');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _openingChat = false);
    }
  }

  Future<void> _setStatus(ListingModel listing, String status) async {
    try {
      await ref.read(listingRepositoryProvider).setStatus(listing.id, status);
      if (mounted) {
        showSnack(context, status == AppConstants.statusReserved ? 'Marked as reserved' : 'Available again');
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  PopupMenuItem<String> _menuItem(String value, IconData icon, String label, {Color? color}) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Text(label, style: color == null ? null : TextStyle(color: color)),
        ],
      ),
    );
  }

  Future<void> _delete(ListingModel listing) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete this item?',
      message: 'It will be removed from the marketplace. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(listingRepositoryProvider).deleteListing(listing.id);
      if (mounted) {
        showSnack(context, 'Item deleted');
        context.pop();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(listingProvider(widget.listingId));
    final uid = ref.watch(currentUidProvider);

    return async.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(error: e),
      ),
      data: (listing) {
        if (listing == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Item not available',
              message: 'This item was removed by its owner.',
            ),
          );
        }
        _countView(listing, uid);
        final isOwner = uid == listing.ownerId;

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              _ImageHeader(
                listing: listing,
                actions: [
                  if (!isOwner) _CircleAction(child: FavoriteButton(listing: listing)),
                  if (isOwner && !listing.isCompleted)
                    _CircleAction(
                      child: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert_rounded),
                        onSelected: (v) {
                          switch (v) {
                            case 'edit':
                              context.push('/listing/${listing.id}/edit');
                            case 'reserve':
                              _setStatus(listing, AppConstants.statusReserved);
                            case 'activate':
                              _setStatus(listing, AppConstants.statusActive);
                            case 'delete':
                              _delete(listing);
                          }
                        },
                        itemBuilder: (_) => [
                          _menuItem('edit', Icons.edit_outlined, 'Edit'),
                          if (listing.isActive)
                            _menuItem('reserve', Icons.schedule_rounded, 'Mark as reserved'),
                          if (listing.isReserved)
                            _menuItem('activate', Icons.check_circle_outline_rounded, 'Mark as available'),
                          _menuItem('delete', Icons.delete_outline_rounded, 'Delete', color: AppColors.error),
                        ],
                      ),
                    ),
                ],
              ),
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: _Details(listing: listing, isOwner: isOwner),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _BottomBar(
            listing: listing,
            isOwner: isOwner,
            openingChat: _openingChat,
            onMessage: () => _message(listing),
          ),
        );
      },
    );
  }
}

class _ImageHeader extends StatefulWidget {
  final ListingModel listing;
  final List<Widget> actions;

  const _ImageHeader({required this.listing, required this.actions});

  @override
  State<_ImageHeader> createState() => _ImageHeaderState();
}

class _ImageHeaderState extends State<_ImageHeader> {
  int _page = 0;
  final _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openViewer(List<String> images, int index) async {
    final result = await Navigator.of(context).push<int>(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, _, _) => _PhotoViewer(images: images, initialIndex: index),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      ),
    );
    // Keep the header gallery on the photo the user last looked at.
    if (result != null && mounted && _controller.hasClients && result != _page) {
      _controller.jumpToPage(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.listing.images;
    final screen = MediaQuery.sizeOf(context);
    // Never cover more than about half of a short or landscape screen.
    final height = math.max(160.0, math.min((screen.width * 0.85).clamp(280.0, 460.0), screen.height * 0.5));

    return SliverAppBar(
      expandedHeight: height,
      pinned: true,
      stretch: true,
      leading: const Padding(
        padding: EdgeInsets.all(6),
        child: _CircleAction(child: BackButton()),
      ),
      actions: [...widget.actions, const SizedBox(width: 8)],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (images.isEmpty)
              AppImage(null, placeholderIcon: AppConstants.categoryOf(widget.listing.category).icon)
            else
              PageView.builder(
                controller: _controller,
                itemCount: images.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => Semantics(
                  label: 'Photo ${i + 1} of ${images.length}, tap to zoom',
                  button: true,
                  excludeSemantics: true,
                  onTap: () => _openViewer(images, i),
                  child: GestureDetector(onTap: () => _openViewer(images, i), child: AppImage(images[i])),
                ),
              ),
            // Darken the top so the back and menu buttons stay visible.
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x55000000), Color(0x00000000)],
                    stops: [0, 0.35],
                  ),
                ),
              ),
            ),
            if (images.isNotEmpty)
              Positioned(
                right: 14,
                bottom: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.zoom_out_map_rounded, size: 14, color: Colors.white),
                      const SizedBox(width: 5),
                      Text(
                        images.length > 1 ? '${_page + 1}/${images.length}' : 'Tap to zoom',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (images.length > 1)
              Positioned(
                bottom: 14,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(images.length, (i) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _page ? 20 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: i == _page ? 1 : 0.6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen, pinch-to-zoom view of a listing's photos.
class _PhotoViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _PhotoViewer({required this.images, required this.initialIndex});

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final _controller = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<int>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_index);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          leading: IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).pop(_index),
          ),
          title: widget.images.length > 1
              ? Text('${_index + 1} of ${widget.images.length}', style: const TextStyle(color: Colors.white))
              : null,
        ),
        body: PageView.builder(
          controller: _controller,
          itemCount: widget.images.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) => InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Center(child: AppImage(widget.images[i], fit: BoxFit.contain)),
          ),
        ),
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  final Widget child;
  const _CircleAction({required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: child,
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  final ListingModel listing;
  final bool isOwner;

  const _Details({required this.listing, required this.isOwner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final category = AppConstants.categoryOf(listing.category);
    final co2 = listing.impactKg;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TypeBadge(type: listing.type, price: listing.price, large: true),
              const SizedBox(width: 8),
              if (!listing.isActive) _StatusChip(status: listing.status),
            ],
          ),
          const SizedBox(height: 14),
          Text(listing.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            [
              if (listing.address.isNotEmpty) listing.address,
              'Posted ${Fmt.timeAgo(listing.createdAt)}',
              '${listing.viewCount} ${listing.viewCount == 1 ? 'view' : 'views'}',
            ].join('  ·  '),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoPill(icon: category.icon, label: category.name),
              InfoPill(icon: Icons.verified_outlined, label: listing.condition),
              if (listing.favoriteCount > 0)
                InfoPill(icon: Icons.favorite_rounded, label: '${listing.favoriteCount} saved'),
            ],
          ),
          if (listing.type == AppConstants.typeSwap && listing.swapFor.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.swap.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.swap.withValues(alpha: 0.25)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.swap_horiz_rounded, color: AppColors.swap),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(
                            text: 'Looking for: ',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(text: listing.swapFor),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          Text('Description', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _ExpandableText(
            listing.description.isEmpty ? 'No description provided.' : listing.description,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
          ),
          const SizedBox(height: 22),
          _ImpactCard(co2: co2),
          const SizedBox(height: 22),
          Text(isOwner ? 'Listed by you' : 'Listed by', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          _OwnerCard(listing: listing, isOwner: isOwner),
        ],
      ),
    );
  }
}

/// Long descriptions are shortened with a "Read more" toggle.
class _ExpandableText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  const _ExpandableText(this.text, {this.style});

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  static const _maxLines = 6;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          maxLines: _maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Text(
                widget.text,
                style: widget.style,
                maxLines: _expanded ? null : _maxLines,
                overflow: _expanded ? TextOverflow.visible : TextOverflow.fade,
              ),
            ),
            if (overflows)
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 36)),
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(_expanded ? 'Show less' : 'Read more'),
              ),
          ],
        );
      },
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final reserved = status == AppConstants.statusReserved;
    final color = reserved ? AppColors.warning : AppColors.swap;
    return InfoPill(
      icon: reserved ? Icons.schedule_rounded : Icons.check_circle_rounded,
      label: reserved ? 'Reserved' : 'Swapped',
      color: color,
    );
  }
}

class _ImpactCard extends StatelessWidget {
  final double co2;
  const _ImpactCard({required this.co2});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final km = (co2 / 0.17).round();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.eco_rounded, color: theme.colorScheme.onPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reusing this saves ~${Fmt.co2(co2)} CO₂',
                  style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onPrimaryContainer),
                ),
                const SizedBox(height: 2),
                Text(
                  "That's like not driving $km km by car.",
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onPrimaryContainer),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerCard extends ConsumerWidget {
  final ListingModel listing;
  final bool isOwner;

  const _OwnerCard({required this.listing, required this.isOwner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final owner = ref.watch(userProvider(listing.ownerId)).value;
    final rating = ref.watch(ratingProvider(listing.ownerId));
    final name = owner?.displayName ?? listing.ownerName;

    return Card(
      child: InkWell(
        onTap: () => isOwner ? context.go('/profile') : context.push('/user/${listing.ownerId}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              UserAvatar(photoUrl: owner?.photoUrl ?? listing.ownerPhotoUrl, name: name, size: 50),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF5B100)),
                        const SizedBox(width: 3),
                        Text(
                          rating.count == 0
                              ? 'No reviews yet'
                              : '${rating.average.toStringAsFixed(1)} (${rating.count})',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (owner != null) ...[
                          Text('  ·  ', style: theme.textTheme.bodySmall),
                          Text(
                            '${owner.swapsCompleted} ${owner.swapsCompleted == 1 ? 'swap' : 'swaps'}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends ConsumerWidget {
  final ListingModel listing;
  final bool isOwner;
  final bool openingChat;
  final VoidCallback onMessage;

  const _BottomBar({
    required this.listing,
    required this.isOwner,
    required this.openingChat,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final uid = ref.watch(currentUidProvider);
    Widget? content;

    if (isOwner) {
      if (listing.isCompleted) {
        content = const _Note(icon: Icons.check_circle_rounded, text: 'You swapped this item. Thank you!');
      } else {
        content = Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/listing/${listing.id}/edit'),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: () => showCompleteSwapSheet(context, listing),
                icon: const Icon(Icons.handshake_outlined),
                label: const Text('Mark as swapped'),
              ),
            ),
          ],
        );
      }
    } else if (listing.isCompleted) {
      final hasReviewed = ref.watch(hasReviewedProvider(listing.id)).value ?? true;
      if (listing.claimedByUserId == uid && !hasReviewed) {
        content = FilledButton.icon(
          onPressed: () => showReviewSheet(context, listing),
          icon: const Icon(Icons.star_rounded),
          label: Text('Rate ${listing.ownerName}'),
        );
      } else {
        content = const _Note(icon: Icons.check_circle_rounded, text: 'This item has already been swapped.');
      }
    } else {
      content = LoadingButton(
        label: listing.isReserved ? 'Reserved · Message owner' : 'Message owner',
        icon: Icons.chat_bubble_outline_rounded,
        loading: openingChat,
        onPressed: onMessage,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: SizedBox(width: double.infinity, child: content),
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Note({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 52,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Flexible(child: Text(text, style: theme.textTheme.titleSmall)),
        ],
      ),
    );
  }
}
