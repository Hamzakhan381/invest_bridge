import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/features/investor/presentation/discovery_feed_screen.dart';
import 'package:invest_bridge/features/investor/presentation/investor_dashboard.dart';
import 'package:invest_bridge/features/investor/presentation/sent_requests_screen.dart';
import 'package:invest_bridge/features/investor/providers/investor_providers.dart';
import 'package:invest_bridge/features/messaging/domain/conversation_model.dart';
import 'package:invest_bridge/features/notifications/providers/notification_providers.dart';
import 'package:invest_bridge/features/proposals/domain/interest_request_model.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';
import 'package:invest_bridge/features/proposals/presentation/widgets/proposal_card.dart';

void main() {
  User testUser() => User(
        uid: 'inv-1',
        fullName: 'Bob Investor',
        email: 'bob@example.com',
        role: 'investor',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime(2024, 1, 1),
      );

  Proposal testProposal(String id, String name) => Proposal(
        id: id,
        entrepreneurId: 'ent-1',
        businessName: name,
        tagline: 'Growing fast',
        industry: 'technology',
        category: 'saas',
        description: 'Desc',
        problemStatement: 'Prob',
        solution: 'Sol',
        targetMarket: 'Market',
        businessModel: 'Model',
        fundingRequired: 100000,
        currency: 'USD',
        businessStage: 'mvp',
        useOfFunds: 'Growth',
        status: 'published',
        supportingDocumentUrls: const [],
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      );

  InvestorDashboardSummary testSummary() => InvestorDashboardSummary(
        recommendedProposals: [
          testProposal('p1', 'FinTech Alpha'),
          testProposal('p2', 'BioMed Beta'),
        ],
        pendingCount: 1,
        acceptedCount: 2,
        rejectedCount: 0,
        activeConversations: [
          Conversation(
            id: 'c1',
            participantIds: const ['ent-1', 'inv-1'],
            proposalId: 'p1',
            lastMessageText: 'Let us meet next week',
            lastMessageTimestamp: DateTime(2024, 5, 1),
            unreadCounts: const {'ent-1': 0, 'inv-1': 1},
            createdAt: DateTime(2024, 4, 28),
          ),
        ],
      );

  Widget buildDashboard({
    required Future<InvestorDashboardSummary> Function(Ref) summaryBuilder,
    Stream<List<InterestRequest>> Function(Ref)? requestsStreamBuilder,
    Stream<List<Conversation>> Function(Ref)? conversationsStreamBuilder,
  }) {
    return ProviderScope(
      overrides: [
        currentUserIdProvider.overrideWithValue('inv-1'),
        currentUserProvider.overrideWith((ref) => Future.value(testUser())),
        unreadNotificationCountProvider.overrideWithValue(1),
        investorDashboardProvider.overrideWith(summaryBuilder),
        sentRequestsStreamProvider.overrideWith(
          requestsStreamBuilder ?? (ref) => Stream.value([]),
        ),
        activeConversationsStreamProvider.overrideWith(
          conversationsStreamBuilder ?? (ref) => Stream.value([]),
        ),
      ],
      child: const MaterialApp(
        home: InvestorDashboard(),
      ),
    );
  }

  group('InvestorDashboard Widget Tests', () {
    testWidgets('displays recommended proposals and active conversations',
        (tester) async {
      await tester.pumpWidget(
        buildDashboard(
          summaryBuilder: (_) async => testSummary(),
          requestsStreamBuilder: (_) => Stream.value([
            InterestRequest(
              id: 'r1',
              investorId: 'inv-1',
              entrepreneurId: 'ent-1',
              proposalId: 'p1',
              message: 'Hi',
              status: 'pending',
              submittedAt: DateTime(2024, 5, 1),
            ),
          ]),
          conversationsStreamBuilder: (_) =>
              Stream.value(testSummary().activeConversations),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome back, Bob Investor'), findsOneWidget);
      expect(find.text('Active Conversations (1)'), findsOneWidget);
      expect(find.text('Let us meet next week'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('FinTech Alpha'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(ProposalCard), findsAtLeastNWidgets(1));
      expect(find.text('FinTech Alpha'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('BioMed Beta'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('BioMed Beta'), findsOneWidget);
    });

    testWidgets('updates sent request counts and conversations in real time',
        (tester) async {
      final reqController = StreamController<List<InterestRequest>>();
      final convController = StreamController<List<Conversation>>();
      addTearDown(reqController.close);
      addTearDown(convController.close);

      await tester.pumpWidget(
        buildDashboard(
          summaryBuilder: (_) async => testSummary(),
          requestsStreamBuilder: (_) => reqController.stream,
          conversationsStreamBuilder: (_) => convController.stream,
        ),
      );

      reqController.add([
        InterestRequest(
          id: 'r1',
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: 'p1',
          message: 'Hi',
          status: 'accepted',
          submittedAt: DateTime(2024, 5, 1),
        ),
      ]);
      convController.add([]);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('accepted_count_stat')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(find.text('Active Conversations (0)'), findsOneWidget);

      convController.add(testSummary().activeConversations);
      await tester.pumpAndSettle();
      expect(find.text('Active Conversations (1)'), findsOneWidget);
    });

    testWidgets('shows error display with retry on failure', (tester) async {
      var attempts = 0;
      await tester.pumpWidget(
        buildDashboard(
          summaryBuilder: (_) async {
            attempts++;
            if (attempts == 1) throw Exception('Load error');
            return testSummary();
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Failed to load dashboard data. Please try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back, Bob Investor'), findsOneWidget);
    });

    testWidgets('navigates to SentRequestsScreen and DiscoveryFeedScreen',
        (tester) async {
      await tester.pumpWidget(
        buildDashboard(summaryBuilder: (_) async => testSummary()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('sent_requests_summary_card')));
      await tester.pumpAndSettle();
      expect(find.byType(SentRequestsScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('discover_all_button')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('discover_all_button')));
      await tester.tap(find.byKey(const Key('discover_all_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DiscoveryFeedScreen), findsOneWidget);
    });
  });
}
