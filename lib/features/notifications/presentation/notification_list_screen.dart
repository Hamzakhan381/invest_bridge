import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/error_display.dart';
import '../../auth/providers/auth_providers.dart';
import '../../entrepreneur/presentation/interest_request_list_screen.dart';
import '../../investor/presentation/sent_requests_screen.dart';
import '../../messaging/presentation/chat_screen.dart';
import '../../messaging/providers/messaging_providers.dart';
import '../../proposals/presentation/proposal_detail_screen.dart';
import '../../proposals/providers/proposal_providers.dart';
import '../domain/notification_model.dart';
import '../providers/notification_providers.dart';

/// Displays real-time in-app notifications for the authenticated user.
class NotificationListScreen extends ConsumerWidget {
  const NotificationListScreen({super.key});

  IconData _iconForType(String type) {
    switch (type) {
      case 'interest_request':
        return Icons.handshake_outlined;
      case 'request_accepted':
        return Icons.check_circle_outline;
      case 'request_rejected':
        return Icons.cancel_outlined;
      case 'new_message':
        return Icons.chat_bubble_outline;
      default:
        return Icons.notifications_outlined;
    }
  }

  Future<void> _handleTap(
    BuildContext context,
    WidgetRef ref,
    AppNotification notification,
  ) async {
    final repo = ref.read(notificationRepositoryProvider);
    if (notification.id != null && !notification.isRead) {
      try {
        await repo.markAsRead(notification.id!);
      } catch (_) {
        // Non-fatal: continue navigating even if marking read fails.
      }
    }

    if (!context.mounted) return;
    final relatedId = notification.relatedId;
    final currentUser = ref.read(currentUserProvider).valueOrNull;

    if (notification.type == 'new_message' &&
        relatedId != null &&
        relatedId.isNotEmpty) {
      try {
        final conv = await ref
            .read(messagingRepositoryProvider)
            .getConversationById(relatedId);
        if (!context.mounted) return;
        if (conv == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('This conversation is no longer available.'),
            ),
          );
          return;
        }
        final router = GoRouter.maybeOf(context);
        if (router != null && currentUser != null) {
          final prefix = currentUser.role == 'entrepreneur'
              ? '/entrepreneur/conversations'
              : '/investor/conversations';
          router.push('$prefix/$relatedId', extra: conv);
        } else {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChatScreen(
                conversationId: relatedId,
                initialConversation: conv,
              ),
            ),
          );
        }
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open this conversation.'),
          ),
        );
      }
      return;
    }

    if ((notification.type == 'interest_request' ||
            notification.type == 'request_accepted' ||
            notification.type == 'request_rejected') &&
        relatedId != null &&
        relatedId.isNotEmpty) {
      // Check if relatedId is a proposal ID.
      try {
        await ref.read(proposalRepositoryProvider).getProposal(relatedId);
        if (!context.mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ProposalDetailScreen(proposalId: relatedId),
          ),
        );
        return;
      } catch (_) {
        // Fall back to role request list screen or show unavailable below.
      }

      if (!context.mounted) return;
      if (notification.type == 'interest_request') {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const InterestRequestListScreen(),
          ),
        );
        return;
      }
      if (currentUser?.role == 'investor') {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const SentRequestsScreen(),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The referenced proposal is no longer available.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);
    final notificationsAsync = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (userId != null && unreadCount > 0)
            TextButton(
              key: const Key('mark_all_read_button'),
              onPressed: () async {
                try {
                  await ref
                      .read(notificationRepositoryProvider)
                      .markAllAsRead(userId);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to mark all as read: $e'),
                      ),
                    );
                  }
                }
              },
              child: const Text('Mark All as Read'),
            ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorDisplay(
          message: 'Failed to load notifications. Please try again.',
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
        data: (notifications) {
          final sorted = [...notifications]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          if (sorted.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_none,
                      size: 64,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No notifications yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Updates on proposals, interest requests, and messages will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          final colorScheme = Theme.of(context).colorScheme;
          return ListView.separated(
            itemCount: sorted.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final notification = sorted[index];
              final isUnread = !notification.isRead;
              final tileColor = isUnread
                  ? colorScheme.primaryContainer.withValues(alpha: 0.25)
                  : Colors.transparent;

              return FadeSlideIn(
                index: index,
                child: Material(
                  key: Key('notification_tile_${notification.id ?? index}'),
                  color: tileColor,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isUnread
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHighest,
                      child: Icon(
                        _iconForType(notification.type),
                        color: isUnread
                            ? colorScheme.onPrimary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    title: Text(
                      notification.title,
                      style: TextStyle(
                        fontWeight:
                            isUnread ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 2),
                        Text(notification.body),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat.yMMMd()
                              .add_jm()
                              .format(notification.createdAt),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    trailing: isUnread
                        ? Icon(
                            Icons.circle,
                            size: 10,
                            color: colorScheme.primary,
                          )
                        : null,
                    onTap: () => _handleTap(context, ref, notification),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
