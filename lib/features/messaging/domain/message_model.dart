import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a single message within a conversation
/// 
/// Messages are stored as a subcollection under conversations and contain
/// the sender ID, text content, timestamp, and read status for participants.
/// 
/// **Validates: Requirements 19.1, 19.2**
class Message {
  /// Unique identifier for the message (Firestore document ID)
  final String? id;

  /// The conversation ID this message belongs to
  final String conversationId;

  /// User ID of the message sender
  final String senderId;

  /// Text content of the message (max 500 characters)
  final String text;

  /// Timestamp when the message was sent
  final DateTime timestamp;

  /// Map of read status per user: {userId: hasRead}
  /// Used to track which participants have read the message
  final Map<String, bool> readStatus;

  Message({
    this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.timestamp,
    required this.readStatus,
  });

  /// Creates a Message instance from a Firestore document map
  /// 
  /// [map] - The Firestore document data
  /// [id] - The Firestore document ID
  /// [conversationId] - The parent conversation ID
  factory Message.fromMap(
    Map<String, dynamic> map,
    String id,
    String conversationId,
  ) {
    return Message(
      id: id,
      conversationId: conversationId,
      senderId: map['senderId'] as String,
      text: map['text'] as String,
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      readStatus: Map<String, bool>.from(map['readStatus'] as Map),
    );
  }

  /// Converts the Message instance to a Firestore-compatible map
  /// 
  /// Returns a map suitable for saving to Firestore
  /// Note: id and conversationId are not included as they're document metadata
  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
      'readStatus': readStatus,
    };
  }

  /// Creates a copy of this message with updated fields
  Message copyWith({
    String? id,
    String? conversationId,
    String? senderId,
    String? text,
    DateTime? timestamp,
    Map<String, bool>? readStatus,
  }) {
    return Message(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      readStatus: readStatus ?? this.readStatus,
    );
  }
}
