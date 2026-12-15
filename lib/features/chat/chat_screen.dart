import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/chat_model.dart';
import '../../data/models/message_model.dart';
import '../../data/providers.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String chatId;
  const ChatScreen({super.key, required this.chatId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  int _markedUnread = 0;

  static const _quickReplies = [
    'Hi! Is this still available?',
    'When could I pick it up?',
    'Where should we meet?',
  ];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _markReadIfNeeded(ChatModel chat, String uid) {
    final unread = chat.unreadFor(uid);
    // Only write once per new batch of unread messages, not on every rebuild.
    if (unread > 0 && unread != _markedUnread) {
      _markedUnread = unread;
      ref.read(chatRepositoryProvider).markRead(chat.id, uid).ignore();
    } else if (unread == 0) {
      _markedUnread = 0;
    }
  }

  Future<void> _send(ChatModel chat, [String? preset]) async {
    final text = (preset ?? _input.text).trim();
    final me = ref.read(currentUserProvider).value;
    if (text.isEmpty) return;
    if (me == null) {
      showError(context, 'Your profile is still loading. Please try again in a moment.');
      return;
    }

    // The message appears instantly (Firestore writes locally first), so the
    // composer is cleared straight away instead of waiting for the server.
    HapticFeedback.lightImpact();
    if (preset == null) _input.clear();
    try {
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(chatId: chat.id, sender: me, recipientId: chat.otherUserId(me.uid), text: text);
    } catch (e) {
      if (preset == null && _input.text.isEmpty) _input.text = text;
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatAsync = ref.watch(chatProvider(widget.chatId));
    final uid = ref.watch(currentUidProvider) ?? '';

    return chatAsync.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(error: e),
      ),
      data: (chat) {
        if (chat == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.forum_outlined,
              title: 'Conversation not found',
              message: 'This chat may have been removed.',
            ),
          );
        }
        _markReadIfNeeded(chat, uid);

        final otherId = chat.otherUserId(uid);
        final other = ref.watch(userProvider(otherId)).value;
        final otherName = other?.displayName ?? chat.otherUserName(uid);
        final messages = ref.watch(messagesProvider(chat.id));

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: InkWell(
              onTap: () => context.push('/user/$otherId'),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  children: [
                    UserAvatar(
                      photoUrl: other?.photoUrl ?? chat.otherUserPhoto(uid),
                      name: otherName,
                      size: 38,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        otherName,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              _ListingBanner(chat: chat),
              Expanded(
                child: messages.when(
                  loading: () => const LoadingView(),
                  error: (e, _) => ErrorView(error: e),
                  data: (list) => list.isEmpty
                      ? _EmptyChat(name: otherName, replies: _quickReplies, onReply: (t) => _send(chat, t))
                      : _MessageList(messages: list, myUid: uid),
                ),
              ),
              _Composer(controller: _input, onSend: () => _send(chat)),
            ],
          ),
        );
      },
    );
  }
}

class _ListingBanner extends ConsumerWidget {
  final ChatModel chat;
  const _ListingBanner({required this.chat});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final listing = ref.watch(listingProvider(chat.listingId)).value;

