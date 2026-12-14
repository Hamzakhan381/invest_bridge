import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing an in-app notification
/// 
/// Validates Requirements 20.1, 20.4:
/// - Stores notification data for display in notification list
/// - Contains all necessary fields for notification tracking and display
class AppNotification {
  /// Unique identifier for the notification
  final String? id;

  /// User ID of the notification recipient
  final String userId;

  /// Title of the notification
  final String title;

  /// Body text of the notification
  final String body;

  /// Type of notification (e.g., 'interest_request', 'request_accepted', 'new_message')
  final String type;

  /// ID of the related entity (proposalId, conversationId, etc.)
  final String? relatedId;

  /// Whether the notification has been read
  final bool isRead;

  /// Timestamp when the notification was created
  final DateTime createdAt;

  AppNotification({
    this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.relatedId,
    required this.isRead,
    required this.createdAt,
  });

  /// Creates an AppNotification from a Firestore document map
  factory AppNotification.fromMap(Map<String, dynamic> map, String id) {
    return AppNotification(
      id: id,
      userId: map['userId'] as String,
      title: map['title'] as String,
      body: map['body'] as String,
      type: map['type'] as String,
      relatedId: map['relatedId'] as String?,
      isRead: map['isRead'] as bool,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  /// Converts the AppNotification to a Firestore document map
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'body': body,
      'type': type,
      'relatedId': relatedId,
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Creates a copy of this notification with updated fields
  AppNotification copyWith({
    String? id,
    String? userId,
    String? title,
    String? body,
    String? type,
    String? relatedId,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return AppNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      relatedId: relatedId ?? this.relatedId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is AppNotification &&
        other.id == id &&
        other.userId == userId &&
        other.title == title &&
        other.body == body &&
        other.type == type &&
        other.relatedId == relatedId &&
        other.isRead == isRead &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        userId.hashCode ^
        title.hashCode ^
        body.hashCode ^
        type.hashCode ^
        relatedId.hashCode ^
        isRead.hashCode ^
        createdAt.hashCode;
  }

  @override
  String toString() {
    return 'AppNotification(id: $id, userId: $userId, title: $title, body: $body, type: $type, relatedId: $relatedId, isRead: $isRead, createdAt: $createdAt)';
  }
}
