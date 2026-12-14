import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/entrepreneur/data/entrepreneur_repository.dart';
import 'package:invest_bridge/features/entrepreneur/presentation/interest_request_list_screen.dart';
import 'package:invest_bridge/features/entrepreneur/providers/entrepreneur_providers.dart';
import 'package:invest_bridge/features/investor/domain/investor_profile_model.dart';
import 'package:invest_bridge/features/investor/providers/investor_providers.dart';
import 'package:invest_bridge/features/proposals/domain/interest_request_model.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';
import 'package:invest_bridge/features/proposals/providers/proposal_providers.dart';

class _FakeEntrepreneurRepo extends EntrepreneurRepository {
  String? acceptedId;
  String? rejectedId;
  bool shouldThrow = false;

  _FakeEntrepreneurRepo() : super(firestore: FakeFirebaseFirestore());

  @override
  Future<void> acceptInterestRequest(String requestId) async {
    if (shouldThrow) throw Exception('Accept error');
    acceptedId = requestId;
  }

  @override
  Future<void> rejectInterestRequest(String requestId) async {
    if (shouldThrow) throw Exception('Reject error');
    rejectedId = requestId;
  }
}

void main() {
  InvestorProfile sampleInvestor() => InvestorProfile(
        userId: 'inv-1',
        displayName: 'Bob Capital',
        bio: 'Angel investor',
        investorType: 'angel',
        preferredIndustries: ['technology'],
        minInvestmentAmount: 10000,
        maxInvestmentAmount: 100000,
        currency: 'USD',
        updatedAt: DateTime(2024, 1, 1),
      );

  Proposal sampleProposal() => Proposal(
        id: 'prop-1',
        entrepreneurId: 'ent-1',
        businessName: 'SolarWave',
        tagline: 'Clean power',
        industry: 'energy',
        category: 'cleantech',
        description: 'Desc',
        problemStatement: 'Prob',
        solution: 'Sol',
        targetMarket: 'Market',
        businessModel: 'Model',
        fundingRequired: 50000,
        currency: 'USD',
        businessStage: 'mvp',
        useOfFunds: 'R&D',
        status: 'published',
        supportingDocumentUrls: const [],
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      );

  Widget buildScreen({
    required List<InterestRequest> requests,
    required _FakeEntrepreneurRepo repo,
  }) {
    return ProviderScope(
      overrides: [
        entrepreneurRepositoryProvider.overrideWithValue(repo),
        interestRequestsStreamProvider
            .overrideWith((ref) => Stream.value(requests)),
        investorProfileProvider('inv-1')
            .overrideWith((ref) async => sampleInvestor()),
        proposalDetailProvider('prop-1')
            .overrideWith((ref) async => sampleProposal()),
      ],
      child: const MaterialApp(
        home: InterestRequestListScreen(),
      ),
    );
  }

  group('InterestRequestListScreen Widget Tests', () {
    testWidgets('shows empty state when list is empty', (tester) async {
      await tester.pumpWidget(
        buildScreen(requests: const [], repo: _FakeEntrepreneurRepo()),
      );
      await tester.pumpAndSettle();

      expect(find.text('No interest requests yet.'), findsOneWidget);
    });

    testWidgets('displays request details and Accept/Reject for pending',
        (tester) async {
      final requests = [
        InterestRequest(
          id: 'req-1',
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: 'prop-1',
          message: 'Very interested in SolarWave!',
          status: 'pending',
          submittedAt: DateTime(2024, 2, 1),
        ),
        InterestRequest(
          id: 'req-2',
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: 'prop-1',
          message: 'Already accepted',
          status: 'accepted',
          submittedAt: DateTime(2024, 1, 15),
        ),
      ];

      await tester.pumpWidget(
        buildScreen(requests: requests, repo: _FakeEntrepreneurRepo()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bob Capital'), findsNWidgets(2));
      expect(find.text('SolarWave'), findsNWidgets(2));
      expect(find.text('Very interested in SolarWave!'), findsOneWidget);
      expect(find.text('Accept'), findsOneWidget);
      expect(find.text('Reject'), findsOneWidget);
      expect(find.text('Accepted'), findsOneWidget);
    });

    testWidgets('accepts pending request', (tester) async {
      final repo = _FakeEntrepreneurRepo();
      final requests = [
        InterestRequest(
          id: 'req-1',
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: 'prop-1',
          message: 'Interested!',
          status: 'pending',
          submittedAt: DateTime(2024, 2, 1),
        ),
      ];

      await tester.pumpWidget(buildScreen(requests: requests, repo: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('accept_req-1')));
      await tester.pumpAndSettle();
      expect(repo.acceptedId, 'req-1');
      expect(
        find.text('Interest request accepted. Conversation created!'),
        findsOneWidget,
      );
    });

    testWidgets('rejects pending request', (tester) async {
      final repo = _FakeEntrepreneurRepo();
      final requests = [
        InterestRequest(
          id: 'req-1',
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: 'prop-1',
          message: 'Interested!',
          status: 'pending',
          submittedAt: DateTime(2024, 2, 1),
        ),
      ];

      await tester.pumpWidget(buildScreen(requests: requests, repo: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('reject_req-1')));
      await tester.pumpAndSettle();
      expect(repo.rejectedId, 'req-1');
      expect(find.text('Interest request rejected.'), findsOneWidget);
    });

    testWidgets('shows error snackbar when accept fails', (tester) async {
      final repo = _FakeEntrepreneurRepo()..shouldThrow = true;
      final requests = [
        InterestRequest(
          id: 'req-1',
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: 'prop-1',
          message: 'Interested!',
          status: 'pending',
          submittedAt: DateTime(2024, 2, 1),
        ),
      ];

      await tester.pumpWidget(buildScreen(requests: requests, repo: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('accept_req-1')));
      await tester.pumpAndSettle();
      expect(
        find.text('Failed to accept request. Please try again.'),
        findsOneWidget,
      );
    });
  });
}
