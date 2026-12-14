import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/messaging/data/messaging_repository.dart';
import 'package:invest_bridge/features/messaging/domain/conversation_model.dart';
import 'package:invest_bridge/features/messaging/domain/message_model.dart';
import 'package:invest_bridge/features/messaging/providers/messaging_providers.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late ProviderContainer container;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    container = ProviderContainer(
      overrides: [
        messagingRepositoryProvider.overrideWithValue(
          MessagingRepository(fakeFirestore),
        ),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('messagingRepositoryProvider', () {
    test('should provide MessagingRepository instance', () {
      // Act
      final repository = container.read(messagingRepositoryProvider);

      // Assert
      expect(repository, isA<MessagingRepository>());
    });
  });

  group('conversationsProvider', () {
    test('should stream empty list when user has no conversations', () async {
      // Arrange
      const userId = 'user123';

      // Act & Assert
      final sub = container.listen(
        conversationsProvider(userId),
        (previous, next) {},
      );

      // Wait for initial load
      await Future.delayed(const Duration(milliseconds: 100));

      expect(sub.read().value, []);
    });

    test('should stream user conversations ordered by last message timestamp', () async {
      // Arrange
      const userId = 'user123';
      const otherUserId = 'user456';
      
      // Create two conversations with different timestamps
      final now = DateTime.now();
      final olderTime = now.subtract(const Duration(hours: 1));
      
      final conversation1 = Conversation(
        participantIds: [userId, otherUserId],
        proposalId: 'proposal1',
        lastMessageText: 'Hello',
        lastMessageTimestamp: olderTime,
        unreadCounts: {userId: 0, otherUserId: 0},
        createdAt: olderTime,
      );

      final conversation2 = Conversation(
        participantIds: [userId, 'user789'],
        proposalId: 'proposal2',
        lastMessageText: 'Hi there',
        lastMessageTimestamp: now,
        unreadCounts: {userId: 1, 'user789': 0},
        createdAt: now,
      );

      // Add conversations to Firestore
      await fakeFirestore
          .collection('conversations')
          .add(conversation1.toMap());
      await fakeFirestore
          .collection('conversations')
          .add(conversation2.toMap());

      // Act & Assert
      final sub = container.listen(
        conversationsProvider(userId),
        (previous, next) {},
      );

      // Wait for stream to populate
      await Future.delayed(const Duration(milliseconds: 100));

      final conversations = sub.read().value!;
      
      // Should have 2 conversations
      expect(conversations.length, 2);
      
      // Should be ordered by last message timestamp (most recent first)
      expect(conversations[0].lastMessageText, 'Hi there');
      expect(conversations[1].lastMessageText, 'Hello');
    });

    test('should only stream conversations where user is a participant', () async {
      // Arrange
      const userId = 'user123';
      
      final conversation1 = Conversation(
        participantIds: [userId, 'user456'],
        proposalId: 'proposal1',
        lastMessageText: 'Message 1',
        lastMessageTimestamp: DateTime.now(),
        unreadCounts: {userId: 0, 'user456': 0},
        createdAt: DateTime.now(),
      );

      // Conversation where userId is NOT a participant
      final conversation2 = Conversation(
        participantIds: ['user789', 'user456'],
        proposalId: 'proposal2',
        lastMessageText: 'Message 2',
        lastMessageTimestamp: DateTime.now(),
        unreadCounts: {'user789': 0, 'user456': 0},
        createdAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('conversations')
          .add(conversation1.toMap());
      await fakeFirestore
          .collection('conversations')
          .add(conversation2.toMap());

      // Act & Assert
      final sub = container.listen(
        conversationsProvider(userId),
        (previous, next) {},
      );

      // Wait for stream to populate
      await Future.delayed(const Duration(milliseconds: 100));

      final conversations = sub.read().value!;
      
      // Should only have 1 conversation (the one with userId as participant)
      expect(conversations.length, 1);
      expect(conversations[0].lastMessageText, 'Message 1');
    });

    test('should update stream when new conversation is created', () async {
      // Arrange
      const userId = 'user123';
      
      var emissionCount = 0;
      List<Conversation>? firstEmission;
      List<Conversation>? secondEmission;

      final sub = container.listen(
        conversationsProvider(userId),
        (previous, next) {
          emissionCount++;
          if (emissionCount == 1) {
            firstEmission = next.value;
          } else if (emissionCount == 2) {
            secondEmission = next.value;
          }
        },
      );

      // Wait for initial empty state
      await Future.delayed(const Duration(milliseconds: 100));

      // Act - Create a new conversation
      final conversation = Conversation(
        participantIds: [userId, 'user456'],
        proposalId: 'proposal1',
        lastMessageText: 'New message',
        lastMessageTimestamp: DateTime.now(),
        unreadCounts: {userId: 0, 'user456': 0},
        createdAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('conversations')
          .add(conversation.toMap());

      // Wait for stream to update
      await Future.delayed(const Duration(milliseconds: 100));

      // Assert
      expect(emissionCount, greaterThanOrEqualTo(2));
      expect(firstEmission, isEmpty); // Initial state
      expect(secondEmission!.length, 1); // After adding conversation
      expect(secondEmission![0].lastMessageText, 'New message');
    });
  });

  group('messagesProvider', () {
    test('should stream empty list when conversation has no messages', () async {
      // Arrange
      const conversationId = 'conversation123';

      // Create conversation without messages
      await fakeFirestore.collection('conversations').doc(conversationId).set({
        'participantIds': ['user1', 'user2'],
        'proposalId': 'proposal1',
        'lastMessageText': '',
        'lastMessageTimestamp': Timestamp.now(),
        'unreadCounts': {'user1': 0, 'user2': 0},
        'createdAt': Timestamp.now(),
      });

      // Act & Assert
      final sub = container.listen(
        messagesProvider(conversationId),
        (previous, next) {},
      );

      // Wait for initial load
      await Future.delayed(const Duration(milliseconds: 100));

      expect(sub.read().value, []);
    });

    test('should stream messages ordered chronologically', () async {
      // Arrange
      const conversationId = 'conversation123';
      const senderId = 'user123';

      // Create conversation
      await fakeFirestore.collection('conversations').doc(conversationId).set({
        'participantIds': [senderId, 'user456'],
        'proposalId': 'proposal1',
        'lastMessageText': 'Second message',
        'lastMessageTimestamp': Timestamp.now(),
        'unreadCounts': {senderId: 0, 'user456': 0},
        'createdAt': Timestamp.now(),
      });

      final now = DateTime.now();
      final olderTime = now.subtract(const Duration(minutes: 5));

      final message1 = Message(
        conversationId: conversationId,
        senderId: senderId,
        text: 'First message',
        timestamp: olderTime,
        readStatus: {senderId: true, 'user456': false},
      );

      final message2 = Message(
        conversationId: conversationId,
        senderId: 'user456',
        text: 'Second message',
        timestamp: now,
        readStatus: {senderId: false, 'user456': true},
      );

      // Add messages to Firestore
      await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .add(message1.toMap());
      await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .add(message2.toMap());

      // Act & Assert
      final sub = container.listen(
        messagesProvider(conversationId),
        (previous, next) {},
      );

      // Wait for stream to populate
      await Future.delayed(const Duration(milliseconds: 100));

      final messages = sub.read().value!;
      
      // Should have 2 messages
      expect(messages.length, 2);
      
      // Should be ordered chronologically (oldest first)
      expect(messages[0].text, 'First message');
      expect(messages[1].text, 'Second message');
    });

    test('should update stream when new message is sent', () async {
      // Arrange
      const conversationId = 'conversation123';
      const senderId = 'user123';

      // Create conversation
      await fakeFirestore.collection('conversations').doc(conversationId).set({
        'participantIds': [senderId, 'user456'],
        'proposalId': 'proposal1',
        'lastMessageText': '',
        'lastMessageTimestamp': Timestamp.now(),
        'unreadCounts': {senderId: 0, 'user456': 0},
        'createdAt': Timestamp.now(),
      });

      var emissionCount = 0;
      List<Message>? firstEmission;
      List<Message>? secondEmission;

      final sub = container.listen(
        messagesProvider(conversationId),
        (previous, next) {
          emissionCount++;
          if (emissionCount == 1) {
            firstEmission = next.value;
          } else if (emissionCount == 2) {
            secondEmission = next.value;
          }
        },
      );

      // Wait for initial empty state
      await Future.delayed(const Duration(milliseconds: 100));

      // Act - Send a new message
      final message = Message(
        conversationId: conversationId,
        senderId: senderId,
        text: 'New message',
        timestamp: DateTime.now(),
        readStatus: {senderId: true, 'user456': false},
      );

      await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .add(message.toMap());

      // Wait for stream to update
      await Future.delayed(const Duration(milliseconds: 100));

      // Assert
      expect(emissionCount, greaterThanOrEqualTo(2));
      expect(firstEmission, isEmpty); // Initial state
      expect(secondEmission!.length, 1); // After adding message
      expect(secondEmission![0].text, 'New message');
    });
  });

  group('unreadCountProvider', () {
    test('should return 0 when conversation has no unread messages', () async {
      // Arrange
      const conversationId = 'conversation123';
      const userId = 'user123';

      // Create conversation with 0 unread count
      final conversation = Conversation(
        participantIds: [userId, 'user456'],
        proposalId: 'proposal1',
        lastMessageText: 'Test message',
        lastMessageTimestamp: DateTime.now(),
        unreadCounts: {userId: 0, 'user456': 0},
        createdAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .set(conversation.toMap());

      // Act
      final params = UnreadCountParams(
        conversationId: conversationId,
        userId: userId,
      );
      final unreadCountFuture = container.read(unreadCountProvider(params).future);

      // Assert
      await expectLater(unreadCountFuture, completion(0));
    });

    test('should return correct unread count for user', () async {
      // Arrange
      const conversationId = 'conversation123';
      const userId = 'user123';
      const otherUserId = 'user456';

      // Create conversation with unread messages for userId
      final conversation = Conversation(
        participantIds: [userId, otherUserId],
        proposalId: 'proposal1',
        lastMessageText: 'Unread message',
        lastMessageTimestamp: DateTime.now(),
        unreadCounts: {userId: 3, otherUserId: 0}, // User has 3 unread messages
        createdAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .set(conversation.toMap());

      // Act
      final params = UnreadCountParams(
        conversationId: conversationId,
        userId: userId,
      );
      final unreadCountFuture = container.read(unreadCountProvider(params).future);

      // Assert
      await expectLater(unreadCountFuture, completion(3));
    });

    test('should return 0 when user has no unread messages in conversation with unread messages for other user', () async {
      // Arrange
      const conversationId = 'conversation123';
      const userId = 'user123';
      const otherUserId = 'user456';

      // Create conversation where other user has unread messages but not userId
      final conversation = Conversation(
        participantIds: [userId, otherUserId],
        proposalId: 'proposal1',
        lastMessageText: 'Message',
        lastMessageTimestamp: DateTime.now(),
        unreadCounts: {userId: 0, otherUserId: 5}, // Other user has 5 unread
        createdAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .set(conversation.toMap());

      // Act
      final params = UnreadCountParams(
        conversationId: conversationId,
        userId: userId,
      );
      final unreadCountFuture = container.read(unreadCountProvider(params).future);

      // Assert
      await expectLater(unreadCountFuture, completion(0));
    });
  });

  group('UnreadCountParams', () {
    test('should be equal when conversationId and userId match', () {
      // Arrange
      const params1 = UnreadCountParams(
        conversationId: 'conv123',
        userId: 'user123',
      );
      const params2 = UnreadCountParams(
        conversationId: 'conv123',
        userId: 'user123',
      );

      // Assert
      expect(params1, equals(params2));
      expect(params1.hashCode, equals(params2.hashCode));
    });

    test('should not be equal when conversationId differs', () {
      // Arrange
      const params1 = UnreadCountParams(
        conversationId: 'conv123',
        userId: 'user123',
      );
      const params2 = UnreadCountParams(
        conversationId: 'conv456',
        userId: 'user123',
      );

      // Assert
      expect(params1, isNot(equals(params2)));
    });

    test('should not be equal when userId differs', () {
      // Arrange
      const params1 = UnreadCountParams(
        conversationId: 'conv123',
        userId: 'user123',
      );
      const params2 = UnreadCountParams(
        conversationId: 'conv123',
        userId: 'user456',
      );

      // Assert
      expect(params1, isNot(equals(params2)));
    });
  });
}
