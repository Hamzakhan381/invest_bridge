import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../notifications/domain/notification_model.dart';
import '../domain/conversation_model.dart';
import '../domain/message_model.dart';

/// Repository for managing conversations and messages in Firestore
/// 
/// Handles all messaging-related data operations including creating conversations,
/// sending messages, and tracking read status.
/// 
/// **Validates: Requirements 12.4, 18.2, 18.4, 19.3, 19.6, 19.7**
class MessagingRepository {
  final FirebaseFirestore _firestore;

  /// Collection name for conversations in Firestore
  static const String conversationsCollection = 'conversations';
  
  /// Subcollection name for messages within a conversation
  static const String messagesSubcollection = 'messages';

  MessagingRepository(this._firestore);

  /// Creates a new conversation between two users for a specific proposal
  /// 
  /// **Validates: Requirement 12.4**
  /// 
  /// [userId1] - First participant's user ID (typically entrepreneur)
  /// [userId2] - Second participant's user ID (typically investor)
  /// [proposalId] - The proposal ID this conversation is related to
  /// 
  /// Returns the ID of the created conversation document
  /// 
  /// Throws [FirebaseException] if the Firestore write fails
  Future<String> createConversation(
    String userId1,
    String userId2,
    String proposalId,
  ) async {
    try {
      final now = DateTime.now();
      
      // Create conversation with both participants
      final conversation = Conversation(
        participantIds: [userId1, userId2],
        proposalId: proposalId,
        lastMessageText: '',
        lastMessageTimestamp: now,
        unreadCounts: {
          userId1: 0,
          userId2: 0,
        },
        createdAt: now,
      );

      final docRef = await _firestore
          .collection(conversationsCollection)
          .add(conversation.toMap());

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create conversation: $e');
    }
  }

  /// Checks if a conversation already exists between two users for a proposal
  /// 
  /// **Validates: Requirement 12.4**
  /// 
  /// [userId1] - First participant's user ID
  /// [userId2] - Second participant's user ID
  /// [proposalId] - The proposal ID to check for
  /// 
  /// Returns the existing Conversation if found, null otherwise
  /// 
  /// Throws [FirebaseException] if the Firestore query fails
  Future<Conversation?> getExistingConversation(
    String userId1,
    String userId2,
    String proposalId,
  ) async {
    try {
      // Query for a conversation with both participants and the proposal ID
      final querySnapshot = await _firestore
          .collection(conversationsCollection)
          .where('participantIds', arrayContains: userId1)
          .where('proposalId', isEqualTo: proposalId)
          .get();

      // Check if any conversation has both participants
      for (final doc in querySnapshot.docs) {
        final conversation = Conversation.fromMap(doc.data(), doc.id);
        if (conversation.participantIds.contains(userId2)) {
          return conversation;
        }
      }

      return null;
    } catch (e) {
      throw Exception('Failed to check for existing conversation: $e');
    }
  }

