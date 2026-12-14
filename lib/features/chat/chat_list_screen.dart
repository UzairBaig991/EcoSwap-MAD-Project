import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/chat_model.dart';
import '../../data/providers.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chats = ref.watch(chatsProvider);
    final uid = ref.watch(currentUidProvider) ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: chats.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(chatsProvider)),
        data: (all) {
          // Hide conversations someone opened with you but never wrote in.
          final chats = all.where((c) => c.lastMessage.isNotEmpty || c.lastMessageSenderId == uid).toList();
          if (chats.isEmpty) {
            return EmptyState(
              icon: Icons.forum_outlined,
              title: 'No conversations yet',
              message: 'When you message someone about an item, the chat will appear here.',
              actionLabel: 'Browse items',
              onAction: () => context.go('/'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: chats.length,
            separatorBuilder: (_, _) => const Divider(indent: 88, height: 1),
            itemBuilder: (context, i) => FadeSlideIn(
              key: ValueKey(chats[i].id),
              delay: Duration(milliseconds: 30 * (i % 10)),
              child: _ChatTile(chat: chats[i], myUid: uid),
            ),
          );
        },
      ),
    );
  }
}

class _ChatTile extends ConsumerWidget {
  final ChatModel chat;
  final String myUid;

  const _ChatTile({required this.chat, required this.myUid});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final otherId = chat.otherUserId(myUid);
    final other = ref.watch(userProvider(otherId)).value;
    final name = other?.displayName ?? chat.otherUserName(myUid);
    final unread = chat.unreadFor(myUid);
    final cover = ref.watch(listingProvider(chat.listingId)).value?.coverImage ?? chat.listingImage;
    final preview = chat.lastMessage.isEmpty
        ? 'Say hello 👋'
        : (chat.lastMessageSenderId == myUid ? 'You: ${chat.lastMessage}' : chat.lastMessage);

    return InkWell(
      onTap: () => context.push('/chat/${chat.id}'),
      child: Ink(
        color: unread > 0 ? scheme.primaryContainer.withValues(alpha: 0.35) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 58,
                height: 58,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    UserAvatar(photoUrl: other?.photoUrl ?? chat.otherUserPhoto(myUid), name: name, size: 54),
                    // The item being discussed, as a small thumbnail.
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: scheme.surface, width: 2),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: AppImage(cover, width: 24, height: 24, cacheWidth: 80),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          Fmt.chatTime(chat.lastMessageAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: unread > 0 ? scheme.primary : scheme.onSurfaceVariant,
                            fontWeight: unread > 0 ? FontWeight.w700 : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      chat.listingTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: unread > 0 ? scheme.onSurface : scheme.onSurfaceVariant,
                              fontWeight: unread > 0 ? FontWeight.w600 : null,
                            ),
                          ),
                        ),
                        if (unread > 0)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              unread > 99 ? '99+' : '$unread',
                              style: TextStyle(
                                color: scheme.onPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
