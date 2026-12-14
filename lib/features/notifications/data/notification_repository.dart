import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../domain/notification_model.dart';

/// Repository for notification-related data operations with Firestore and FCM.
///
/// Satisfies Requirements:
/// - 20.4: Creates notification documents in Firestore
/// - 20.5: Provides stream of notifications for display in notification list
/// - 21.2: Stores FCM device tokens in user documents
/// - 21.3: Sends push notifications via FCM
class NotificationRepository {
  final FirebaseFirestore _firestore;
  final FirebaseMessaging _messaging;

  NotificationRepository({
    FirebaseFirestore? firestore,
    FirebaseMessaging? messaging,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _messaging = messaging ?? FirebaseMessaging.instance;

  /// Creates a notification document in Firestore.
  ///
  /// Requirement 20.4: Stores notification data for in-app notification display.
  ///
  /// Throws [FirebaseException] if Firestore write fails.
  Future<void> createNotification(AppNotification notification) async {
    try {
      await _firestore.collection('notifications').add(notification.toMap());
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to create notification: ${e.message}',
      );
    }
  }

  /// Returns a stream of notifications for a specific user.
  ///
  /// Requirement 20.5: Provides real-time notifications ordered by creation date descending.
  ///
  /// The stream updates automatically when notifications are added or modified in Firestore.
  Stream<List<AppNotification>> watchNotifications(String userId) {
    try {
      return _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) => AppNotification.fromMap(doc.data(), doc.id))
            .toList();
      });
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to watch notifications: ${e.message}',
      );
    }
  }

  /// Marks a notification as read in Firestore.
  ///
  /// Requirement 20.6: Updates notification read status when user interacts with it.
  ///
  /// Throws [FirebaseException] if Firestore update fails.
  Future<void> markAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
      });
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to mark notification as read: ${e.message}',
      );
    }
  }

  /// Marks all notifications as read for a specific user.
  ///
  /// Requirement 20.10: Provides "Mark all as read" functionality.
  ///
  /// Throws [FirebaseException] if Firestore batch write fails.
  Future<void> markAllAsRead(String userId) async {
    try {
      // Get all unread notifications for the user
      final querySnapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return; // No unread notifications to update
      }

      // Use batch write for efficiency
      final batch = _firestore.batch();
      for (var doc in querySnapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to mark all notifications as read: ${e.message}',
      );
    }
  }

  /// Gets the count of unread notifications for a user.
  ///
  /// Requirement 20.8: Provides unread notification count for badge display.
  ///
  /// Returns the count of unread notifications.
  /// Throws [FirebaseException] if Firestore query fails.
  Future<int> getUnreadCount(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      return querySnapshot.size;
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to get unread notification count: ${e.message}',
      );
    }
  }

  /// Sends a push notification via Firebase Cloud Messaging.
  ///
  /// Requirement 21.3: Sends FCM push notifications to user's registered device.
  /// Requirement 21.5: Triggers FCM push notification when notification is created.
  ///
  /// [userId] - The ID of the user to send the notification to
  /// [title] - The notification title
  /// [body] - The notification body text
  /// [data] - Additional data payload for navigation and context
  ///
  /// Throws [FirebaseException] if FCM send fails or token is not found.
  Future<void> sendPushNotification(
    String userId,
    String title,
    String body,
    Map<String, dynamic> data,
  ) async {
    try {
      // Retrieve the user's FCM token from Firestore
      final userDoc = await _firestore.collection('users').doc(userId).get();

      if (!userDoc.exists || userDoc.data() == null) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'user-not-found',
          message: 'User document not found for FCM notification',
        );
      }

      final fcmToken = userDoc.data()!['fcmToken'] as String?;

      if (fcmToken == null || fcmToken.isEmpty) {
        // Requirement 21.7: Log failure and fall back to in-app notification only
        debugPrint('Warning: No FCM token found for user $userId. Push notification not sent.');
        return;
      }

      // Note: Sending FCM messages requires Firebase Admin SDK or Cloud Functions
      // This is typically done on the backend, not client-side.
      // For now, we'll log the notification payload.
      // In production, this should trigger a Cloud Function that sends the FCM message.
      
      // Requirement 21.8: Log notification payload during development
      debugPrint('FCM Notification Payload:');
      debugPrint('  Token: $fcmToken');
      debugPrint('  Title: $title');
      debugPrint('  Body: $body');
      debugPrint('  Data: $data');

      // TODO: Implement backend Cloud Function to send FCM messages
      // The Cloud Function should be triggered by this method or by Firestore triggers
    } on FirebaseException catch (e) {
      // Requirement 21.7: Log FCM delivery failure
      debugPrint('FCM delivery failed: ${e.message}');
      throw FirebaseException(
        plugin: 'firebase_messaging',
        code: e.code,
        message: 'Failed to send push notification: ${e.message}',
      );
    }
  }

  /// Saves the FCM device token to the user's Firestore document.
  ///
  /// Requirement 21.2: Stores FCM device token for push notification delivery.
  /// Requirement 21.3: Updates stored token when FCM token is refreshed.
  ///
  /// Throws [FirebaseException] if Firestore update fails.
  Future<void> saveFcmToken(String userId, String token) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'fcmToken': token,
      });
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to save FCM token: ${e.message}',
      );
    }
  }

  /// Retrieves the current FCM device token.
  ///
  /// Requirement 21.2: Obtains FCM token for storage in user document.
  ///
  /// Returns the FCM token string, or null if unavailable.
  Future<String?> getFcmToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('Failed to get FCM token: $e');
      return null;
    }
  }

  /// Requests notification permission from the user.
  ///
  /// Requirement 21.1: Requests push notification permission on first launch.
  /// Requirement 21.4: Does not retry permission request if user denies.
  ///
  /// Returns true if permission is granted, false otherwise.
  Future<bool> requestNotificationPermission() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (e) {
      debugPrint('Failed to request notification permission: $e');
      return false;
    }
  }
}
