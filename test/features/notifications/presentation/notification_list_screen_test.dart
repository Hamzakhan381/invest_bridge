import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/features/messaging/data/messaging_repository.dart';
import 'package:invest_bridge/features/messaging/domain/conversation_model.dart';
import 'package:invest_bridge/features/messaging/presentation/chat_screen.dart';
import 'package:invest_bridge/features/messaging/providers/messaging_providers.dart';
import 'package:invest_bridge/features/notifications/data/notification_repository.dart';
import 'package:invest_bridge/features/notifications/domain/notification_model.dart';
import 'package:invest_bridge/features/notifications/presentation/notification_list_screen.dart';
import 'package:invest_bridge/features/notifications/providers/notification_providers.dart';
import 'package:invest_bridge/features/proposals/data/proposal_repository.dart';
import 'package:invest_bridge/features/proposals/providers/proposal_providers.dart';

class _FakeNotificationRepository implements NotificationRepository {
  final List<String> markedReadIds = [];
  String? markAllUserId;

  @override
  Future<void> markAsRead(String notificationId) async {
    markedReadIds.add(notificationId);
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    markAllUserId = userId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMessagingRepository implements MessagingRepository {
  final Conversation? conversation;

  _FakeMessagingRepository({this.conversation});

  @override
  Future<Conversation?> getConversationById(String conversationId) async =>
      conversation;

  @override
  Future<void> markMessagesAsRead(String conversationId, String userId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProposalRepository implements ProposalRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  User testUser() => User(
        uid: 'inv-1',
        email: 'inv@example.com',
        role: 'investor',
        fullName: 'Bob Investor',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime(2024, 1, 1),
      );

  AppNotification makeNotification({
    required String id,
    required String title,
    required String body,
    required String type,
    required bool isRead,
    String? relatedId,
    required DateTime createdAt,
  }) =>
      AppNotification(
        id: id,
        userId: 'inv-1',
        title: title,
        body: body,
        type: type,
        relatedId: relatedId,
        isRead: isRead,
        createdAt: createdAt,
      );

  group('NotificationListScreen Widget Tests', () {
    testWidgets('displays notifications with unread styling and mark all read',
        (tester) async {
      final fakeNotifRepo = _FakeNotificationRepository();
      final notifications = [
        makeNotification(
          id: 'n1',
          title: 'Request Accepted',
          body: 'Alice accepted your request',
          type: 'request_accepted',
          isRead: false,
          createdAt: DateTime(2024, 5, 10, 12, 0),
        ),
        makeNotification(
          id: 'n2',
          title: 'Old Notification',
          body: 'Already seen',
          type: 'interest_request',
          isRead: true,
          createdAt: DateTime(2024, 5, 9, 10, 0),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            currentUserProvider.overrideWith((_) => Future.value(testUser())),
            notificationRepositoryProvider.overrideWithValue(fakeNotifRepo),
            notificationsProvider.overrideWith(
              (_) => Stream.value(notifications),
            ),
          ],
          child: const MaterialApp(
            home: NotificationListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Request Accepted'), findsOneWidget);
      expect(find.text('Old Notification'), findsOneWidget);

      final unreadMaterial = tester.widget<Material>(
        find.byKey(const Key('notification_tile_n1')),
      );
      final readMaterial = tester.widget<Material>(
        find.byKey(const Key('notification_tile_n2')),
      );
      expect(unreadMaterial.color, isNot(equals(Colors.transparent)));
      expect(readMaterial.color, equals(Colors.transparent));

      await tester.tap(find.byKey(const Key('mark_all_read_button')));
      await tester.pumpAndSettle();
      expect(fakeNotifRepo.markAllUserId, 'inv-1');
    });

    testWidgets('marks notification as read on tap and opens chat screen',
        (tester) async {
      final fakeNotifRepo = _FakeNotificationRepository();
      final conv = Conversation(
        id: 'conv-1',
        participantIds: const ['ent-1', 'inv-1'],
        proposalId: 'prop-1',
        lastMessageText: 'Hello',
        lastMessageTimestamp: DateTime(2024, 5, 10),
        unreadCounts: const {'ent-1': 0, 'inv-1': 1},
        createdAt: DateTime(2024, 5, 9),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            currentUserProvider.overrideWith((_) => Future.value(testUser())),
            notificationRepositoryProvider.overrideWithValue(fakeNotifRepo),
            messagingRepositoryProvider.overrideWithValue(
              _FakeMessagingRepository(conversation: conv),
            ),
            proposalRepositoryProvider.overrideWithValue(
              _FakeProposalRepository(),
            ),
            messagesStreamProvider('conv-1').overrideWith(
              (_) => Stream.value([]),
            ),
            userByIdProvider('ent-1').overrideWith(
              (_) => Future.value(
                User(
                  uid: 'ent-1',
                  email: 'ent@example.com',
                  role: 'entrepreneur',
                  fullName: 'Alice Founder',
                  accountStatus: 'active',
                  profileComplete: true,
                  createdAt: DateTime(2024, 1, 1),
                ),
              ),
            ),
            notificationsProvider.overrideWith(
              (_) => Stream.value([
                makeNotification(
                  id: 'n1',
                  title: 'New Message',
                  body: 'Alice sent you a message',
                  type: 'new_message',
                  relatedId: 'conv-1',
                  isRead: false,
                  createdAt: DateTime(2024, 5, 10, 12, 0),
                ),
              ]),
            ),
          ],
          child: const MaterialApp(
            home: NotificationListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('New Message'));
      await tester.pumpAndSettle();

      expect(fakeNotifRepo.markedReadIds, contains('n1'));
      expect(find.byType(ChatScreen), findsOneWidget);
    });

    testWidgets('shows empty state when notifications list is empty',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            notificationsProvider.overrideWith((_) => Stream.value([])),
          ],
          child: const MaterialApp(
            home: NotificationListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No notifications yet'), findsOneWidget);
    });
  });
}