    return Material(
      color: theme.colorScheme.surface,
      child: InkWell(
        onTap: () => context.push('/listing/${chat.listingId}'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: theme.colorScheme.outline)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AppImage(
                  listing?.coverImage ?? chat.listingImage,
                  width: 46,
                  height: 46,
                  cacheWidth: 150,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing?.title ?? chat.listingTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    if (listing != null)
                      Row(
                        children: [
                          TypeBadge(type: listing.type, price: listing.price),
                          if (!listing.isActive) ...[
                            const SizedBox(width: 6),
                            Text(
                              listing.isReserved ? 'Reserved' : 'Swapped',
                              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ],
                      )
                    else
                      Text('No longer available', style: theme.textTheme.bodySmall),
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

class _MessageList extends StatefulWidget {
  final List<MessageModel> messages;
  final String myUid;

  const _MessageList({required this.messages, required this.myUid});

  @override
  State<_MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<_MessageList> {
  final _scroll = ScrollController();
  bool _showJump = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final show = _scroll.offset > 400;
      if (show != _showJump) setState(() => _showJump = show);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Reversed list keeps the view pinned to the newest message.
    final reversed = widget.messages.reversed.toList();
    return Stack(
      children: [
        ListView.builder(
          controller: _scroll,
          reverse: true,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          itemCount: reversed.length,
          itemBuilder: (context, i) {
            final msg = reversed[i];
            final older = i + 1 < reversed.length ? reversed[i + 1] : null;
            final newer = i > 0 ? reversed[i - 1] : null;
            final showDay = older == null || !_DateHelpers.sameDay(older.createdAt, msg.createdAt);
            final groupedWithNewer =
                newer != null &&
                newer.senderId == msg.senderId &&
                _DateHelpers.sameDay(newer.createdAt, msg.createdAt);

            return Column(
              children: [
                if (showDay) _DayChip(date: msg.createdAt),
                _Bubble(message: msg, mine: msg.senderId == widget.myUid, tail: !groupedWithNewer),
              ],
            );
          },
        ),
        Positioned(
          right: 14,
          bottom: 12,
          child: AnimatedScale(
            scale: _showJump ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            child: FloatingActionButton.small(
              heroTag: null,
              tooltip: 'Jump to latest',
              onPressed: () => _scroll.animateTo(
                0,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
              ),
              child: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
          ),
        ),
      ],
    );
  }
}

class _DateHelpers {
  static bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DayChip extends StatelessWidget {
  final DateTime date;
  const _DayChip({required this.date});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(Fmt.dayHeader(date), style: theme.textTheme.labelSmall),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final MessageModel message;
  final bool mine;
  final bool tail;

  const _Bubble({required this.message, required this.mine, required this.tail});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bg = mine ? scheme.primary : scheme.surface;
    final fg = mine ? scheme.onPrimary : scheme.onSurface;
    const r = Radius.circular(18);
    const small = Radius.circular(5);

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: (MediaQuery.sizeOf(context).width * 0.75).clamp(0, 520)),
        child: Container(
          margin: EdgeInsets.only(top: 2, bottom: tail ? 8 : 2),
          padding: const EdgeInsets.fromLTRB(14, 9, 14, 7),
          decoration: BoxDecoration(
            color: bg,
            border: mine ? null : Border.all(color: scheme.outline),
            borderRadius: BorderRadius.only(
              topLeft: r,
              topRight: r,
              bottomLeft: mine || !tail ? r : small,
              bottomRight: !mine || !tail ? r : small,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message.text, style: theme.textTheme.bodyMedium?.copyWith(color: fg)),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Fmt.time(message.createdAt),
                    style: TextStyle(fontSize: 10.5, color: fg.withValues(alpha: 0.7)),
                  ),
                  if (mine) ...[
                    const SizedBox(width: 4),
                    Icon(
                      message.isPending ? Icons.schedule_rounded : Icons.done_rounded,
                      size: 13,
                      color: fg.withValues(alpha: 0.7),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  final String name;
  final List<String> replies;
  final ValueChanged<String> onReply;

  const _EmptyChat({required this.name, required this.replies, required this.onReply});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, shape: BoxShape.circle),
              child: Icon(Icons.waving_hand_rounded, size: 40, color: theme.colorScheme.onPrimaryContainer),
            ),
            const SizedBox(height: 12),
            Text(
              'Start the conversation with $name',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Be friendly, agree on a pickup time and meet in a public place.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [for (final r in replies) ActionChip(label: Text(r), onPressed: () => onReply(r))],
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;

  const _Composer({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outline)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 5,
                // Matches the 2000 character limit in firestore.rules.
                maxLength: 2000,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText: 'Write a message…',
                  counterText: '',
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final canSend = value.text.trim().isNotEmpty;
                return AnimatedScale(
                  scale: canSend ? 1 : 0.88,
                  duration: const Duration(milliseconds: 160),
                  child: IconButton.filled(
                    tooltip: 'Send',
                    onPressed: canSend ? onSend : null,
                    icon: const Icon(Icons.send_rounded),
                    style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
