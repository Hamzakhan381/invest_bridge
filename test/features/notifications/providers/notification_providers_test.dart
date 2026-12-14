import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/auth/data/auth_service.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/features/notifications/data/notification_repository.dart';
import 'package:invest_bridge/features/notifications/domain/notification_model.dart';
import 'package:invest_bridge/features/notifications/providers/notification_providers.dart';
import 'package:mockito/mockito.dart';

class _MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

void main() {
  group('Notification Providers Tests', () {
    late MockFirebaseAuth mockAuth;
    late FakeFirebaseFirestore fakeFirestore;
    late NotificationRepository mockRepository;
    late ProviderContainer container;

    setUp(() {
      mockAuth = MockFirebaseAuth(signedIn: false);
      fakeFirestore = FakeFirebaseFirestore();
      mockRepository = NotificationRepository(
        firestore: fakeFirestore,
        messaging: _MockFirebaseMessaging(),
      );
    });

    tearDown(() {
      container.dispose();
    });

    group('notificationRepositoryProvider', () {
      test('provides NotificationRepository instance', () {
        container = ProviderContainer(
          overrides: [
            notificationRepositoryProvider.overrideWithValue(mockRepository),
          ],
        );
        final repository = container.read(notificationRepositoryProvider);

        expect(repository, isA<NotificationRepository>());
      });
    });

    group('notificationsProvider', () {
      test('returns empty list when user is not authenticated', () async {
        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
          ],
        );

        // Wait for the stream to emit
        await container.read(notificationsProvider.future);
        final notificationsAsync = container.read(notificationsProvider);

        expect(notificationsAsync.hasValue, isTrue);
        expect(notificationsAsync.value, isEmpty);
      });

      test('returns empty list when user has no notifications', () async {
        // Create a mock authenticated user
        final mockUser = MockUser(
          uid: 'test-uid',
          email: 'test@example.com',
          displayName: 'Test User',
        );

        mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepository(
                firestore: fakeFirestore,
                messaging: _MockFirebaseMessaging(),
              ),
            ),
          ],
        );

        // Wait for the stream to emit
        await container.read(notificationsProvider.future);
        final notificationsAsync = container.read(notificationsProvider);

        expect(notificationsAsync.hasValue, isTrue);
        expect(notificationsAsync.value, isEmpty);
      });

      test('returns list of notifications when user has notifications',
          () async {
        // Create a mock authenticated user
        final mockUser = MockUser(
          uid: 'test-uid',
          email: 'test@example.com',
          displayName: 'Test User',
        );

        mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

        // Create test notifications in Firestore
        final notification1 = AppNotification(
          userId: 'test-uid',
          title: 'New Interest Request',
          body: 'An investor is interested in your proposal',
          type: 'interest_request',
          relatedId: 'proposal-123',
          isRead: false,
          createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        );

        final notification2 = AppNotification(
          userId: 'test-uid',
          title: 'Request Accepted',
          body: 'Your interest request was accepted',
          type: 'request_accepted',
          relatedId: 'request-456',
          isRead: true,
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        );

        await fakeFirestore
            .collection('notifications')
            .add(notification1.toMap());
        await fakeFirestore
            .collection('notifications')
            .add(notification2.toMap());

        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepository(
                firestore: fakeFirestore,
                messaging: _MockFirebaseMessaging(),
              ),
            ),
          ],
        );

        // Wait for the stream to emit
        await container.read(notificationsProvider.future);
        final notificationsAsync = container.read(notificationsProvider);

        expect(notificationsAsync.hasValue, isTrue);
        expect(notificationsAsync.value, isNotNull);
        expect(notificationsAsync.value!.length, equals(2));

        // Verify notifications are ordered by createdAt descending
        expect(notificationsAsync.value![0].title, equals('New Interest Request'));
        expect(notificationsAsync.value![1].title, equals('Request Accepted'));
      });

      test('updates stream when new notification is added', () async {
        // Create a mock authenticated user
        final mockUser = MockUser(
          uid: 'test-uid',
          email: 'test@example.com',
          displayName: 'Test User',
        );

        mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepository(
                firestore: fakeFirestore,
                messaging: _MockFirebaseMessaging(),
              ),
            ),
          ],
        );

        // Listen to the stream
        final listener = container.listen(
          notificationsProvider,
          (previous, next) {},
        );

        // Wait for initial empty stream
        await Future.delayed(const Duration(milliseconds: 100));

        expect(listener.read().value, isEmpty);

        // Add a new notification
        final notification = AppNotification(
          userId: 'test-uid',
          title: 'New Message',
          body: 'You have a new message',
          type: 'new_message',
          relatedId: 'conversation-789',
          isRead: false,
          createdAt: DateTime.now(),
        );

        await fakeFirestore
            .collection('notifications')
            .add(notification.toMap());

        // Wait for stream to update
        await Future.delayed(const Duration(milliseconds: 100));

        expect(listener.read().value, isNotEmpty);
        expect(listener.read().value!.length, equals(1));
        expect(listener.read().value![0].title, equals('New Message'));
      });

      test('filters notifications by user ID', () async {
        // Create mock authenticated user
        final mockUser = MockUser(
          uid: 'user-1',
          email: 'user1@example.com',
          displayName: 'User 1',
        );

        mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

        // Create notifications for different users
        final notification1 = AppNotification(
          userId: 'user-1',
          title: 'Notification for User 1',
          body: 'This is for user 1',
          type: 'test',
          isRead: false,
          createdAt: DateTime.now(),
        );

        final notification2 = AppNotification(
          userId: 'user-2',
          title: 'Notification for User 2',
          body: 'This is for user 2',
          type: 'test',
          isRead: false,
          createdAt: DateTime.now(),
        );

        await fakeFirestore
            .collection('notifications')
            .add(notification1.toMap());
        await fakeFirestore
            .collection('notifications')
            .add(notification2.toMap());

        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepository(
                firestore: fakeFirestore,
                messaging: _MockFirebaseMessaging(),
              ),
            ),
          ],
        );

        // Wait for the stream to emit
        await container.read(notificationsProvider.future);
        final notificationsAsync = container.read(notificationsProvider);

        expect(notificationsAsync.hasValue, isTrue);
        expect(notificationsAsync.value!.length, equals(1));
        expect(notificationsAsync.value![0].title,
            equals('Notification for User 1'));
      });
    });

    group('unreadNotificationCountProvider', () {
      test('returns 0 when user is not authenticated', () {
        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
          ],
        );

        final unreadCount = container.read(unreadNotificationCountProvider);

        expect(unreadCount, equals(0));
      });

      test('returns 0 when user has no notifications', () async {
        // Create a mock authenticated user
        final mockUser = MockUser(
          uid: 'test-uid',
          email: 'test@example.com',
          displayName: 'Test User',
        );

        mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepository(
                firestore: fakeFirestore,
                messaging: _MockFirebaseMessaging(),
              ),
            ),
          ],
        );

        // Wait for the stream to emit
        await container.read(notificationsProvider.future);

        final unreadCount = container.read(unreadNotificationCountProvider);

        expect(unreadCount, equals(0));
      });

      test('returns 0 when all notifications are read', () async {
        // Create a mock authenticated user
        final mockUser = MockUser(
          uid: 'test-uid',
          email: 'test@example.com',
          displayName: 'Test User',
        );

        mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

        // Create read notifications
        final notification1 = AppNotification(
          userId: 'test-uid',
          title: 'Notification 1',
          body: 'Body 1',
          type: 'test',
          isRead: true,
          createdAt: DateTime.now(),
        );

        final notification2 = AppNotification(
          userId: 'test-uid',
          title: 'Notification 2',
          body: 'Body 2',
          type: 'test',
          isRead: true,
          createdAt: DateTime.now(),
        );

        await fakeFirestore
            .collection('notifications')
            .add(notification1.toMap());
        await fakeFirestore
            .collection('notifications')
            .add(notification2.toMap());

        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepository(
                firestore: fakeFirestore,
                messaging: _MockFirebaseMessaging(),
              ),
            ),
          ],
        );

        // Wait for the stream to emit
        await container.read(notificationsProvider.future);

        final unreadCount = container.read(unreadNotificationCountProvider);

        expect(unreadCount, equals(0));
      });

      test('returns correct count of unread notifications', () async {
        // Create a mock authenticated user
        final mockUser = MockUser(
          uid: 'test-uid',
          email: 'test@example.com',
          displayName: 'Test User',
        );

        mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

        // Create mix of read and unread notifications
        final notification1 = AppNotification(
          userId: 'test-uid',
          title: 'Unread 1',
          body: 'Body 1',
          type: 'test',
          isRead: false,
          createdAt: DateTime.now(),
        );

        final notification2 = AppNotification(
          userId: 'test-uid',
          title: 'Read',
          body: 'Body 2',
          type: 'test',
          isRead: true,
          createdAt: DateTime.now(),
        );

        final notification3 = AppNotification(
          userId: 'test-uid',
          title: 'Unread 2',
          body: 'Body 3',
          type: 'test',
          isRead: false,
          createdAt: DateTime.now(),
        );

        final notification4 = AppNotification(
          userId: 'test-uid',
          title: 'Unread 3',
          body: 'Body 4',
          type: 'test',
          isRead: false,
          createdAt: DateTime.now(),
        );

        await fakeFirestore
            .collection('notifications')
            .add(notification1.toMap());
        await fakeFirestore
            .collection('notifications')
            .add(notification2.toMap());
        await fakeFirestore
            .collection('notifications')
            .add(notification3.toMap());
        await fakeFirestore
            .collection('notifications')
            .add(notification4.toMap());

        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepository(
                firestore: fakeFirestore,
                messaging: _MockFirebaseMessaging(),
              ),
            ),
          ],
        );

        // Wait for the stream to emit
        await container.read(notificationsProvider.future);

        final unreadCount = container.read(unreadNotificationCountProvider);

        expect(unreadCount, equals(3));
      });

      test('updates count when notification is marked as read', () async {
        // Create a mock authenticated user
        final mockUser = MockUser(
          uid: 'test-uid',
          email: 'test@example.com',
          displayName: 'Test User',
        );

        mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

        // Create unread notification
        final notification = AppNotification(
          userId: 'test-uid',
          title: 'Unread',
          body: 'Body',
          type: 'test',
          isRead: false,
          createdAt: DateTime.now(),
        );

        final docRef = await fakeFirestore
            .collection('notifications')
            .add(notification.toMap());

        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepository(
                firestore: fakeFirestore,
                messaging: _MockFirebaseMessaging(),
              ),
            ),
          ],
        );

        // Listen to the provider
        final listener = container.listen(
          unreadNotificationCountProvider,
          (previous, next) {},
        );

        // Wait for initial stream
        await Future.delayed(const Duration(milliseconds: 100));

        expect(listener.read(), equals(1));

        // Mark notification as read
        await docRef.update({'isRead': true});

        // Wait for stream to update
        await Future.delayed(const Duration(milliseconds: 100));

        expect(listener.read(), equals(0));
      });

      test('returns 0 when notifications stream has error', () {
        container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              FirebaseAuthService(firebaseAuth: mockAuth),
            ),
            // Override with a provider that throws an error
            notificationsProvider.overrideWith((ref) {
              return Stream.error(Exception('Test error'));
            }),
          ],
        );

        // Allow time for error to propagate
        Future.delayed(const Duration(milliseconds: 100));

        final unreadCount = container.read(unreadNotificationCountProvider);

        expect(unreadCount, equals(0));
      });
    });
  });
}
