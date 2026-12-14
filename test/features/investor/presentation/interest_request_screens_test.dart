import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/features/entrepreneur/domain/entrepreneur_profile_model.dart';
import 'package:invest_bridge/features/entrepreneur/providers/entrepreneur_providers.dart';
import 'package:invest_bridge/features/investor/data/investor_repository.dart';
import 'package:invest_bridge/features/investor/presentation/send_interest_dialog.dart';
import 'package:invest_bridge/features/investor/presentation/sent_requests_screen.dart';
import 'package:invest_bridge/features/investor/providers/investor_providers.dart';
import 'package:invest_bridge/features/proposals/domain/interest_request_model.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';
import 'package:invest_bridge/features/proposals/providers/proposal_providers.dart'
    hide currentUserIdProvider;
import 'package:invest_bridge/shared/utils/constants.dart';
import 'package:mockito/mockito.dart';

class _FakeStorage extends Mock implements FirebaseStorage {}

class _FakeInvestorRepository extends InvestorRepository {
  InterestRequest? existingRequest;
  InterestRequest? sentRequest;
  String? withdrawnRequestId;
  bool shouldThrowOnSend = false;
  bool shouldThrowOnWithdraw = false;

  _FakeInvestorRepository({this.existingRequest})
      : super(firestore: FakeFirebaseFirestore(), storage: _FakeStorage());

  @override
  Future<InterestRequest?> getExistingRequest(
    String investorId,
    String proposalId,
  ) async {
    return existingRequest;
  }

  @override
  Future<String> sendInterestRequest(InterestRequest request) async {
    if (shouldThrowOnSend) {
      throw Exception('Firestore write failed');
    }
    sentRequest = request;
    return 'new-req-id';
  }

  @override
  Future<void> withdrawInterestRequest(String requestId) async {
    if (shouldThrowOnWithdraw) {
      throw Exception('Withdraw failed');
    }
    withdrawnRequestId = requestId;
  }
}

void main() {
  Proposal sampleProposal() => Proposal(
        id: 'prop-1',
        entrepreneurId: 'ent-1',
        businessName: 'EcoCharge',
        tagline: 'EV charging network',
        industry: 'energy',
        category: 'cleantech',
        description: 'Desc',
        problemStatement: 'Prob',
        solution: 'Sol',
        targetMarket: 'Market',
        businessModel: 'Model',
        fundingRequired: 200000,
        currency: 'USD',
        businessStage: 'mvp',
        useOfFunds: 'Hardware',
        status: 'published',
        supportingDocumentUrls: const [],
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      );

  EntrepreneurProfile sampleEntrepreneur() => EntrepreneurProfile(
        userId: 'ent-1',
        displayName: 'Alice Founder',
        bio: 'Founder bio',
        professionalBackground: 'Engineer',
        location: 'Berlin',
        updatedAt: DateTime(2024, 1, 1),
      );

  group('SendInterestDialog Widget Tests', () {
    testWidgets('validates empty and whitespace-only message', (tester) async {
      final repo = _FakeInvestorRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            investorRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SendInterestDialog(
                proposalId: 'prop-1',
                entrepreneurId: 'ent-1',
                proposalName: 'EcoCharge',
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('send_interest_submit_button')));
      await tester.pump();
      expect(find.text('Please enter a message.'), findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('interest_message_field')), '   ');
      await tester.tap(find.byKey(const Key('send_interest_submit_button')));
      await tester.pump();
      expect(find.text('Please enter a message.'), findsOneWidget);
      expect(repo.sentRequest, isNull);
    });

    testWidgets('prevents duplicate request submission', (tester) async {
      final repo = _FakeInvestorRepository(
        existingRequest: InterestRequest(
          id: 'existing-1',
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: 'prop-1',
          message: 'Earlier message',
          status: 'pending',
          submittedAt: DateTime(2024, 1, 1),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            investorRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SendInterestDialog(
                proposalId: 'prop-1',
                entrepreneurId: 'ent-1',
              ),
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('interest_message_field')),
        'Interested in investing',
      );
      await tester.tap(find.byKey(const Key('send_interest_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text(errorDuplicateRequest), findsOneWidget);
      expect(repo.sentRequest, isNull);
    });

    testWidgets('creates interest request and closes dialog on success',
        (tester) async {
      final repo = _FakeInvestorRepository();
      bool? dialogResult;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            investorRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    dialogResult = await SendInterestDialog.show(
                      context: context,
                      proposalId: 'prop-1',
                      entrepreneurId: 'ent-1',
                      proposalName: 'EcoCharge',
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('interest_message_field')),
        'Let us partner!',
      );
      await tester.tap(find.byKey(const Key('send_interest_submit_button')));
      await tester.pumpAndSettle();

      expect(dialogResult, isTrue);
      expect(repo.sentRequest?.message, 'Let us partner!');
      expect(repo.sentRequest?.status, 'pending');
    });

    testWidgets('retains message text when submission fails', (tester) async {
      final repo = _FakeInvestorRepository()..shouldThrowOnSend = true;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserIdProvider.overrideWithValue('inv-1'),
            investorRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SendInterestDialog(
                proposalId: 'prop-1',
                entrepreneurId: 'ent-1',
              ),
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('interest_message_field')),
        'Keep this message',
      );
      await tester.tap(find.byKey(const Key('send_interest_submit_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Failed to send interest request. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Keep this message'), findsOneWidget);
    });
  });

  group('SentRequestsScreen Widget Tests', () {
    testWidgets('displays empty message when no requests exist',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sentRequestsStreamProvider.overrideWith((ref) => Stream.value([])),
          ],
          child: const MaterialApp(
            home: SentRequestsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('You have not sent any interest requests yet.'),
        findsOneWidget,
      );
    });

    testWidgets('displays sent requests and withdraws pending request',
        (tester) async {
      final repo = _FakeInvestorRepository();
      final requests = [
        InterestRequest(
          id: 'req-1',
          investorId: 'inv-1',
          entrepreneurId: 'ent-1',
          proposalId: 'prop-1',
          message: 'Interested in EcoCharge',
          status: 'pending',
          submittedAt: DateTime(2024, 3, 1),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            investorRepositoryProvider.overrideWithValue(repo),
            sentRequestsStreamProvider
                .overrideWith((ref) => Stream.value(requests)),
            proposalDetailProvider('prop-1')
                .overrideWith((ref) async => sampleProposal()),
            entrepreneurProfileProvider('ent-1')
                .overrideWith((ref) async => sampleEntrepreneur()),
          ],
          child: const MaterialApp(
            home: SentRequestsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('EcoCharge'), findsOneWidget);
      expect(find.text('Alice Founder'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Withdraw'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('withdraw_req-1')));
      await tester.pumpAndSettle();

      // Confirm dialog
      expect(find.text('Withdraw Request'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Withdraw'));
      await tester.pumpAndSettle();

      expect(repo.withdrawnRequestId, 'req-1');
      expect(find.text('Interest request withdrawn.'), findsOneWidget);
    });
  });
}
