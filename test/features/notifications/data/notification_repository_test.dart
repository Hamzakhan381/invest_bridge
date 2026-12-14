import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/notifications/data/notification_repository.dart';
import 'package:invest_bridge/features/notifications/domain/notification_model.dart';
import 'package:mockito/mockito.dart';

// Mock class for FirebaseMessaging
class MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late MockFirebaseMessaging mockMessaging;
  late NotificationRepository notificationRepository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    mockMessaging = MockFirebaseMessaging();
    notificationRepository = NotificationRepository(
      firestore: fakeFirestore,
      messaging: mockMessaging,
    );
  });

  group('NotificationRepository - createNotification', () {
    test('should create notification document in Firestore with correct data', () async {
      // Arrange
      final notification = AppNotification(
        userId: 'user-123',
        title: 'New Interest Request',
        body: 'You have received a new interest request',
        type: 'interest_request',
        relatedId: 'request-456',
        isRead: false,
        createdAt: DateTime.now(),
      );

      // Act
      await notificationRepository.createNotification(notification);

      // Assert
      final querySnapshot = await fakeFirestore
          .collection('notifications')
          .where('userId', isEqualTo: 'user-123')
          .get();

      expect(querySnapshot.docs.length, 1);
      final doc = querySnapshot.docs.first;
      expect(doc.data()['userId'], 'user-123');
      expect(doc.data()['title'], 'New Interest Request');
      expect(doc.data()['body'], 'You have received a new interest request');
      expect(doc.data()['type'], 'interest_request');
      expect(doc.data()['relatedId'], 'request-456');
      expect(doc.data()['isRead'], false);
      expect(doc.data()['createdAt'], isA<Timestamp>());
    });

    test('should create notification with null relatedId', () async {
      // Arrange
      final notification = AppNotification(
        userId: 'user-789',
        title: 'System Notification',
        body: 'Your profile has been updated',
        type: 'system',
        relatedId: null,
        isRead: false,
        createdAt: DateTime.now(),
      );

      // Act
      await notificationRepository.createNotification(notification);

      // Assert
      final querySnapshot = await fakeFirestore
          .collection('notifications')
          .where('userId', isEqualTo: 'user-789')
          .get();

      expect(querySnapshot.docs.length, 1);
      expect(querySnapshot.docs.first.data()['relatedId'], null);
    });

    test('should create multiple notifications for different users', () async {
      // Arrange
      final notification1 = AppNotification(
        userId: 'user-1',
        title: 'Notification 1',
        body: 'Body 1',
        type: 'type1',
        relatedId: 'related-1',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final notification2 = AppNotification(
        userId: 'user-2',
        title: 'Notification 2',
        body: 'Body 2',
        type: 'type2',
        relatedId: 'related-2',
        isRead: false,
        createdAt: DateTime.now(),
      );

      // Act
      await notificationRepository.createNotification(notification1);
      await notificationRepository.createNotification(notification2);

      // Assert
      final allNotifications = await fakeFirestore.collection('notifications').get();
      expect(allNotifications.docs.length, 2);
    });
  });

  group('NotificationRepository - watchNotifications', () {
    test('should return stream of notifications for a specific user', () async {
      // Arrange
      final notification1 = AppNotification(
        userId: 'user-123',
        title: 'Notification 1',
        body: 'Body 1',
        type: 'type1',
        relatedId: 'related-1',
        isRead: false,
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      );

      final notification2 = AppNotification(
        userId: 'user-123',
        title: 'Notification 2',
        body: 'Body 2',
        type: 'type2',
        relatedId: 'related-2',
        isRead: true,
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      );

      await notificationRepository.createNotification(notification1);
      await notificationRepository.createNotification(notification2);

      // Act
      final stream = notificationRepository.watchNotifications('user-123');
      final notifications = await stream.first;

      // Assert
      expect(notifications.length, 2);
      // Notifications should be ordered by createdAt descending (newest first)
      expect(notifications[0].title, 'Notification 2');
      expect(notifications[1].title, 'Notification 1');
    });

    test('should only return notifications for the specified user', () async {
      // Arrange
      final notification1 = AppNotification(
        userId: 'user-123',
        title: 'User 123 Notification',
        body: 'Body',
        type: 'type1',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final notification2 = AppNotification(
        userId: 'user-456',
        title: 'User 456 Notification',
        body: 'Body',
        type: 'type2',
        isRead: false,
        createdAt: DateTime.now(),
      );

      await notificationRepository.createNotification(notification1);
      await notificationRepository.createNotification(notification2);

      // Act
      final stream = notificationRepository.watchNotifications('user-123');
      final notifications = await stream.first;

      // Assert
      expect(notifications.length, 1);
      expect(notifications[0].title, 'User 123 Notification');
      expect(notifications[0].userId, 'user-123');
    });

    test('should return empty list when user has no notifications', () async {
      // Act
      final stream = notificationRepository.watchNotifications('user-no-notifs');
      final notifications = await stream.first;

      // Assert
      expect(notifications, isEmpty);
    });

    test('should update stream when new notification is added', () async {
      // Arrange
      final stream = notificationRepository.watchNotifications('user-stream-test');
      
      // Act - Add a notification
      final notification = AppNotification(
        userId: 'user-stream-test',
        title: 'Stream Test',
        body: 'Testing stream updates',
        type: 'test',
        isRead: false,
        createdAt: DateTime.now(),
      );
      
      await notificationRepository.createNotification(notification);

      // Assert - Stream should emit the new notification
      final notifications = await stream.first;
      expect(notifications.length, 1);
      expect(notifications[0].title, 'Stream Test');
    });
  });

  group('NotificationRepository - markAsRead', () {
    test('should mark notification as read', () async {
      // Arrange
      final notification = AppNotification(
        userId: 'user-123',
        title: 'Unread Notification',
        body: 'Body',
        type: 'type1',
        isRead: false,
        createdAt: DateTime.now(),
      );

      await notificationRepository.createNotification(notification);
      
      final querySnapshot = await fakeFirestore
          .collection('notifications')
          .where('userId', isEqualTo: 'user-123')
          .get();
      final notificationId = querySnapshot.docs.first.id;

      // Act
      await notificationRepository.markAsRead(notificationId);

      // Assert
      final doc = await fakeFirestore.collection('notifications').doc(notificationId).get();
      expect(doc.data()?['isRead'], true);
    });

    test('should update only the specified notification', () async {
      // Arrange
      final notification1 = AppNotification(
        userId: 'user-123',
        title: 'Notification 1',
        body: 'Body 1',
        type: 'type1',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final notification2 = AppNotification(
        userId: 'user-123',
        title: 'Notification 2',
        body: 'Body 2',
        type: 'type2',
        isRead: false,
        createdAt: DateTime.now(),
      );

      await notificationRepository.createNotification(notification1);
      await notificationRepository.createNotification(notification2);
      
      final querySnapshot = await fakeFirestore
          .collection('notifications')
          .where('userId', isEqualTo: 'user-123')
          .get();
      final notificationId1 = querySnapshot.docs[0].id;

      // Act - Mark only the first notification as read
      await notificationRepository.markAsRead(notificationId1);

      // Assert
      final doc1 = await fakeFirestore.collection('notifications').doc(notificationId1).get();
      final doc2 = await fakeFirestore.collection('notifications').doc(querySnapshot.docs[1].id).get();
      
      expect(doc1.data()?['isRead'], true);
      expect(doc2.data()?['isRead'], false);
    });
  });

  group('NotificationRepository - markAllAsRead', () {
    test('should mark all unread notifications as read for a user', () async {
      // Arrange
      final notification1 = AppNotification(
        userId: 'user-123',
        title: 'Notification 1',
        body: 'Body 1',
        type: 'type1',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final notification2 = AppNotification(
        userId: 'user-123',
        title: 'Notification 2',
        body: 'Body 2',
        type: 'type2',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final notification3 = AppNotification(
        userId: 'user-123',
        title: 'Notification 3',
        body: 'Body 3',
        type: 'type3',
        isRead: true, // Already read
        createdAt: DateTime.now(),
      );

      await notificationRepository.createNotification(notification1);
      await notificationRepository.createNotification(notification2);
      await notificationRepository.createNotification(notification3);

      // Act
      await notificationRepository.markAllAsRead('user-123');

      // Assert
      final querySnapshot = await fakeFirestore
          .collection('notifications')
          .where('userId', isEqualTo: 'user-123')
          .get();

      for (var doc in querySnapshot.docs) {
        expect(doc.data()['isRead'], true);
      }
    });

    test('should only affect notifications for the specified user', () async {
      // Arrange
      final notification1 = AppNotification(
        userId: 'user-123',
        title: 'User 123 Notification',
        body: 'Body',
        type: 'type1',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final notification2 = AppNotification(
        userId: 'user-456',
        title: 'User 456 Notification',
        body: 'Body',
        type: 'type2',
        isRead: false,
        createdAt: DateTime.now(),
      );

      await notificationRepository.createNotification(notification1);
      await notificationRepository.createNotification(notification2);

      // Act
      await notificationRepository.markAllAsRead('user-123');

      // Assert
      final user123Notifications = await fakeFirestore
          .collection('notifications')
          .where('userId', isEqualTo: 'user-123')
          .get();
      
      final user456Notifications = await fakeFirestore
          .collection('notifications')
          .where('userId', isEqualTo: 'user-456')
          .get();

      expect(user123Notifications.docs.first.data()['isRead'], true);
      expect(user456Notifications.docs.first.data()['isRead'], false);
    });

    test('should handle case when user has no unread notifications', () async {
      // Arrange
      final notification = AppNotification(
        userId: 'user-123',
        title: 'Already Read',
        body: 'Body',
        type: 'type1',
        isRead: true,
        createdAt: DateTime.now(),
      );

      await notificationRepository.createNotification(notification);

      // Act - Should complete without error
      await notificationRepository.markAllAsRead('user-123');

      // Assert - Notification should still be read
      final querySnapshot = await fakeFirestore
          .collection('notifications')
          .where('userId', isEqualTo: 'user-123')
          .get();

      expect(querySnapshot.docs.first.data()['isRead'], true);
    });

    test('should handle case when user has no notifications at all', () async {
      // Act - Should complete without error
      await notificationRepository.markAllAsRead('user-no-notifications');

      // Assert - No error should be thrown
      expect(true, true); // Test passes if no exception
    });
  });

  group('NotificationRepository - getUnreadCount', () {
    test('should return correct count of unread notifications', () async {
      // Arrange
      final notification1 = AppNotification(
        userId: 'user-123',
        title: 'Unread 1',
        body: 'Body 1',
        type: 'type1',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final notification2 = AppNotification(
        userId: 'user-123',
        title: 'Unread 2',
        body: 'Body 2',
        type: 'type2',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final notification3 = AppNotification(
        userId: 'user-123',
        title: 'Read 1',
        body: 'Body 3',
        type: 'type3',
        isRead: true,
        createdAt: DateTime.now(),
      );

      await notificationRepository.createNotification(notification1);
      await notificationRepository.createNotification(notification2);
      await notificationRepository.createNotification(notification3);

      // Act
      final count = await notificationRepository.getUnreadCount('user-123');

      // Assert
      expect(count, 2);
    });

    test('should return 0 when user has no unread notifications', () async {
      // Arrange
      final notification = AppNotification(
        userId: 'user-123',
        title: 'Read Notification',
        body: 'Body',
        type: 'type1',
        isRead: true,
        createdAt: DateTime.now(),
      );

      await notificationRepository.createNotification(notification);

      // Act
      final count = await notificationRepository.getUnreadCount('user-123');

      // Assert
      expect(count, 0);
    });

    test('should return 0 when user has no notifications', () async {
      // Act
      final count = await notificationRepository.getUnreadCount('user-no-notifications');

      // Assert
      expect(count, 0);
    });

    test('should only count notifications for the specified user', () async {
      // Arrange
      final notification1 = AppNotification(
        userId: 'user-123',
        title: 'User 123 Unread',
        body: 'Body',
        type: 'type1',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final notification2 = AppNotification(
        userId: 'user-456',
        title: 'User 456 Unread',
        body: 'Body',
        type: 'type2',
        isRead: false,
        createdAt: DateTime.now(),
      );

      await notificationRepository.createNotification(notification1);
      await notificationRepository.createNotification(notification2);

      // Act
      final count = await notificationRepository.getUnreadCount('user-123');

      // Assert
      expect(count, 1);
    });
  });

  group('NotificationRepository - saveFcmToken', () {
    test('should save FCM token to user document', () async {
      // Arrange
      const userId = 'user-123';
      const token = 'fcm-token-xyz';
      
      // Create a user document first
      await fakeFirestore.collection('users').doc(userId).set({
        'uid': userId,
        'fullName': 'Test User',
        'email': 'test@example.com',
        'role': 'investor',
        'accountStatus': 'active',
        'profileComplete': true,
        'createdAt': Timestamp.now(),
      });

      // Act
      await notificationRepository.saveFcmToken(userId, token);

      // Assert
      final doc = await fakeFirestore.collection('users').doc(userId).get();
      expect(doc.data()?['fcmToken'], token);
    });

    test('should update existing FCM token', () async {
      // Arrange
      const userId = 'user-456';
      const oldToken = 'old-token';
      const newToken = 'new-token';
      
      await fakeFirestore.collection('users').doc(userId).set({
        'uid': userId,
        'fullName': 'Test User',
        'email': 'test@example.com',
        'role': 'entrepreneur',
        'accountStatus': 'active',
        'profileComplete': true,
        'createdAt': Timestamp.now(),
        'fcmToken': oldToken,
      });

      // Act
      await notificationRepository.saveFcmToken(userId, newToken);

      // Assert
      final doc = await fakeFirestore.collection('users').doc(userId).get();
      expect(doc.data()?['fcmToken'], newToken);
      expect(doc.data()?['fcmToken'], isNot(oldToken));
    });
  });

  group('NotificationRepository - sendPushNotification', () {
    test('should log notification when FCM token exists', () async {
      // Arrange
      const userId = 'user-123';
      const fcmToken = 'valid-fcm-token';
      
      await fakeFirestore.collection('users').doc(userId).set({
        'uid': userId,
        'fullName': 'Test User',
        'email': 'test@example.com',
        'role': 'investor',
        'accountStatus': 'active',
        'profileComplete': true,
        'createdAt': Timestamp.now(),
        'fcmToken': fcmToken,
      });

      // Act - Should complete without error (logs to console in production)
      await notificationRepository.sendPushNotification(
        userId,
        'Test Title',
        'Test Body',
        {'type': 'test', 'relatedId': '123'},
      );

      // Assert - No exception should be thrown
      expect(true, true);
    });

    test('should handle missing FCM token gracefully', () async {
      // Arrange
      const userId = 'user-no-token';
      
      await fakeFirestore.collection('users').doc(userId).set({
        'uid': userId,
        'fullName': 'Test User',
        'email': 'test@example.com',
        'role': 'investor',
        'accountStatus': 'active',
        'profileComplete': true,
        'createdAt': Timestamp.now(),
        // No fcmToken field
      });

      // Act - Should complete without error (logs warning)
      await notificationRepository.sendPushNotification(
        userId,
        'Test Title',
        'Test Body',
        {'type': 'test'},
      );

      // Assert - No exception should be thrown
      expect(true, true);
    });

    test('should throw exception when user document does not exist', () async {
      // Act & Assert
      expect(
        () => notificationRepository.sendPushNotification(
          'non-existent-user',
          'Test Title',
          'Test Body',
          {'type': 'test'},
        ),
        throwsA(isA<FirebaseException>()),
      );
    });
  });

  group('NotificationRepository - integration scenarios', () {
    test('should handle complete notification lifecycle', () async {
      // Arrange
      const userId = 'integration-user';
      
      // Create notification
      final notification = AppNotification(
        userId: userId,
        title: 'Integration Test',
        body: 'Testing complete lifecycle',
        type: 'test',
        relatedId: 'test-123',
        isRead: false,
        createdAt: DateTime.now(),
      );

      // Act - Create notification
      await notificationRepository.createNotification(notification);

      // Act - Watch notifications
      final stream = notificationRepository.watchNotifications(userId);
      final notifications = await stream.first;
      expect(notifications.length, 1);
      expect(notifications[0].isRead, false);

      // Act - Get unread count
      final unreadCount = await notificationRepository.getUnreadCount(userId);
      expect(unreadCount, 1);

      // Act - Mark as read
      await notificationRepository.markAsRead(notifications[0].id!);

      // Assert - Verify read status
      final updatedNotifications = await stream.first;
      expect(updatedNotifications[0].isRead, true);

      // Assert - Verify unread count is 0
      final newUnreadCount = await notificationRepository.getUnreadCount(userId);
      expect(newUnreadCount, 0);
    });

    test('should handle multiple notifications and batch operations', () async {
      // Arrange
      const userId = 'batch-user';
      final now = DateTime.now();

      // Create multiple notifications
      for (int i = 0; i < 5; i++) {
        final notification = AppNotification(
          userId: userId,
          title: 'Notification $i',
          body: 'Body $i',
          type: 'type$i',
          isRead: false,
          createdAt: now.subtract(Duration(minutes: i)),
        );
        await notificationRepository.createNotification(notification);
      }

      // Act - Get all notifications
      final stream = notificationRepository.watchNotifications(userId);
      final notifications = await stream.first;
      expect(notifications.length, 5);

      // Act - Get unread count
      final unreadCount = await notificationRepository.getUnreadCount(userId);
      expect(unreadCount, 5);

      // Act - Mark all as read
      await notificationRepository.markAllAsRead(userId);

      // Assert - Verify all are read
      final updatedNotifications = await stream.first;
      for (var notif in updatedNotifications) {
        expect(notif.isRead, true);
      }

      // Assert - Verify unread count is 0
      final newUnreadCount = await notificationRepository.getUnreadCount(userId);
      expect(newUnreadCount, 0);
    });

    test('should handle notifications for multiple users independently', () async {
      // Arrange
      const user1 = 'user-1';
      const user2 = 'user-2';

      final notification1 = AppNotification(
        userId: user1,
        title: 'User 1 Notification',
        body: 'Body',
        type: 'type1',
        isRead: false,
        createdAt: DateTime.now(),
      );

      final notification2 = AppNotification(
        userId: user2,
        title: 'User 2 Notification',
        body: 'Body',
        type: 'type2',
        isRead: false,
        createdAt: DateTime.now(),
      );

      // Act
      await notificationRepository.createNotification(notification1);
      await notificationRepository.createNotification(notification2);

      final user1Notifications = await notificationRepository.watchNotifications(user1).first;
      final user2Notifications = await notificationRepository.watchNotifications(user2).first;

      final user1UnreadCount = await notificationRepository.getUnreadCount(user1);
      final user2UnreadCount = await notificationRepository.getUnreadCount(user2);

      // Assert
      expect(user1Notifications.length, 1);
      expect(user2Notifications.length, 1);
      expect(user1UnreadCount, 1);
      expect(user2UnreadCount, 1);

      // Act - Mark all as read for user1 only
      await notificationRepository.markAllAsRead(user1);

      // Assert - User1 notifications are read, User2 notifications are still unread
      final user1UnreadCountAfter = await notificationRepository.getUnreadCount(user1);
      final user2UnreadCountAfter = await notificationRepository.getUnreadCount(user2);

      expect(user1UnreadCountAfter, 0);
      expect(user2UnreadCountAfter, 1);
    });
  });
}
