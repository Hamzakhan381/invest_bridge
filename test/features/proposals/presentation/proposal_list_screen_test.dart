import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/app/providers.dart';
import 'package:invest_bridge/features/proposals/data/proposal_repository.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';
import 'package:invest_bridge/features/proposals/presentation/proposal_list_screen.dart';
import 'package:invest_bridge/features/proposals/presentation/proposal_form_screen.dart';
import 'package:invest_bridge/features/proposals/presentation/widgets/proposal_card.dart';
import 'package:invest_bridge/features/proposals/providers/proposal_providers.dart';
import 'package:mockito/mockito.dart';
import 'package:firebase_storage/firebase_storage.dart';

class _FakeStorage extends Mock implements FirebaseStorage {}

class _FakeProposalRepository extends ProposalRepository {
  bool deleteCalled = false;
  bool shouldThrowOnDelete = false;
  String? deletedId;

  _FakeProposalRepository()
      : super(FakeFirebaseFirestore(), _FakeStorage());

  @override
  Future<void> deleteProposal(String proposalId) async {
    deleteCalled = true;
    deletedId = proposalId;
    if (shouldThrowOnDelete) {
      throw Exception('Delete failed');
    }
  }
}

void main() {
  /// Helper to create a sample proposal for testing
  Proposal createTestProposal({
    String id = 'test-id',
    String businessName = 'TechStartup Inc',
    String status = 'published',
  }) {
    return Proposal(
      id: id,
      entrepreneurId: 'entrepreneur-123',
      businessName: businessName,
      tagline: 'Innovative solutions',
      industry: 'technology',
      category: 'saas',
      description: 'Test description',
      problemStatement: 'Test problem',
      solution: 'Test solution',
      targetMarket: 'Test market',
      businessModel: 'Test model',
      fundingRequired: 50000.0,
      currency: 'USD',
      businessStage: 'mvp',
      useOfFunds: 'Test use of funds',
      status: status,
      businessLogoUrl: null,
      proposalImageUrl: null,
      supportingDocumentUrls: [],
      createdAt: DateTime(2024, 1, 1),
      updatedAt: DateTime(2024, 1, 1),
    );
  }

  /// Helper to wrap widget with necessary providers and MaterialApp
  Widget wrapWithProviders(
    Widget widget, {
    AsyncValue<List<Proposal>>? proposalsOverride,
  }) {
    return ProviderScope(
      overrides: [
        if (proposalsOverride != null)
          userProposalsProvider.overrideWith(
            (ref) => Stream.value(proposalsOverride.value!),
          ),
      ],
      child: MaterialApp(
        home: widget,
      ),
    );
  }

  group('ProposalListScreen Widget Tests', () {
    testWidgets('shows loading indicator initially', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProposalsProvider.overrideWith(
              (ref) => Stream<List<Proposal>>.value([]).asBroadcastStream(),
            ),
          ],
          child: const MaterialApp(
            home: ProposalListScreen(),
          ),
        ),
      );

      // Assert - CircularProgressIndicator should be visible during loading
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('displays list of proposals using ProposalCard widgets',
        (WidgetTester tester) async {
      // Arrange
      final proposals = [
        createTestProposal(id: 'proposal-1', businessName: 'Business One'),
        createTestProposal(id: 'proposal-2', businessName: 'Business Two'),
        createTestProposal(id: 'proposal-3', businessName: 'Business Three'),
      ];

      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: AsyncValue.data(proposals),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ProposalCard), findsNWidgets(3));
      expect(find.text('Business One'), findsOneWidget);
      expect(find.text('Business Two'), findsOneWidget);
      expect(find.text('Business Three'), findsOneWidget);
    });

    testWidgets('shows empty state when no proposals exist',
        (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: const AsyncValue.data([]),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('No proposals yet'), findsOneWidget);
      expect(find.text('Create your first proposal!'), findsOneWidget);
      expect(find.byIcon(Icons.business_center_outlined), findsOneWidget);
      expect(find.text('Create Proposal'), findsOneWidget);
    });

    testWidgets('FAB navigates to create screen', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: const AsyncValue.data([]),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ProposalFormScreen), findsOneWidget);
    });

    testWidgets('card tap navigates to edit screen', (WidgetTester tester) async {
      // Arrange
      final proposals = [
        createTestProposal(id: 'proposal-1', businessName: 'Business One'),
      ];

      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: AsyncValue.data(proposals),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byType(ProposalCard));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ProposalFormScreen), findsOneWidget);
    });

    testWidgets('shows error state if stream errors', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProposalsProvider.overrideWith(
              (ref) => Stream<List<Proposal>>.error(
                Exception('Failed to load proposals'),
              ),
            ),
          ],
          child: const MaterialApp(
            home: ProposalListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Error loading proposals'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(
        find.textContaining('Exception: Failed to load proposals'),
        findsOneWidget,
      );
    });

    testWidgets('displays app bar with correct title', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: const AsyncValue.data([]),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('My Proposals'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
    });

    testWidgets('FAB displays correct label and icon', (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: const AsyncValue.data([]),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('New Proposal'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsAtLeastNWidgets(1));
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('displays status badge on each card', (WidgetTester tester) async {
      // Arrange
      final proposals = [
        createTestProposal(id: 'proposal-1', status: 'published'),
        createTestProposal(id: 'proposal-2', status: 'draft'),
        createTestProposal(id: 'proposal-3', status: 'closed'),
      ];

      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: AsyncValue.data(proposals),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Published'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
    });

    testWidgets('status badge displays correct icon for published status',
        (WidgetTester tester) async {
      // Arrange
      final proposals = [
        createTestProposal(id: 'proposal-1', status: 'published'),
      ];

      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: AsyncValue.data(proposals),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.public), findsOneWidget);
    });

    testWidgets('status badge displays correct icon for draft status',
        (WidgetTester tester) async {
      // Arrange
      final proposals = [
        createTestProposal(id: 'proposal-1', status: 'draft'),
      ];

      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: AsyncValue.data(proposals),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.edit_note), findsOneWidget);
    });

    testWidgets('status badge displays correct icon for closed status',
        (WidgetTester tester) async {
      // Arrange
      final proposals = [
        createTestProposal(id: 'proposal-1', status: 'closed'),
      ];

      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: AsyncValue.data(proposals),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    });

    testWidgets('status badge displays correct icon for removed status',
        (WidgetTester tester) async {
      // Arrange
      final proposals = [
        createTestProposal(id: 'proposal-1', status: 'removed'),
      ];

      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: AsyncValue.data(proposals),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.block), findsOneWidget);
    });

    testWidgets('proposals are displayed in a scrollable list',
        (WidgetTester tester) async {
      // Arrange
      final proposals = List.generate(
        20,
        (index) => createTestProposal(
          id: 'proposal-$index',
          businessName: 'Business $index',
        ),
      );

      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: AsyncValue.data(proposals),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ListView), findsOneWidget);
      // Only visible cards are rendered in the viewport
      expect(find.byType(ProposalCard), findsAtLeastNWidgets(1));
      
      // Verify that scrolling reveals more items
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      
      // After scrolling, we should still find ProposalCards
      expect(find.byType(ProposalCard), findsAtLeastNWidgets(1));
    });

    testWidgets('empty state button navigates to create screen',
        (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: const AsyncValue.data([]),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Create Proposal'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ProposalFormScreen), findsOneWidget);
    });

    testWidgets('renders correctly with single proposal',
        (WidgetTester tester) async {
      // Arrange
      final proposals = [
        createTestProposal(id: 'proposal-1', businessName: 'Single Business'),
      ];

      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: AsyncValue.data(proposals),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ProposalCard), findsOneWidget);
      expect(find.text('Single Business'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('status badge is positioned at top-right of card',
        (WidgetTester tester) async {
      // Arrange
      final proposals = [
        createTestProposal(id: 'proposal-1', status: 'published'),
      ];

      await tester.pumpWidget(
        wrapWithProviders(
          const ProposalListScreen(),
          proposalsOverride: AsyncValue.data(proposals),
        ),
      );
      await tester.pumpAndSettle();

      // Assert - Verify Stack is used for positioning
      expect(find.byType(Stack), findsAtLeastNWidgets(1));
      
      // Find the Positioned widget that contains the status badge
      final positionedFinder = find.descendant(
        of: find.byType(Stack),
        matching: find.byType(Positioned),
      );
      expect(positionedFinder, findsAtLeastNWidgets(1));
    });

    testWidgets('shows delete confirmation dialog and deletes on confirm',
        (WidgetTester tester) async {
      final fakeRepo = _FakeProposalRepository();
      final proposals = [
        createTestProposal(id: 'proposal-del-1', businessName: 'Delete Me'),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProposalsProvider.overrideWith((ref) => Stream.value(proposals)),
            proposalRepositoryProvider.overrideWithValue(fakeRepo),
            firebaseStorageProvider.overrideWithValue(_FakeStorage()),
          ],
          child: const MaterialApp(home: ProposalListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('delete_proposal_proposal-del-1')));
      await tester.pumpAndSettle();

      expect(find.text('Delete proposal'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(fakeRepo.deleteCalled, isTrue);
      expect(fakeRepo.deletedId, 'proposal-del-1');
      expect(find.text('Proposal deleted'), findsOneWidget);
    });

    testWidgets('does not delete when confirmation is cancelled',
        (WidgetTester tester) async {
      final fakeRepo = _FakeProposalRepository();
      final proposals = [
        createTestProposal(id: 'proposal-del-2', businessName: 'Keep Me'),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProposalsProvider.overrideWith((ref) => Stream.value(proposals)),
            proposalRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(home: ProposalListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('delete_proposal_proposal-del-2')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(fakeRepo.deleteCalled, isFalse);
    });
  });
}
