import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/features/messaging/data/messaging_repository.dart';
import 'package:invest_bridge/features/messaging/domain/conversation_model.dart';
import 'package:invest_bridge/features/messaging/domain/message_model.dart';
import 'package:invest_bridge/features/messaging/presentation/chat_screen.dart';
import 'package:invest_bridge/features/messaging/presentation/conversation_list_screen.dart';
import 'package:invest_bridge/features/messaging/providers/messaging_providers.dart';

class _FakeMessagingRepository implements MessagingRepository {
  final List<Message> sentMessages = [];
  bool shouldFailSend = false;
  int markReadCalls = 0;

  @override
  Future<void> markMessagesAsRead(String conversationId, String userId) async {
    markReadCalls++;
  }

  @override
  Future<void> sendMessage(String conversationId, Message message) async {
    if (shouldFailSend) {
      throw Exception('Network error');
    }
    sentMessages.add(message);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  User makeUser(String uid, String name, String role) => User(
        uid: uid,
        email: '$uid@example.com',
        role: role,
        fullName: name,
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime(2024, 1, 1),
      );

  Conversation makeConversation({
    required String id,
    required String lastMessageText,
    required DateTime timestamp,
    int unreadForMe = 0,
  }) =>
      Conversation(
        id: id,
        participantIds: const ['ent-1', 'inv-1'],
        proposalId: 'prop-1',
        lastMessageText: lastMessageText,
        lastMessageTimestamp: timestamp,
        unreadCounts: {'ent-1': 0, 'inv-1': unreadForMe},
        createdAt: DateTime(2024, 5, 1),
      );

  group('ConversationListScreen Widget Tests', () {
    testWidgets('displays conversations, truncated preview, and unread badge',
        (tester) async {
      final longMessage = 'A' * 75;
      final conversations = [
        makeConversation(
          id: 'conv-1',
          lastMessageText: longMessage,
          timestamp: DateTime(2024, 5, 10, 14, 30),
          unreadForMe: 3,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            currentUserProvider.overrideWith(
              (_) => Future.value(makeUser('inv-1', 'Bob Investor', 'investor')),
            ),
            conversationsProvider('inv-1').overrideWith(
              (_) => Stream.value(conversations),
            ),
            userByIdProvider('ent-1').overrideWith(
              (_) => Future.value(
                makeUser('ent-1', 'Alice Founder', 'entrepreneur'),
              ),
            ),
          ],
          child: const MaterialApp(
            home: ConversationListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Alice Founder'), findsOneWidget);
      expect(find.text('${'A' * 60}...'), findsOneWidget);
      expect(find.byKey(const Key('unread_badge_conv-1')), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('navigates to ChatScreen on conversation tap', (tester) async {
      final fakeRepo = _FakeMessagingRepository();
      final conversation = makeConversation(
        id: 'conv-1',
        lastMessageText: 'Hello there',
        timestamp: DateTime(2024, 5, 10),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            currentUserProvider.overrideWith(
              (_) => Future.value(makeUser('inv-1', 'Bob Investor', 'investor')),
            ),
            messagingRepositoryProvider.overrideWithValue(fakeRepo),
            conversationsProvider('inv-1').overrideWith(
              (_) => Stream.value([conversation]),
            ),
            messagesStreamProvider('conv-1').overrideWith(
              (_) => Stream.value([]),
            ),
            userByIdProvider('ent-1').overrideWith(
              (_) => Future.value(
                makeUser('ent-1', 'Alice Founder', 'entrepreneur'),
              ),
            ),
          ],
          child: const MaterialApp(
            home: ConversationListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Alice Founder'));
      await tester.pumpAndSettle();

      expect(find.byType(ChatScreen), findsOneWidget);
      expect(fakeRepo.markReadCalls, greaterThanOrEqualTo(1));
    });

    testWidgets('shows empty state when user has no conversations',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            currentUserProvider.overrideWith(
              (_) => Future.value(makeUser('inv-1', 'Bob Investor', 'investor')),
            ),
            conversationsProvider('inv-1').overrideWith((_) => Stream.value([])),
          ],
          child: const MaterialApp(
            home: ConversationListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No conversations yet'), findsOneWidget);
    });
  });

  group('ChatScreen Widget Tests', () {
    testWidgets('displays message bubbles aligned by sender and updates live',
        (tester) async {
      final fakeRepo = _FakeMessagingRepository();
      final messagesController = StreamController<List<Message>>();
      addTearDown(messagesController.close);

      final conversation = makeConversation(
        id: 'conv-1',
        lastMessageText: 'Hi',
        timestamp: DateTime(2024, 5, 10),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            messagingRepositoryProvider.overrideWithValue(fakeRepo),
            userByIdProvider('ent-1').overrideWith(
              (_) => Future.value(
                makeUser('ent-1', 'Alice Founder', 'entrepreneur'),
              ),
            ),
            messagesStreamProvider('conv-1').overrideWith(
              (_) => messagesController.stream,
            ),
          ],
          child: MaterialApp(
            home: ChatScreen(
              conversationId: 'conv-1',
              initialConversation: conversation,
            ),
          ),
        ),
      );

      messagesController.add([
        Message(
          id: 'm1',
          conversationId: 'conv-1',
          senderId: 'ent-1',
          text: 'Welcome!',
          timestamp: DateTime(2024, 5, 10, 10, 0),
          readStatus: const {'ent-1': true, 'inv-1': true},
        ),
        Message(
          id: 'm2',
          conversationId: 'conv-1',
          senderId: 'inv-1',
          text: 'Thanks for connecting.',
          timestamp: DateTime(2024, 5, 10, 10, 1),
          readStatus: const {'ent-1': false, 'inv-1': true},
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Welcome!'), findsOneWidget);
      expect(find.text('Thanks for connecting.'), findsOneWidget);

      final otherAlign = tester.widget<Align>(
        find.ancestor(
          of: find.byKey(const Key('message_bubble_m1')),
          matching: find.byType(Align),
        ).first,
      );
      final mineAlign = tester.widget<Align>(
        find.ancestor(
          of: find.byKey(const Key('message_bubble_m2')),
          matching: find.byType(Align),
        ).first,
      );
      expect(otherAlign.alignment, Alignment.centerLeft);
      expect(mineAlign.alignment, Alignment.centerRight);

      // Push real-time update
      messagesController.add([
        Message(
          id: 'm1',
          conversationId: 'conv-1',
          senderId: 'ent-1',
          text: 'Welcome!',
          timestamp: DateTime(2024, 5, 10, 10, 0),
          readStatus: const {'ent-1': true, 'inv-1': true},
        ),
        Message(
          id: 'm2',
          conversationId: 'conv-1',
          senderId: 'inv-1',
          text: 'Thanks for connecting.',
          timestamp: DateTime(2024, 5, 10, 10, 1),
          readStatus: const {'ent-1': false, 'inv-1': true},
        ),
        Message(
          id: 'm3',
          conversationId: 'conv-1',
          senderId: 'ent-1',
          text: 'Live message!',
          timestamp: DateTime(2024, 5, 10, 10, 2),
          readStatus: const {'ent-1': true, 'inv-1': false},
        ),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Live message!'), findsOneWidget);
    });

    testWidgets('validates empty message and sends valid message',
        (tester) async {
      final fakeRepo = _FakeMessagingRepository();
      final conversation = makeConversation(
        id: 'conv-1',
        lastMessageText: '',
        timestamp: DateTime(2024, 5, 10),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            messagingRepositoryProvider.overrideWithValue(fakeRepo),
            userByIdProvider('ent-1').overrideWith(
              (_) => Future.value(
                makeUser('ent-1', 'Alice Founder', 'entrepreneur'),
              ),
            ),
            messagesStreamProvider('conv-1').overrideWith(
              (_) => Stream.value([]),
            ),
          ],
          child: MaterialApp(
            home: ChatScreen(
              conversationId: 'conv-1',
              initialConversation: conversation,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Empty/whitespace input should not call repository
      await tester.enterText(
        find.byKey(const Key('chat_message_input')),
        '   ',
      );
      await tester.tap(find.byKey(const Key('chat_send_button')));
      await tester.pumpAndSettle();
      expect(fakeRepo.sentMessages, isEmpty);

      // Valid message sends and clears input
      await tester.enterText(
        find.byKey(const Key('chat_message_input')),
        'Let us schedule a call',
      );
      await tester.tap(find.byKey(const Key('chat_send_button')));
      await tester.pumpAndSettle();

      expect(fakeRepo.sentMessages.length, 1);
      expect(fakeRepo.sentMessages.first.text, 'Let us schedule a call');
      final textField = tester.widget<TextField>(
        find.byKey(const Key('chat_message_input')),
      );
      expect(textField.controller?.text, isEmpty);
    });
  });
}
