import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/notification_repository.dart';
import '../domain/notification_model.dart';

/// Provider for NotificationRepository instance.
///
/// Provides a singleton instance of NotificationRepository for notification operations.
///
/// Satisfies Requirement 20.1:
/// - Provides centralized notification repository access for all notification operations
/// - Enables dependency injection for notification-related data operations
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(
    firestore: ref.watch(firebaseFirestoreProvider),
    messaging: ref.watch(firebaseMessagingProvider),
  );
});

/// StreamProvider that listens to the authenticated user's notifications.
///
/// Streams all notifications for the current user, ordered by creation date descending.
/// Returns an empty list if:
/// - User is not authenticated
/// - User has no notifications
///
/// Satisfies Requirements 20.2, 20.5:
/// - Requirement 20.2: Provides real-time stream of user's notifications
/// - Requirement 20.5: Displays notifications ordered by timestamp descending
/// - Updates automatically when new notifications are created
/// - Updates when notification read status changes
final notificationsProvider = StreamProvider<List<AppNotification>>((ref) async* {
  final firebaseUser = await ref.watch(authStateProvider.future);
  final userId = firebaseUser?.uid;

  // Return empty list if no authenticated user
  if (userId == null) {
    yield [];
    return;
  }

  final repository = ref.watch(notificationRepositoryProvider);
  yield* repository.watchNotifications(userId);
});

/// Provider that returns the count of unread notifications for the current user.
///
/// Returns 0 if:
/// - User is not authenticated
/// - User has no unread notifications
/// - Notifications stream hasn't loaded yet
///
/// Satisfies Requirement 20.8:
/// - Requirement 20.8: Provides unread notification count for badge display
/// - Updates in real-time when notification read status changes
/// - Used to display numeric badge on notification navigation item
final unreadNotificationCountProvider = Provider<int>((ref) {
  final notificationsAsync = ref.watch(notificationsProvider);
  
  // Return 0 if notifications haven't loaded yet or on error
  if (!notificationsAsync.hasValue || notificationsAsync.hasError) {
    return 0;
  }
  
  final notifications = notificationsAsync.value ?? [];
  
  // Count unread notifications
  return notifications.where((notification) => !notification.isRead).length;
});