  /// Returns a stream of conversations for a user, ordered by last message timestamp
  /// 
  /// **Validates: Requirements 18.2, 18.4**
  /// 
  /// [userId] - The user ID to get conversations for
  /// 
  /// Returns a stream of list of conversations, updated in real-time
  /// 
  /// The stream automatically updates when:
  /// - New conversations are created
  /// - Messages are sent (updates lastMessageTimestamp)
  /// - Messages are marked as read (updates unreadCounts)
  Stream<List<Conversation>> watchConversations(String userId) {
    try {
      return _firestore
          .collection(conversationsCollection)
          .where('participantIds', arrayContains: userId)
          .orderBy('lastMessageTimestamp', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          return Conversation.fromMap(doc.data(), doc.id);
        }).toList();
      });
    } catch (e) {
      throw Exception('Failed to watch conversations: $e');
    }
  }

  /// Sends a message in a conversation and updates the conversation's last message
  /// 
  /// **Validates: Requirements 19.3, 19.6**
  /// 
  /// [conversationId] - The conversation ID to send the message to
  /// [message] - The message to send
  /// 
  /// Throws [FirebaseException] if the Firestore write fails
  /// 
  /// This method performs two operations in sequence:
  /// 1. Adds the message to the messages subcollection
  /// 2. Updates the conversation's last message metadata and unread count
  Future<void> sendMessage(String conversationId, Message message) async {
    try {
      // Get the conversation to find the recipient
      final conversationDoc = await _firestore
          .collection(conversationsCollection)
          .doc(conversationId)
          .get();

      if (!conversationDoc.exists) {
        throw Exception('Conversation not found');
      }

      final conversation = Conversation.fromMap(
        conversationDoc.data()!,
        conversationDoc.id,
      );

      // Find the recipient (the participant who is not the sender)
      final recipientId = conversation.participantIds.firstWhere(
        (id) => id != message.senderId,
        orElse: () => throw Exception('Recipient not found in conversation'),
      );

      // Add message to messages subcollection
      await _firestore
          .collection(conversationsCollection)
          .doc(conversationId)
          .collection(messagesSubcollection)
          .add(message.toMap());

      // Update conversation's last message and increment recipient's unread count
      final currentUnreadCount = conversation.unreadCounts[recipientId] ?? 0;
      await _firestore
          .collection(conversationsCollection)
          .doc(conversationId)
          .update({
        'lastMessageText': message.text,
        'lastMessageTimestamp': Timestamp.fromDate(message.timestamp),
        'unreadCounts.$recipientId': currentUnreadCount + 1,
      });

      // Best-effort in-app notification for the message recipient (Req 20.3).
      try {
        String senderName = 'New message';
        final senderDoc =
            await _firestore.collection('users').doc(message.senderId).get();
        final senderDisplayName =
            senderDoc.data()?['fullName'] as String? ?? '';
        if (senderDisplayName.trim().isNotEmpty) {
          senderName = senderDisplayName.trim();
        }
        final preview = message.text.length > 80
            ? '${message.text.substring(0, 80)}...'
            : message.text;
        final notification = AppNotification(
          userId: recipientId,
          title: 'New Message from $senderName',
          body: preview,
          type: 'new_message',
          relatedId: conversationId,
          isRead: false,
          createdAt: message.timestamp,
        );
        await _firestore.collection('notifications').add(notification.toMap());
      } catch (e) {
        debugPrint('Failed to create message notification: $e');
      }
    } catch (e) {
      throw Exception('Failed to send message: $e');
    }
  }

  /// Retrieves a single conversation by its ID, or null if not found.
  Future<Conversation?> getConversationById(String conversationId) async {
    try {
      final doc = await _firestore
          .collection(conversationsCollection)
          .doc(conversationId)
          .get();
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return Conversation.fromMap(doc.data()!, doc.id);
    } catch (e) {
      throw Exception('Failed to get conversation: $e');
    }
  }

  /// Returns a stream of messages in a conversation, ordered by timestamp ascending
  /// 
  /// **Validates: Requirements 19.3, 19.6**
  /// 
  /// [conversationId] - The conversation ID to get messages for
  /// 
  /// Returns a stream of list of messages, updated in real-time
  /// 
  /// Messages are ordered chronologically (oldest first) for natural chat display
  Stream<List<Message>> watchMessages(String conversationId) {
    try {
      return _firestore
          .collection(conversationsCollection)
          .doc(conversationId)
          .collection(messagesSubcollection)
          .orderBy('timestamp', descending: false)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          return Message.fromMap(doc.data(), doc.id, conversationId);
        }).toList();
      });
    } catch (e) {
      throw Exception('Failed to watch messages: $e');
    }
  }

  /// Marks all unread messages in a conversation as read for a specific user
  /// 
  /// **Validates: Requirement 19.7**
  /// 
  /// [conversationId] - The conversation ID
  /// [userId] - The user ID who is marking messages as read
  /// 
  /// Throws [FirebaseException] if the Firestore write fails
  /// 
  /// This method:
  /// 1. Updates the readStatus of all unread messages for the user
  /// 2. Resets the user's unread count to 0 in the conversation document
  Future<void> markMessagesAsRead(String conversationId, String userId) async {
    try {
      // Get all unread messages for this user
      final messagesSnapshot = await _firestore
          .collection(conversationsCollection)
          .doc(conversationId)
          .collection(messagesSubcollection)
          .where('readStatus.$userId', isEqualTo: false)
          .get();

      // Create a batch to update all messages at once
      final batch = _firestore.batch();

      // Mark each message as read for this user
      for (final doc in messagesSnapshot.docs) {
        batch.update(doc.reference, {
          'readStatus.$userId': true,
        });
      }

      // Reset unread count for this user in the conversation
      final conversationRef = _firestore
          .collection(conversationsCollection)
          .doc(conversationId);
      
      batch.update(conversationRef, {
        'unreadCounts.$userId': 0,
      });

      // Commit all updates
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to mark messages as read: $e');
    }
  }

  /// Gets the unread message count for a user in a conversation
  /// 
  /// **Validates: Requirement 18.1**
  /// 
  /// [conversationId] - The conversation ID
  /// [userId] - The user ID to get unread count for
  /// 
  /// Returns the number of unread messages
  /// 
  /// Throws [FirebaseException] if the Firestore read fails
  Future<int> getUnreadMessageCount(String conversationId, String userId) async {
    try {
      final conversationDoc = await _firestore
          .collection(conversationsCollection)
          .doc(conversationId)
          .get();

      if (!conversationDoc.exists) {
        throw Exception('Conversation not found');
      }

      final conversation = Conversation.fromMap(
        conversationDoc.data()!,
        conversationDoc.id,
      );

      return conversation.unreadCounts[userId] ?? 0;
    } catch (e) {
      throw Exception('Failed to get unread message count: $e');
    }
  }
}
