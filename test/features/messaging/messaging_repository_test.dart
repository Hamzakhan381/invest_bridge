import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/messaging/data/messaging_repository.dart';
import 'package:invest_bridge/features/messaging/domain/conversation_model.dart';
import 'package:invest_bridge/features/messaging/domain/message_model.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late MessagingRepository repository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    repository = MessagingRepository(fakeFirestore);
  });

  group('MessagingRepository - createConversation', () {
    test('should create a new conversation with correct data', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      // Act
      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Assert
      expect(conversationId, isNotEmpty);

      // Verify the conversation was created in Firestore
      final doc = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .get();

      expect(doc.exists, true);
      expect(doc.data()?['participantIds'], [userId1, userId2]);
      expect(doc.data()?['proposalId'], proposalId);
      expect(doc.data()?['lastMessageText'], '');
      expect(doc.data()?['unreadCounts'], {userId1: 0, userId2: 0});
    });

    test('should create conversation with current timestamp', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';
      final beforeCreate = DateTime.now();

      // Act
      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      final afterCreate = DateTime.now();

      // Assert
      final doc = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .get();

      final createdAt = (doc.data()?['createdAt'] as Timestamp).toDate();
      expect(
        createdAt.isAfter(beforeCreate.subtract(const Duration(seconds: 1))),
        true,
      );
      expect(createdAt.isBefore(afterCreate.add(const Duration(seconds: 1))), true);
    });
  });

  group('MessagingRepository - getExistingConversation', () {
    test('should return existing conversation when it exists', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      // Create a conversation first
      final createdId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Act
      final conversation = await repository.getExistingConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Assert
      expect(conversation, isNotNull);
      expect(conversation!.id, createdId);
      expect(conversation.participantIds, [userId1, userId2]);
      expect(conversation.proposalId, proposalId);
    });

    test('should return null when no conversation exists', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      // Act
      final conversation = await repository.getExistingConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Assert
      expect(conversation, isNull);
    });

    test('should return null for different proposal even with same users', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId1 = 'proposal789';
      const proposalId2 = 'proposal999';

      // Create conversation for proposalId1
      await repository.createConversation(userId1, userId2, proposalId1);

      // Act - check for proposalId2
      final conversation = await repository.getExistingConversation(
        userId1,
        userId2,
        proposalId2,
      );

      // Assert
      expect(conversation, isNull);
    });

    test('should work with users in reverse order', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      // Create conversation with user1, user2
      await repository.createConversation(userId1, userId2, proposalId);

      // Act - check with user2, user1 (reversed)
      final conversation = await repository.getExistingConversation(
        userId2,
        userId1,
        proposalId,
      );

      // Assert
      expect(conversation, isNotNull);
      expect(conversation!.participantIds, [userId1, userId2]);
    });
  });

  group('MessagingRepository - watchConversations', () {
    test('should stream conversations for a user', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      // Create a conversation
      await repository.createConversation(userId1, userId2, proposalId);

      // Act
      final stream = repository.watchConversations(userId1);

      // Assert
      await expectLater(
        stream,
        emits(predicate<List<Conversation>>((conversations) {
          return conversations.length == 1 &&
              conversations[0].participantIds.contains(userId1) &&
              conversations[0].participantIds.contains(userId2) &&
              conversations[0].proposalId == proposalId;
        })),
      );
    });

    test('should order conversations by last message timestamp descending', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const userId3 = 'investor789';

      // Create first conversation
      final conv1Id = await repository.createConversation(
        userId1,
        userId2,
        'proposal1',
      );

      // Wait a bit to ensure different timestamps
      await Future.delayed(const Duration(milliseconds: 10));

      // Create second conversation
      final conv2Id = await repository.createConversation(
        userId1,
        userId3,
        'proposal2',
      );

      // Act
      final stream = repository.watchConversations(userId1);

      // Assert - second conversation should be first (more recent)
      await expectLater(
        stream,
        emits(predicate<List<Conversation>>((conversations) {
          return conversations.length == 2 &&
              conversations[0].id == conv2Id &&
              conversations[1].id == conv1Id;
        })),
      );
    });

    test('should update stream when new message updates conversation', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Send a message to update the conversation
      final message = Message(
        conversationId: conversationId,
        senderId: userId1,
        text: 'Hello!',
        timestamp: DateTime.now(),
        readStatus: {userId1: true, userId2: false},
      );

      // Act
      await repository.sendMessage(conversationId, message);

      // Get the stream after sending the message
      final stream = repository.watchConversations(userId1);

      // Assert - stream should emit updated conversation
      await expectLater(
        stream,
        emits(predicate<List<Conversation>>((conversations) {
          return conversations.length == 1 &&
              conversations[0].lastMessageText == 'Hello!';
        })),
      );
    });
  });

  group('MessagingRepository - sendMessage', () {
    test('should add message to messages subcollection', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      final message = Message(
        conversationId: conversationId,
        senderId: userId1,
        text: 'Hello, interested investor!',
        timestamp: DateTime.now(),
        readStatus: {userId1: true, userId2: false},
      );

      // Act
      await repository.sendMessage(conversationId, message);

      // Assert
      final messagesSnapshot = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .get();

      expect(messagesSnapshot.docs.length, 1);
      expect(messagesSnapshot.docs[0].data()['senderId'], userId1);
      expect(messagesSnapshot.docs[0].data()['text'], 'Hello, interested investor!');
    });

    test('should update conversation last message and timestamp', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      final messageTimestamp = DateTime.now();
      final message = Message(
        conversationId: conversationId,
        senderId: userId1,
        text: 'Test message',
        timestamp: messageTimestamp,
        readStatus: {userId1: true, userId2: false},
      );

      // Act
      await repository.sendMessage(conversationId, message);

      // Assert
      final conversationDoc = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .get();

      expect(conversationDoc.data()?['lastMessageText'], 'Test message');
      
      final lastMessageTimestamp = 
          (conversationDoc.data()?['lastMessageTimestamp'] as Timestamp).toDate();
      
      // Check timestamps are close (within 1 second)
      expect(
        lastMessageTimestamp.difference(messageTimestamp).inSeconds.abs() < 1,
        true,
      );
    });

    test('should increment recipient unread count', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // User1 sends message to User2
      final message = Message(
        conversationId: conversationId,
        senderId: userId1,
        text: 'First message',
        timestamp: DateTime.now(),
        readStatus: {userId1: true, userId2: false},
      );

      // Act
      await repository.sendMessage(conversationId, message);

      // Assert - userId2 should have unread count of 1
      final conversationDoc = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .get();

      final unreadCounts = conversationDoc.data()?['unreadCounts'] as Map;
      expect(unreadCounts[userId2], 1);
      expect(unreadCounts[userId1], 0); // Sender's count unchanged
    });

    test('should increment unread count for multiple messages', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Act - send 3 messages
      for (int i = 0; i < 3; i++) {
        final message = Message(
          conversationId: conversationId,
          senderId: userId1,
          text: 'Message $i',
          timestamp: DateTime.now(),
          readStatus: {userId1: true, userId2: false},
        );
        await repository.sendMessage(conversationId, message);
      }

      // Assert - userId2 should have unread count of 3
      final conversationDoc = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .get();

      final unreadCounts = conversationDoc.data()?['unreadCounts'] as Map;
      expect(unreadCounts[userId2], 3);
    });

    test('should throw exception if conversation not found', () async {
      // Arrange
      const nonExistentId = 'fake-conversation-id';
      final message = Message(
        conversationId: nonExistentId,
        senderId: 'user123',
        text: 'Test',
        timestamp: DateTime.now(),
        readStatus: {'user123': true},
      );

      // Act & Assert
      expect(
        () => repository.sendMessage(nonExistentId, message),
        throwsException,
      );
    });
  });

  group('MessagingRepository - watchMessages', () {
    test('should stream messages for a conversation', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      final message = Message(
        conversationId: conversationId,
        senderId: userId1,
        text: 'Hello!',
        timestamp: DateTime.now(),
        readStatus: {userId1: true, userId2: false},
      );

      await repository.sendMessage(conversationId, message);

      // Act
      final stream = repository.watchMessages(conversationId);

      // Assert
      await expectLater(
        stream,
        emits(predicate<List<Message>>((messages) {
          return messages.length == 1 &&
              messages[0].senderId == userId1 &&
              messages[0].text == 'Hello!';
        })),
      );
    });

    test('should order messages by timestamp ascending', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Send multiple messages with slight delays
      final message1 = Message(
        conversationId: conversationId,
        senderId: userId1,
        text: 'First message',
        timestamp: DateTime.now(),
        readStatus: {userId1: true, userId2: false},
      );
      await repository.sendMessage(conversationId, message1);

      await Future.delayed(const Duration(milliseconds: 10));

      final message2 = Message(
        conversationId: conversationId,
        senderId: userId2,
        text: 'Second message',
        timestamp: DateTime.now(),
        readStatus: {userId1: false, userId2: true},
      );
      await repository.sendMessage(conversationId, message2);

      // Act
      final stream = repository.watchMessages(conversationId);

      // Assert - messages should be in chronological order
      await expectLater(
        stream,
        emits(predicate<List<Message>>((messages) {
          return messages.length == 2 &&
              messages[0].text == 'First message' &&
              messages[1].text == 'Second message';
        })),
      );
    });

    test('should update stream when new message is sent', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Send initial message
      final message1 = Message(
        conversationId: conversationId,
        senderId: userId1,
        text: 'First',
        timestamp: DateTime.now(),
        readStatus: {userId1: true, userId2: false},
      );
      await repository.sendMessage(conversationId, message1);

      // Wait a bit
      await Future.delayed(const Duration(milliseconds: 50));

      // Send second message
      final message2 = Message(
        conversationId: conversationId,
        senderId: userId2,
        text: 'Second',
        timestamp: DateTime.now(),
        readStatus: {userId1: false, userId2: true},
      );
      await repository.sendMessage(conversationId, message2);

      // Get the stream after sending messages
      final stream = repository.watchMessages(conversationId);

      // Assert - stream should emit current state with both messages
      await expectLater(
        stream,
        emits(predicate<List<Message>>((messages) => messages.length == 2)),
      );
    });
  });

  group('MessagingRepository - markMessagesAsRead', () {
    test('should update readStatus for unread messages', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // User1 sends message to User2
      final message = Message(
        conversationId: conversationId,
        senderId: userId1,
        text: 'Hello!',
        timestamp: DateTime.now(),
        readStatus: {userId1: true, userId2: false},
      );
      await repository.sendMessage(conversationId, message);

      // Act - User2 marks messages as read
      await repository.markMessagesAsRead(conversationId, userId2);

      // Assert
      final messagesSnapshot = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .get();

      final readStatus = messagesSnapshot.docs[0].data()['readStatus'] as Map;
      expect(readStatus[userId2], true);
    });

    test('should reset unread count to 0', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Send 3 messages
      for (int i = 0; i < 3; i++) {
        final message = Message(
          conversationId: conversationId,
          senderId: userId1,
          text: 'Message $i',
          timestamp: DateTime.now(),
          readStatus: {userId1: true, userId2: false},
        );
        await repository.sendMessage(conversationId, message);
      }

      // Verify unread count is 3
      var conversationDoc = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .get();
      var unreadCounts = conversationDoc.data()?['unreadCounts'] as Map;
      expect(unreadCounts[userId2], 3);

      // Act
      await repository.markMessagesAsRead(conversationId, userId2);

      // Assert
      conversationDoc = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .get();
      unreadCounts = conversationDoc.data()?['unreadCounts'] as Map;
      expect(unreadCounts[userId2], 0);
    });

    test('should mark multiple messages as read', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Send 5 messages
      for (int i = 0; i < 5; i++) {
        final message = Message(
          conversationId: conversationId,
          senderId: userId1,
          text: 'Message $i',
          timestamp: DateTime.now(),
          readStatus: {userId1: true, userId2: false},
        );
        await repository.sendMessage(conversationId, message);
      }

      // Act
      await repository.markMessagesAsRead(conversationId, userId2);

      // Assert - all messages should be marked as read for userId2
      final messagesSnapshot = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .get();

      for (final doc in messagesSnapshot.docs) {
        final readStatus = doc.data()['readStatus'] as Map;
        expect(readStatus[userId2], true);
      }
    });

    test('should not affect other user read status', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // User1 sends message
      final message = Message(
        conversationId: conversationId,
        senderId: userId1,
        text: 'Hello!',
        timestamp: DateTime.now(),
        readStatus: {userId1: true, userId2: false},
      );
      await repository.sendMessage(conversationId, message);

      // Act - User2 marks as read
      await repository.markMessagesAsRead(conversationId, userId2);

      // Assert - User1's read status should remain unchanged
      final messagesSnapshot = await fakeFirestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .get();

      final readStatus = messagesSnapshot.docs[0].data()['readStatus'] as Map;
      expect(readStatus[userId1], true); // Still true
      expect(readStatus[userId2], true); // Now true
    });
  });

  group('MessagingRepository - getUnreadMessageCount', () {
    test('should return correct unread count', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Send 3 messages from user1 to user2
      for (int i = 0; i < 3; i++) {
        final message = Message(
          conversationId: conversationId,
          senderId: userId1,
          text: 'Message $i',
          timestamp: DateTime.now(),
          readStatus: {userId1: true, userId2: false},
        );
        await repository.sendMessage(conversationId, message);
      }

      // Act
      final unreadCount = await repository.getUnreadMessageCount(
        conversationId,
        userId2,
      );

      // Assert
      expect(unreadCount, 3);
    });

    test('should return 0 when no unread messages', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Act
      final unreadCount = await repository.getUnreadMessageCount(
        conversationId,
        userId2,
      );

      // Assert
      expect(unreadCount, 0);
    });

    test('should return 0 after marking messages as read', () async {
      // Arrange
      const userId1 = 'entrepreneur123';
      const userId2 = 'investor456';
      const proposalId = 'proposal789';

      final conversationId = await repository.createConversation(
        userId1,
        userId2,
        proposalId,
      );

      // Send messages
      for (int i = 0; i < 2; i++) {
        final message = Message(
          conversationId: conversationId,
          senderId: userId1,
          text: 'Message $i',
          timestamp: DateTime.now(),
          readStatus: {userId1: true, userId2: false},
        );
        await repository.sendMessage(conversationId, message);
      }

      // Mark as read
      await repository.markMessagesAsRead(conversationId, userId2);

      // Act
      final unreadCount = await repository.getUnreadMessageCount(
        conversationId,
        userId2,
      );

      // Assert
      expect(unreadCount, 0);
    });

    test('should throw exception if conversation not found', () async {
      // Arrange
      const nonExistentId = 'fake-conversation-id';
      const userId = 'user123';

      // Act & Assert
      expect(
        () => repository.getUnreadMessageCount(nonExistentId, userId),
        throwsException,
      );
    });
  });
}
