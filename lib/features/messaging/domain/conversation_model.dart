import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a conversation between two users (Entrepreneur and Investor)
/// 
/// A conversation is created after an interest request is accepted and contains
/// metadata about the last message and unread counts for participants.
/// 
/// **Validates: Requirements 18.1, 19.1**
class Conversation {
  /// Unique identifier for the conversation (Firestore document ID)
  final String? id;

  /// List of participant user IDs [entrepreneurId, investorId]
  final List<String> participantIds;

  /// The proposal ID that this conversation is related to
  final String proposalId;

  /// Text content of the last message sent in this conversation
  final String lastMessageText;

  /// Timestamp of the last message sent in this conversation
  final DateTime lastMessageTimestamp;

  /// Map of unread message counts per user: {userId: unreadCount}
  final Map<String, int> unreadCounts;

  /// Timestamp when the conversation was created
  final DateTime createdAt;

  Conversation({
    this.id,
    required this.participantIds,
    required this.proposalId,
    required this.lastMessageText,
    required this.lastMessageTimestamp,
    required this.unreadCounts,
    required this.createdAt,
  });

  /// Creates a Conversation instance from a Firestore document map
  /// 
  /// [map] - The Firestore document data
  /// [id] - The Firestore document ID
  factory Conversation.fromMap(Map<String, dynamic> map, String id) {
    return Conversation(
      id: id,
      participantIds: List<String>.from(map['participantIds'] as List),
      proposalId: map['proposalId'] as String,
      lastMessageText: map['lastMessageText'] as String,
      lastMessageTimestamp: (map['lastMessageTimestamp'] as Timestamp).toDate(),
      unreadCounts: Map<String, int>.from(map['unreadCounts'] as Map),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  /// Converts the Conversation instance to a Firestore-compatible map
  /// 
  /// Returns a map suitable for saving to Firestore
  Map<String, dynamic> toMap() {
    return {
      'participantIds': participantIds,
      'proposalId': proposalId,
      'lastMessageText': lastMessageText,
      'lastMessageTimestamp': Timestamp.fromDate(lastMessageTimestamp),
      'unreadCounts': unreadCounts,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Creates a copy of this conversation with updated fields
  Conversation copyWith({
    String? id,
    List<String>? participantIds,
    String? proposalId,
    String? lastMessageText,
    DateTime? lastMessageTimestamp,
    Map<String, int>? unreadCounts,
    DateTime? createdAt,
  }) {
    return Conversation(
      id: id ?? this.id,
      participantIds: participantIds ?? this.participantIds,
      proposalId: proposalId ?? this.proposalId,
      lastMessageText: lastMessageText ?? this.lastMessageText,
      lastMessageTimestamp: lastMessageTimestamp ?? this.lastMessageTimestamp,
      unreadCounts: unreadCounts ?? this.unreadCounts,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
