import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/messaging_repository.dart';
import '../domain/conversation_model.dart';
import '../domain/message_model.dart';

/// Provider for MessagingRepository instance
/// 
/// **Validates: Requirement 19.1**
/// 
/// This provider creates and provides access to the MessagingRepository
/// which handles all messaging-related data operations.
final messagingRepositoryProvider = Provider<MessagingRepository>((ref) {
  return MessagingRepository(ref.watch(firebaseFirestoreProvider));
});

/// Provider that streams the authenticated user's conversations
/// 
/// **Validates: Requirements 18.1, 18.2**
/// 
/// This provider requires [userId] parameter to identify which user's
/// conversations to stream. It returns a Stream of conversations ordered
/// by last message timestamp (most recent first).
/// 
/// The stream automatically updates when:
/// - New conversations are created
/// - Messages are sent (updates lastMessageTimestamp)
/// - Messages are marked as read (updates unreadCounts)
/// 
/// Usage:
/// ```dart
/// final conversationsAsync = ref.watch(conversationsProvider(userId));
/// conversationsAsync.when(
///   data: (conversations) => ListView(...),
///   loading: () => CircularProgressIndicator(),
///   error: (error, stack) => ErrorWidget(error),
/// );
/// ```
final conversationsProvider = StreamProvider.autoDispose
    .family<List<Conversation>, String>((ref, userId) {
  final repository = ref.watch(messagingRepositoryProvider);
  return repository.watchConversations(userId);
});

/// Provider that streams messages for a specific conversation
/// 
/// **Validates: Requirements 19.1, 19.3**
/// 
/// This provider requires [conversationId] parameter to identify which
/// conversation's messages to stream. It returns a Stream of messages
/// ordered chronologically (oldest first) for natural chat display.
/// 
/// The stream automatically updates when new messages are sent to the conversation.
/// 
/// Usage:
/// ```dart
/// final messagesAsync = ref.watch(messagesProvider(conversationId));
/// messagesAsync.when(
///   data: (messages) => ListView(...),
///   loading: () => CircularProgressIndicator(),
///   error: (error, stack) => ErrorWidget(error),
/// );
/// ```
final messagesProvider = StreamProvider.autoDispose
    .family<List<Message>, String>((ref, conversationId) {
  final repository = ref.watch(messagingRepositoryProvider);
  return repository.watchMessages(conversationId);
});

/// Provider that gets the unread message count for a conversation
/// 
/// **Validates: Requirement 18.1**
/// 
/// This provider requires [UnreadCountParams] containing both the
/// conversationId and userId. It returns a Future that resolves to
/// the number of unread messages in the conversation for that user.
/// 
/// Usage:
/// ```dart
/// final unreadCountAsync = ref.watch(
///   unreadCountProvider(UnreadCountParams(
///     conversationId: conversationId,
///     userId: userId,
///   ))
/// );
/// unreadCountAsync.when(
///   data: (count) => Badge(label: Text('$count')),
///   loading: () => SizedBox.shrink(),
///   error: (error, stack) => SizedBox.shrink(),
/// );
/// ```
final unreadCountProvider = FutureProvider.autoDispose
    .family<int, UnreadCountParams>((ref, params) async {
  final repository = ref.watch(messagingRepositoryProvider);
  return repository.getUnreadMessageCount(params.conversationId, params.userId);
});

/// Parameters for the unreadCountProvider
/// 
/// Contains the conversation ID and user ID needed to fetch unread count.
class UnreadCountParams {
  final String conversationId;
  final String userId;

  const UnreadCountParams({
    required this.conversationId,
    required this.userId,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UnreadCountParams &&
        other.conversationId == conversationId &&
        other.userId == userId;
  }

  @override
  int get hashCode => conversationId.hashCode ^ userId.hashCode;
}

/// Stream provider watching the authenticated user's conversations.
final conversationsStreamProvider =
    StreamProvider.autoDispose<List<Conversation>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null || userId.isEmpty) {
    return Stream.value(const []);
  }
  return ref.watch(messagingRepositoryProvider).watchConversations(userId);
});

/// Family stream provider alias for messages in a specific conversation.
final messagesStreamProvider = StreamProvider.autoDispose
    .family<List<Message>, String>((ref, conversationId) {
  return ref.watch(messagingRepositoryProvider).watchMessages(conversationId);
});

/// Provider fetching conversation metadata by ID.
final conversationByIdProvider = FutureProvider.autoDispose
    .family<Conversation?, String>((ref, conversationId) async {
  return ref
      .watch(messagingRepositoryProvider)
      .getConversationById(conversationId);
});

/// Best-effort lookup for a participant's profile photo URL from profile docs.
final participantPhotoUrlProvider = FutureProvider.autoDispose
    .family<String?, String>((ref, userId) async {
  try {
    final user = await ref.watch(userByIdProvider(userId).future);
    if (user == null) return null;
    final firestore = ref.watch(firebaseFirestoreProvider);
    final collection = user.role == 'entrepreneur'
        ? 'entrepreneurProfiles'
        : user.role == 'investor'
            ? 'investorProfiles'
            : null;
    if (collection == null) return null;
    final doc = await firestore.collection(collection).doc(userId).get();
    return doc.data()?['profilePhotoUrl'] as String?;
  } catch (_) {
    return null;
  }
});

/// AsyncNotifier for sending messages in a conversation (Req 19.3, 19.6).
class SendMessageNotifier extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Sends a text message inside [conversationId] from [senderId].
  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Message cannot be empty.');
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(messagingRepositoryProvider);
      final message = Message(
        conversationId: conversationId,
        senderId: senderId,
        text: trimmed,
        timestamp: DateTime.now(),
        readStatus: {senderId: true},
      );
      await repository.sendMessage(conversationId, message);
    });

    if (state.hasError) {
      throw state.error!;
    }
  }
}

/// Provider for [SendMessageNotifier].
final sendMessageNotifierProvider =
    AutoDisposeAsyncNotifierProvider<SendMessageNotifier, void>(
  SendMessageNotifier.new,
);
