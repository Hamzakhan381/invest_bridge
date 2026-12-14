# Messaging Providers

This directory contains Riverpod providers for the messaging feature, enabling real-time chat functionality between entrepreneurs and investors.

## Overview

The messaging providers expose four main providers:

1. **messagingRepositoryProvider** - Provides the MessagingRepository instance
2. **conversationsProvider** - Streams user's conversations in real-time
3. **messagesProvider** - Streams messages for a specific conversation
4. **unreadCountProvider** - Provides unread message count for conversations

## Requirements Validated

- **Requirement 18.1**: Conversation List - Display conversations with unread counts
- **Requirement 18.2**: Conversation List - Real-time updates via Firestore streams
- **Requirement 19.1**: Real-Time Chat - Message streaming and updates
- **Requirement 19.3**: Real-Time Chat - Send and receive messages in real time

## Usage Examples

### 1. Displaying User's Conversations

```dart
class ConversationListScreen extends ConsumerWidget {
  final String userId;

  const ConversationListScreen({required this.userId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversationsAsync = ref.watch(conversationsProvider(userId));

    return conversationsAsync.when(
      data: (conversations) {
        if (conversations.isEmpty) {
          return const Center(child: Text('No conversations yet.'));
        }
        return ListView.builder(
          itemCount: conversations.length,
          itemBuilder: (context, index) {
            final conversation = conversations[index];
            return ConversationTile(conversation: conversation);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }
}
```

### 2. Displaying Messages in a Chat Screen

```dart
class ChatScreen extends ConsumerWidget {
  final String conversationId;

  const ChatScreen({required this.conversationId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messagesAsync = ref.watch(messagesProvider(conversationId));

    return messagesAsync.when(
      data: (messages) {
        return ListView.builder(
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[index];
            return MessageBubble(message: message);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }
}
```

### 3. Displaying Unread Count Badge

```dart
class ConversationTile extends ConsumerWidget {
  final Conversation conversation;

  const ConversationTile({required this.conversation, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);
    final unreadCountAsync = ref.watch(
      unreadCountProvider(UnreadCountParams(
        conversationId: conversation.id!,
        userId: userId,
      ))
    );

    return ListTile(
      title: Text('Conversation'),
      trailing: unreadCountAsync.when(
        data: (count) => count > 0
            ? Badge(
                label: Text('$count'),
                child: const Icon(Icons.message),
              )
            : const Icon(Icons.message),
        loading: () => const SizedBox.shrink(),
        error: (_, __) => const SizedBox.shrink(),
      ),
    );
  }
}
```

### 4. Sending a Message

```dart
class ChatInput extends ConsumerWidget {
  final String conversationId;
  final String userId;
  final TextEditingController controller;

  const ChatInput({
    required this.conversationId,
    required this.userId,
    required this.controller,
    super.key,
  });

  Future<void> _sendMessage(WidgetRef ref) async {
    final text = controller.text.trim();
    if (text.isEmpty) return;

    final repository = ref.read(messagingRepositoryProvider);
    final message = Message(
      conversationId: conversationId,
      senderId: userId,
      text: text,
      timestamp: DateTime.now(),
      readStatus: {
        userId: true,
        // Other participant will be marked as unread
      },
    );

    try {
      await repository.sendMessage(conversationId, message);
      controller.clear();
    } catch (e) {
      // Handle error
      print('Failed to send message: $e');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'Type a message...',
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.send),
          onPressed: () => _sendMessage(ref),
        ),
      ],
    );
  }
}
```

## Provider Details

### conversationsProvider

**Type**: `StreamProvider.autoDispose.family<List<Conversation>, String>`

**Parameters**:
- `userId` (String): The authenticated user's ID

**Returns**: Stream of conversations ordered by last message timestamp (most recent first)

**Auto-updates when**:
- New conversations are created
- Messages are sent (updates lastMessageTimestamp)
- Messages are marked as read (updates unreadCounts)

### messagesProvider

**Type**: `StreamProvider.autoDispose.family<List<Message>, String>`

**Parameters**:
- `conversationId` (String): The conversation ID to fetch messages for

**Returns**: Stream of messages ordered chronologically (oldest first)

**Auto-updates when**:
- New messages are sent to the conversation

### unreadCountProvider

**Type**: `FutureProvider.autoDispose.family<int, UnreadCountParams>`

**Parameters**:
- `params` (UnreadCountParams): Contains conversationId and userId

**Returns**: Future that resolves to the number of unread messages

**Note**: This is a Future provider, not a Stream. For real-time updates, use the conversation's unreadCounts map from conversationsProvider.

## Testing

All providers are fully tested in `messaging_providers_test.dart`. Tests cover:
- Empty states
- Real-time stream updates
- Filtering by user
- Unread count calculations
- UnreadCountParams equality

Run tests with:
```bash
flutter test test/features/messaging/messaging_providers_test.dart
```

## Architecture Notes

- All providers use `autoDispose` to automatically clean up when no longer needed
- `family` modifier allows parameterization (userId, conversationId)
- StreamProviders provide real-time updates via Firestore streams
- The repository layer abstracts all Firestore operations
