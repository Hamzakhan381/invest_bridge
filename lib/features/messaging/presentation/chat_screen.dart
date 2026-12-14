import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/error_display.dart';
import '../../auth/providers/auth_providers.dart';
import '../domain/conversation_model.dart';
import '../domain/message_model.dart';
import '../providers/messaging_providers.dart';

/// Real-time chat screen for a single conversation between two participants.
class ChatScreen extends ConsumerStatefulWidget {
  final String conversationId;
  final Conversation? initialConversation;

  const ChatScreen({
    super.key,
    required this.conversationId,
    this.initialConversation,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _markedInitialRead = false;
  int _lastMessageCount = 0;
  bool _isSending = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _markAsRead(String userId) async {
    if (userId.isEmpty) return;
    try {
      await ref
          .read(messagingRepositoryProvider)
          .markMessagesAsRead(widget.conversationId, userId);
    } catch (_) {
      // Best-effort read receipt update.
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSend(String currentUserId) async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    try {
      await ref.read(sendMessageNotifierProvider.notifier).sendMessage(
            conversationId: widget.conversationId,
            senderId: currentUserId,
            text: text,
          );
      if (mounted) {
        _messageController.clear();
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send message: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.watch(currentUserIdProvider);
    if (currentUserId == null || currentUserId.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: const Center(child: Text('Please sign in to access chat.')),
      );
    }

    final conversationAsync = widget.initialConversation != null
        ? AsyncValue.data(widget.initialConversation)
        : ref.watch(conversationByIdProvider(widget.conversationId));

    return conversationAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: ErrorDisplay(
          message: 'Failed to load conversation.',
          onRetry: () =>
              ref.invalidate(conversationByIdProvider(widget.conversationId)),
        ),
      ),
      data: (conversation) {
        if (conversation == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Chat')),
            body: const Center(child: Text('Conversation not found.')),
          );
        }

        // Security guard: ensure current user is a participant (Req 19.8).
        if (!conversation.participantIds.contains(currentUserId)) {
          return Scaffold(
            appBar: AppBar(title: const Text('Chat')),
            body: const Center(
              child: Text('You are not authorized to view this conversation.'),
            ),
          );
        }

        final otherUserId = conversation.participantIds.firstWhere(
          (id) => id != currentUserId,
          orElse: () => currentUserId,
        );
        final otherUser = ref.watch(userByIdProvider(otherUserId)).valueOrNull;
        final photoUrl =
            ref.watch(participantPhotoUrlProvider(otherUserId)).valueOrNull;
        final title = otherUser?.fullName.isNotEmpty == true
            ? otherUser!.fullName
            : 'Conversation';

        if (!_markedInitialRead) {
          _markedInitialRead = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _markAsRead(currentUserId);
          });
        }

        final messagesAsync =
            ref.watch(messagesStreamProvider(widget.conversationId));

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                      ? NetworkImage(photoUrl)
                      : null,
                  child: (photoUrl == null || photoUrl.isEmpty)
                      ? Text(title[0].toUpperCase())
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: messagesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => ErrorDisplay(
                    message: 'Failed to load messages.',
                    onRetry: () => ref.invalidate(
                      messagesStreamProvider(widget.conversationId),
                    ),
                  ),
                  data: (messages) {
                    final ordered = [...messages]
                      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

                    if (ordered.length != _lastMessageCount) {
                      final hasNewFromOther = ordered.length > _lastMessageCount &&
                          ordered.isNotEmpty &&
                          ordered.last.senderId != currentUserId;
                      _lastMessageCount = ordered.length;
                      _scrollToBottom();
                      if (hasNewFromOther) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          _markAsRead(currentUserId);
                        });
                      }
                    }

                    if (ordered.isEmpty) {
                      return const Center(
                        child: Text(
                          'Say hello to start the conversation!',
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }

                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                      itemCount: ordered.length,
                      itemBuilder: (context, index) {
                        final msg = ordered[index];
                        final isMine = msg.senderId == currentUserId;
                        return FadeSlideIn(
                          key: ValueKey('anim_msg_${msg.id ?? index}'),
                          index: index.clamp(0, 4),
                          beginOffset: Offset(isMine ? 14 : -14, 6),
                          duration: const Duration(milliseconds: 240),
                          child: _MessageBubble(
                            message: msg,
                            isMine: isMine,
                            otherUserId: otherUserId,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('chat_message_input'),
                          controller: _messageController,
                          maxLength: maxMessageLength,
                          maxLines: 4,
                          minLines: 1,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _handleSend(currentUserId),
                          decoration: const InputDecoration(
                            hintText: 'Type a message...',
                            counterText: '',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        key: const Key('chat_send_button'),
                        onPressed:
                            _isSending ? null : () => _handleSend(currentUserId),
                        icon: _isSending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final Message message;
  final bool isMine;
  final String otherUserId;

  const _MessageBubble({
    required this.message,
    required this.isMine,
    required this.otherUserId,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bubbleColor =
        isMine ? colorScheme.primary : colorScheme.surfaceContainerHighest;
    final textColor =
        isMine ? colorScheme.onPrimary : colorScheme.onSurfaceVariant;
    final isReadByOther = message.readStatus[otherUserId] == true;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        key: Key('message_bubble_${message.id ?? message.timestamp.millisecondsSinceEpoch}'),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(color: textColor, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat.jm().format(message.timestamp),
                  style: TextStyle(
                    color: textColor.withValues(alpha: 0.75),
                    fontSize: 11,
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    isReadByOther ? Icons.done_all : Icons.done,
                    size: 14,
                    color: textColor.withValues(alpha: 0.8),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
