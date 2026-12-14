import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/features/entrepreneur/presentation/entrepreneur_dashboard.dart';
import 'package:invest_bridge/features/entrepreneur/presentation/interest_request_list_screen.dart';
import 'package:invest_bridge/features/entrepreneur/providers/entrepreneur_providers.dart';
import 'package:invest_bridge/features/notifications/providers/notification_providers.dart';
import 'package:invest_bridge/features/proposals/domain/interest_request_model.dart';
import 'package:invest_bridge/features/proposals/presentation/proposal_list_screen.dart';
import 'package:invest_bridge/features/proposals/providers/proposal_providers.dart'
    hide currentUserIdProvider;

void main() {
  User testUser() => User(
        uid: 'ent-1',
        fullName: 'Alice Founder',
        email: 'alice@example.com',
        role: 'entrepreneur',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime(2024, 1, 1),
      );

  EntrepreneurDashboardSummary testSummary() => EntrepreneurDashboardSummary(
        draftCount: 2,
        publishedCount: 3,
        closedCount: 1,
        pendingRequestCount: 4,
        recentActivities: [
          EntrepreneurActivityItem(
            id: 'act-1',
            title: 'New interest request',
            subtitle: 'For GreenTech',
            timestamp: DateTime(2024, 5, 1, 12, 0),
            type: 'interest_request',
          ),
        ],
      );

  Widget buildDashboard({
    required Future<EntrepreneurDashboardSummary> Function(Ref) summaryBuilder,
    Stream<List<InterestRequest>> Function(Ref)? requestsStreamBuilder,
  }) {
    return ProviderScope(
      overrides: [
        currentUserIdProvider.overrideWithValue('ent-1'),
        currentUserProvider.overrideWith((ref) => Future.value(testUser())),
        unreadNotificationCountProvider.overrideWithValue(2),
        entrepreneurDashboardProvider.overrideWith(summaryBuilder),
        interestRequestsStreamProvider.overrideWith(
          requestsStreamBuilder ?? (ref) => Stream.value([]),
        ),
        userProposalsProvider.overrideWith((ref) => Stream.value([])),
      ],
      child: const MaterialApp(
        home: EntrepreneurDashboard(),
      ),
    );
  }

  group('EntrepreneurDashboard Widget Tests', () {
    testWidgets('displays summary counts and recent activity', (tester) async {
      await tester.pumpWidget(
        buildDashboard(
          summaryBuilder: (_) async => testSummary(),
          requestsStreamBuilder: (_) => Stream.value([
            InterestRequest(
              id: 'r1',
              investorId: 'inv-1',
              entrepreneurId: 'ent-1',
              proposalId: 'p1',
              message: 'Hello',
              status: 'pending',
              submittedAt: DateTime(2024, 5, 1),
            ),
          ]),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome back, Alice Founder'), findsOneWidget);
      expect(find.text('6'), findsOneWidget); // total proposals: 2+3+1
      expect(find.text('Draft: 2'), findsOneWidget);
      expect(find.text('Published: 3'), findsOneWidget);
      expect(find.text('Closed: 1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('New interest request'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('New interest request'), findsOneWidget);
      expect(find.text('For GreenTech'), findsOneWidget);
    });

    testWidgets('updates pending request count in real time from stream',
        (tester) async {
      final controller = StreamController<List<InterestRequest>>();
      addTearDown(controller.close);

      await tester.pumpWidget(
        buildDashboard(
          summaryBuilder: (_) async => testSummary(),
          requestsStreamBuilder: (_) => controller.stream,
        ),
      );

      controller.add([
        InterestRequest(
          id: 'r1',
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: 'p1',
          message: 'Hi',
          status: 'pending',
          submittedAt: DateTime(2024, 5, 1),
        ),
      ]);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('pending_requests_summary_card')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      controller.add([
        InterestRequest(
          id: 'r1',
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: 'p1',
          message: 'Hi',
          status: 'pending',
          submittedAt: DateTime(2024, 5, 1),
        ),
        InterestRequest(
          id: 'r2',
          investorId: 'inv-2',
          entrepreneurId: 'ent-1',
          proposalId: 'p1',
          message: 'Hello',
          status: 'pending',
          submittedAt: DateTime(2024, 5, 2),
        ),
      ]);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('pending_requests_summary_card')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('displays error display with retry when fetch fails',
        (tester) async {
      var attempts = 0;

      await tester.pumpWidget(
        buildDashboard(
          summaryBuilder: (_) async {
            attempts++;
            if (attempts == 1) {
              throw Exception('Network failure');
            }
            return testSummary();
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Failed to load dashboard data. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back, Alice Founder'), findsOneWidget);
    });

    testWidgets('navigates to ProposalListScreen and InterestRequestListScreen',
        (tester) async {
      await tester.pumpWidget(
        buildDashboard(summaryBuilder: (_) async => testSummary()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('proposals_summary_card')));
      await tester.pumpAndSettle();
      expect(find.byType(ProposalListScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('pending_requests_summary_card')));
      await tester.pumpAndSettle();
      expect(find.byType(InterestRequestListScreen), findsOneWidget);
    });
  });
}
