import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/investor/presentation/discovery_feed_screen.dart';
import 'package:invest_bridge/features/proposals/data/proposal_repository.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';
import 'package:invest_bridge/features/proposals/presentation/widgets/proposal_card.dart';
import 'package:invest_bridge/features/proposals/providers/proposal_providers.dart';
import 'package:mockito/mockito.dart';

class _FakeStorage extends Mock implements FirebaseStorage {}

class _FakeProposalRepository extends ProposalRepository {
  final List<Proposal> allProposals;

  _FakeProposalRepository(this.allProposals)
      : super(FakeFirebaseFirestore(), _FakeStorage());

  @override
  Future<List<Proposal>> getPublishedProposals({
    int limit = 20,
    String? startAfter,
  }) async {
    int startIndex = 0;
    if (startAfter != null) {
      final idx = allProposals.indexWhere((p) => p.id == startAfter);
      if (idx != -1) startIndex = idx + 1;
    }
    return allProposals.skip(startIndex).take(limit).toList();
  }

  @override
  Future<List<Proposal>> searchProposals(
    String searchQuery, {
    ProposalFilters? filters,
    int limit = 100,
  }) async {
    return allProposals.where((p) {
      if (searchQuery.isNotEmpty) {
        final q = searchQuery.toLowerCase();
        if (!p.businessName.toLowerCase().contains(q) &&
            !p.tagline.toLowerCase().contains(q)) {
          return false;
        }
      }
      if (filters != null) {
        if (filters.industry != null && p.industry != filters.industry) {
          return false;
        }
        if (filters.category != null && p.category != filters.category) {
          return false;
        }
        if (filters.businessStage != null &&
            p.businessStage != filters.businessStage) {
          return false;
        }
        if (filters.minFunding != null &&
            p.fundingRequired < filters.minFunding!) {
          return false;
        }
        if (filters.maxFunding != null &&
            p.fundingRequired > filters.maxFunding!) {
          return false;
        }
      }
      return true;
    }).toList();
  }
}

void main() {
  Proposal makeProposal(
    String id,
    String name, {
    String tagline = 'Great startup',
    String industry = 'technology',
    String category = 'saas',
    String stage = 'mvp',
    double funding = 100000,
  }) {
    return Proposal(
      id: id,
      entrepreneurId: 'ent-1',
      businessName: name,
      tagline: tagline,
      industry: industry,
      category: category,
      description: 'Desc',
      problemStatement: 'Prob',
      solution: 'Sol',
      targetMarket: 'Market',
      businessModel: 'Model',
      fundingRequired: funding,
      currency: 'USD',
      businessStage: stage,
      useOfFunds: 'Growth',
      status: 'published',
      supportingDocumentUrls: const [],
      createdAt: DateTime(2024, 1, 1),
      updatedAt: DateTime(2024, 1, 1),
    );
  }

  Widget buildFeed(_FakeProposalRepository repo) {
    return ProviderScope(
      overrides: [
        proposalRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaterialApp(
        home: DiscoveryFeedScreen(),
      ),
    );
  }

  group('DiscoveryFeedScreen Widget Tests', () {
    testWidgets('debounces search input and filters results', (tester) async {
      final repo = _FakeProposalRepository([
        makeProposal('p1', 'SolarGrid', tagline: 'Clean energy'),
        makeProposal('p2', 'MediCare AI', tagline: 'Health diagnostics'),
      ]);

      await tester.pumpWidget(buildFeed(repo));
      await tester.pumpAndSettle();

      expect(find.text('SolarGrid'), findsOneWidget);
      expect(find.text('MediCare AI'), findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('discovery_search_field')), 'Solar');
      // Wait past 300ms debounce
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('SolarGrid'), findsOneWidget);
      expect(find.text('MediCare AI'), findsNothing);
    });

    testWidgets('shows empty criteria message when no proposals match',
        (tester) async {
      final repo = _FakeProposalRepository([
        makeProposal('p1', 'SolarGrid'),
      ]);

      await tester.pumpWidget(buildFeed(repo));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('discovery_search_field')), 'NonExistent');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('No proposals match your criteria.'), findsOneWidget);
    });

    testWidgets('applies funding range filter and combined criteria',
        (tester) async {
      final repo = _FakeProposalRepository([
        makeProposal('p1', 'Seed Tech', funding: 25000),
        makeProposal('p2', 'Scale Tech', funding: 500000),
      ]);

      await tester.pumpWidget(buildFeed(repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('toggle_filters_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('min_funding_field')), '100000');
      await tester.tap(find.byKey(const Key('apply_funding_button')));
      await tester.pumpAndSettle();

      expect(find.text('Seed Tech'), findsNothing);
      expect(find.text('Scale Tech'), findsOneWidget);
    });

    testWidgets('paginates 20 proposals per page with Load More button',
        (tester) async {
      final proposals = List.generate(
        25,
        (i) => makeProposal('p$i', 'Startup $i'),
      );
      final repo = _FakeProposalRepository(proposals);

      await tester.pumpWidget(buildFeed(repo));
      await tester.pumpAndSettle();

      expect(find.byType(ProposalCard), findsWidgets);

      await tester.scrollUntilVisible(
        find.byKey(const Key('load_more_button')),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.byKey(const Key('load_more_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('load_more_button')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Startup 24'),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Startup 24'), findsOneWidget);
    });
  });
}
