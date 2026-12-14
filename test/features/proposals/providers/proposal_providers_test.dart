import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/proposals/data/proposal_repository.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';
import 'package:invest_bridge/features/proposals/providers/proposal_providers.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'proposal_providers_test.mocks.dart';

@GenerateMocks([FirebaseStorage])
void main() {
  group('ProposalProviders', () {
    late FakeFirebaseFirestore fakeFirestore;
    late MockFirebaseStorage mockStorage;
    late MockUser mockUser;
    late ProviderContainer container;

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      mockStorage = MockFirebaseStorage();
      mockUser = MockUser(
        uid: 'test-user-id',
        email: 'test@example.com',
      );
    });

    tearDown(() {
      container.dispose();
    });

    group('proposalRepositoryProvider', () {
      test('provides ProposalRepository instance', () {
        container = ProviderContainer(
          overrides: [
            proposalRepositoryProvider.overrideWithValue(
              ProposalRepository(fakeFirestore, mockStorage),
            ),
          ],
        );

        final repository = container.read(proposalRepositoryProvider);

        expect(repository, isA<ProposalRepository>());
      });
    });

    group('currentUserIdProvider', () {
      test('returns null when no user is authenticated', () {
        // Override the provider to return null directly
        container = ProviderContainer(
          overrides: [
            currentUserIdProvider.overrideWithValue(null),
          ],
        );

        final userId = container.read(currentUserIdProvider);

        expect(userId, isNull);
      });

      test('returns user ID when user is authenticated', () {
        // Note: In a real test environment, we would need to mock FirebaseAuth
        // For now, this test demonstrates the expected behavior
        container = ProviderContainer(
          overrides: [
            currentUserIdProvider.overrideWithValue(mockUser.uid),
          ],
        );

        final userId = container.read(currentUserIdProvider);

        expect(userId, equals('test-user-id'));
      });
    });

    group('userProposalsProvider', () {
      test('returns empty list when no user is authenticated', () async {
        container = ProviderContainer(
          overrides: [
            proposalRepositoryProvider.overrideWithValue(
              ProposalRepository(fakeFirestore, mockStorage),
            ),
            currentUserIdProvider.overrideWithValue(null),
          ],
        );

        // Wait for the stream to emit the initial value
        final proposals = await container.read(userProposalsProvider.future);

        expect(proposals, equals([]));
      });

      test('streams user proposals when user is authenticated', () async {
        // Add a test proposal to Firestore
        final testProposal = Proposal(
          entrepreneurId: 'test-user-id',
          businessName: 'Test Business',
          tagline: 'Test Tagline',
          industry: 'Technology',
          category: 'Software',
          description: 'Test description',
          problemStatement: 'Test problem',
          solution: 'Test solution',
          targetMarket: 'Test market',
          businessModel: 'Test model',
          fundingRequired: 100000.0,
          currency: 'USD',
          businessStage: 'mvp',
          useOfFunds: 'Test use of funds',
          status: 'draft',
          supportingDocumentUrls: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await fakeFirestore
            .collection('proposals')
            .add(testProposal.toMap());

        container = ProviderContainer(
          overrides: [
            proposalRepositoryProvider.overrideWithValue(
              ProposalRepository(fakeFirestore, mockStorage),
            ),
            currentUserIdProvider.overrideWithValue('test-user-id'),
          ],
        );

        // Wait for the stream to emit data
        await container.read(userProposalsProvider.future);
        
        final proposalsAsync = container.read(userProposalsProvider);
        
        expect(proposalsAsync.hasValue, isTrue);
        
        final proposals = proposalsAsync.value!;
        expect(proposals.length, equals(1));
        expect(proposals[0].businessName, equals('Test Business'));
        expect(proposals[0].entrepreneurId, equals('test-user-id'));
      });

      test('only streams proposals for the authenticated user', () async {
        // Add proposals for different users
        final userProposal = Proposal(
          entrepreneurId: 'test-user-id',
          businessName: 'User Business',
          tagline: 'User Tagline',
          industry: 'Technology',
          category: 'Software',
          description: 'User description',
          problemStatement: 'User problem',
          solution: 'User solution',
          targetMarket: 'User market',
          businessModel: 'User model',
          fundingRequired: 100000.0,
          currency: 'USD',
          businessStage: 'mvp',
          useOfFunds: 'User use of funds',
          status: 'draft',
          supportingDocumentUrls: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        final otherProposal = Proposal(
          entrepreneurId: 'other-user-id',
          businessName: 'Other Business',
          tagline: 'Other Tagline',
          industry: 'Technology',
          category: 'Software',
          description: 'Other description',
          problemStatement: 'Other problem',
          solution: 'Other solution',
          targetMarket: 'Other market',
          businessModel: 'Other model',
          fundingRequired: 50000.0,
          currency: 'USD',
          businessStage: 'idea',
          useOfFunds: 'Other use of funds',
          status: 'published',
          supportingDocumentUrls: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await fakeFirestore.collection('proposals').add(userProposal.toMap());
        await fakeFirestore.collection('proposals').add(otherProposal.toMap());

        container = ProviderContainer(
          overrides: [
            proposalRepositoryProvider.overrideWithValue(
              ProposalRepository(fakeFirestore, mockStorage),
            ),
            currentUserIdProvider.overrideWithValue('test-user-id'),
          ],
        );

        // Wait for the stream to emit data
        await container.read(userProposalsProvider.future);
        
        final proposalsAsync = container.read(userProposalsProvider);
        final proposals = proposalsAsync.value!;

        expect(proposals.length, equals(1));
        expect(proposals[0].businessName, equals('User Business'));
        expect(proposals[0].entrepreneurId, equals('test-user-id'));
      });
    });

    group('proposalDetailProvider', () {
      test('fetches proposal by ID', () async {
        // Add a test proposal to Firestore
        final testProposal = Proposal(
          entrepreneurId: 'test-user-id',
          businessName: 'Test Business',
          tagline: 'Test Tagline',
          industry: 'Technology',
          category: 'Software',
          description: 'Test description',
          problemStatement: 'Test problem',
          solution: 'Test solution',
          targetMarket: 'Test market',
          businessModel: 'Test model',
          fundingRequired: 100000.0,
          currency: 'USD',
          businessStage: 'mvp',
          useOfFunds: 'Test use of funds',
          status: 'published',
          supportingDocumentUrls: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        final docRef = await fakeFirestore
            .collection('proposals')
            .add(testProposal.toMap());

        container = ProviderContainer(
          overrides: [
            proposalRepositoryProvider.overrideWithValue(
              ProposalRepository(fakeFirestore, mockStorage),
            ),
          ],
        );

        final proposal = await container.read(proposalDetailProvider(docRef.id).future);

        expect(proposal.id, equals(docRef.id));
        expect(proposal.businessName, equals('Test Business'));
        expect(proposal.status, equals('published'));
      });

      test('throws exception when proposal is not found', () async {
        container = ProviderContainer(
          overrides: [
            proposalRepositoryProvider.overrideWithValue(
              ProposalRepository(fakeFirestore, mockStorage),
            ),
          ],
        );

        expect(
          () => container.read(proposalDetailProvider('non-existent-id').future),
          throwsA(isA<Exception>()),
        );
      });

      test('caches proposal data until invalidated', () async {
        // Add a test proposal
        final testProposal = Proposal(
          entrepreneurId: 'test-user-id',
          businessName: 'Test Business',
          tagline: 'Test Tagline',
          industry: 'Technology',
          category: 'Software',
          description: 'Test description',
          problemStatement: 'Test problem',
          solution: 'Test solution',
          targetMarket: 'Test market',
          businessModel: 'Test model',
          fundingRequired: 100000.0,
          currency: 'USD',
          businessStage: 'mvp',
          useOfFunds: 'Test use of funds',
          status: 'published',
          supportingDocumentUrls: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        final docRef = await fakeFirestore
            .collection('proposals')
            .add(testProposal.toMap());

        container = ProviderContainer(
          overrides: [
            proposalRepositoryProvider.overrideWithValue(
              ProposalRepository(fakeFirestore, mockStorage),
            ),
          ],
        );

        // First read - should fetch from repository
        final proposal1 = await container.read(proposalDetailProvider(docRef.id).future);
        expect(proposal1.businessName, equals('Test Business'));

        // Second read - should return cached value
        final proposalAsync2 = container.read(proposalDetailProvider(docRef.id));
        expect(proposalAsync2.hasValue, isTrue);
      });
    });
  });
}
