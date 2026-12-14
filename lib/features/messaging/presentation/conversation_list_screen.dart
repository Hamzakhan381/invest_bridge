import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/error_display.dart';
import '../../auth/domain/user_model.dart';
import '../../auth/providers/auth_providers.dart';
import '../domain/conversation_model.dart';
import '../providers/messaging_providers.dart';
import 'chat_screen.dart';

/// Displays the authenticated user's conversations in real time, ordered by
/// last message timestamp descending.
class ConversationListScreen extends ConsumerWidget {
  const ConversationListScreen({super.key});

  String _truncateMessage(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) {
      return 'No messages yet';
    }
    if (normalized.length <= 60) {
      return normalized;
    }
    return '${normalized.substring(0, 60)}...';
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final isToday = now.year == timestamp.year &&
        now.month == timestamp.month &&
        now.day == timestamp.day;
    if (isToday) {
      return DateFormat.jm().format(timestamp);
    }
    return DateFormat.MMMd().format(timestamp);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);
    final currentUser = ref.watch(currentUserProvider).valueOrNull;

    if (userId == null || userId.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Messages')),
        body: const Center(
          child: Text('Please sign in to view your conversations.'),
        ),
      );
    }

    final conversationsAsync = ref.watch(conversationsProvider(userId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
      ),
      body: conversationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorDisplay(
          message: 'Failed to load conversations. Please try again.',
          onRetry: () => ref.invalidate(conversationsProvider(userId)),
        ),
        data: (conversations) {
          final sorted = [...conversations]..sort(
              (a, b) =>
                  b.lastMessageTimestamp.compareTo(a.lastMessageTimestamp),
            );

          if (sorted.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 64,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No conversations yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Accepted interest requests will start a conversation here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            itemCount: sorted.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final conversation = sorted[index];
              final otherUserId = conversation.participantIds.firstWhere(
                (id) => id != userId,
                orElse: () => userId,
              );
              final unreadCount = conversation.unreadCounts[userId] ?? 0;

              return FadeSlideIn(
                index: index,
                child: _ConversationTile(
                  conversation: conversation,
                  otherUserId: otherUserId,
                  unreadCount: unreadCount,
                  truncatedMessage: _truncateMessage(conversation.lastMessageText),
                  formattedTime: _formatTimestamp(
                    conversation.lastMessageTimestamp,
                  ),
                  onTap: () {
                    final id = conversation.id;
                    if (id == null) return;
                    final router = GoRouter.maybeOf(context);
                    if (router != null && currentUser != null) {
                      final prefix = currentUser.role == 'entrepreneur'
                          ? '/entrepreneur/conversations'
                          : '/investor/conversations';
                      router.push('$prefix/$id', extra: conversation);
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ChatScreen(
                            conversationId: id,
                            initialConversation: conversation,
                          ),
                        ),
                      );
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ConversationTile extends ConsumerWidget {
  final Conversation conversation;
  final String otherUserId;
  final int unreadCount;
  final String truncatedMessage;
  final String formattedTime;
  final VoidCallback onTap;

  const _ConversationTile({
    required this.conversation,
    required this.otherUserId,
    required this.unreadCount,
    required this.truncatedMessage,
    required this.formattedTime,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userByIdProvider(otherUserId));
    final photoUrl = ref.watch(participantPhotoUrlProvider(otherUserId)).valueOrNull;
    final User? otherUser = userAsync.valueOrNull;
    final displayName = otherUser?.fullName.isNotEmpty == true
        ? otherUser!.fullName
        : 'Participant';

    return ListTile(
      leading: CircleAvatar(
        backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
            ? NetworkImage(photoUrl)
            : null,
        child: (photoUrl == null || photoUrl.isEmpty)
            ? Text(
                displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
              )
            : null,
      ),
      title: Text(
        displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.w500,
        ),
      ),
      subtitle: Text(
        truncatedMessage,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: unreadCount > 0 ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formattedTime,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (unreadCount > 0) ...[
            const SizedBox(height: 4),
            Container(
              key: Key('unread_badge_${conversation.id}'),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$unreadCount',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
      onTap: onTap,
    );
  }
}
