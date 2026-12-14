import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/app/providers.dart';
import 'package:invest_bridge/features/admin/data/admin_repository.dart';
import 'package:invest_bridge/features/admin/providers/admin_providers.dart';

void main() {
  group('Admin Providers Tests', () {
    late FakeFirebaseFirestore fakeFirestore;
    late ProviderContainer container;

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
    });

    tearDown(() {
      container.dispose();
    });

    test('adminRepositoryProvider provides AdminRepository instance', () {
      container = ProviderContainer(
        overrides: [
          firebaseFirestoreProvider.overrideWithValue(fakeFirestore),
        ],
      );
      final adminRepository = container.read(adminRepositoryProvider);

      expect(adminRepository, isA<AdminRepository>());
    });

    group('platformStatisticsProvider', () {
      test('returns platform statistics with counts', () async {
        // Setup test data
        await fakeFirestore.collection('users').doc('user1').set({
          'uid': 'user1',
          'fullName': 'Test User',
          'email': 'test@example.com',
          'role': 'entrepreneur',
          'accountStatus': 'active',
          'profileComplete': true,
          'createdAt': Timestamp.now(),
        });

        await fakeFirestore.collection('proposals').doc('proposal1').set({
          'entrepreneurId': 'user1',
          'businessName': 'Test Business',
          'tagline': 'Test Tagline',
          'industry': 'Technology',
          'category': 'Software',
          'description': 'Test Description',
          'problemStatement': 'Test Problem',
          'solution': 'Test Solution',
          'targetMarket': 'Test Market',
          'businessModel': 'Test Model',
          'fundingRequired': 100000.0,
          'currency': 'USD',
          'businessStage': 'mvp',
          'useOfFunds': 'Test Use',
          'status': 'published',
          'supportingDocumentUrls': [],
          'createdAt': Timestamp.now(),
          'updatedAt': Timestamp.now(),
        });

        await fakeFirestore.collection('reports').doc('report1').set({
          'reporterId': 'user1',
          'reportedUserId': 'user2',
          'reportedProposalId': null,
          'reason': 'spam',
          'description': 'Test report',
          'status': 'unresolved',
          'submittedAt': Timestamp.now(),
        });

        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final stats = await container.read(platformStatisticsProvider.future);

        expect(stats['users'], equals(1));
        expect(stats['proposals'], equals(1));
        expect(stats['unresolvedReports'], equals(1));
      });

      test('returns zero counts when no data exists', () async {
        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final stats = await container.read(platformStatisticsProvider.future);

        expect(stats['users'], equals(0));
        expect(stats['proposals'], equals(0));
        expect(stats['unresolvedReports'], equals(0));
      });
    });

    group('allUsersProvider', () {
      setUp(() async {
        // Setup test users
        await fakeFirestore.collection('users').doc('user1').set({
          'uid': 'user1',
          'fullName': 'John Doe',
          'email': 'john@example.com',
          'role': 'entrepreneur',
          'accountStatus': 'active',
          'profileComplete': true,
          'createdAt': Timestamp.now(),
        });

        await fakeFirestore.collection('users').doc('user2').set({
          'uid': 'user2',
          'fullName': 'Jane Smith',
          'email': 'jane@example.com',
          'role': 'investor',
          'accountStatus': 'active',
          'profileComplete': true,
          'createdAt': Timestamp.now(),
        });
      });

      test('fetches all users without search query', () async {
        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final users = await container.read(allUsersProvider(null).future);

        expect(users, hasLength(2));
        expect(users[0].fullName, equals('John Doe'));
        expect(users[1].fullName, equals('Jane Smith'));
      });

      test('filters users by name when search query is provided', () async {
        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final users = await container.read(allUsersProvider('john').future);

        expect(users, hasLength(1));
        expect(users[0].fullName, equals('John Doe'));
      });

      test('filters users by email when search query is provided', () async {
        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final users = await container.read(allUsersProvider('jane@example').future);

        expect(users, hasLength(1));
        expect(users[0].email, equals('jane@example.com'));
      });

      test('returns empty list when no users match search query', () async {
        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final users = await container.read(allUsersProvider('nonexistent').future);

        expect(users, isEmpty);
      });
    });

    group('allProposalsProvider', () {
      setUp(() async {
        // Setup test proposals
        await fakeFirestore.collection('proposals').doc('proposal1').set({
          'entrepreneurId': 'user1',
          'businessName': 'Tech Startup',
          'tagline': 'Innovative Solutions',
          'industry': 'Technology',
          'category': 'Software',
          'description': 'Test Description',
          'problemStatement': 'Test Problem',
          'solution': 'Test Solution',
          'targetMarket': 'Test Market',
          'businessModel': 'Test Model',
          'fundingRequired': 100000.0,
          'currency': 'USD',
          'businessStage': 'mvp',
          'useOfFunds': 'Test Use',
          'status': 'published',
          'supportingDocumentUrls': [],
          'createdAt': Timestamp.now(),
          'updatedAt': Timestamp.now(),
        });

        await fakeFirestore.collection('proposals').doc('proposal2').set({
          'entrepreneurId': 'user2',
          'businessName': 'Healthcare App',
          'tagline': 'Better Health',
          'industry': 'Healthcare',
          'category': 'Mobile',
          'description': 'Test Description',
          'problemStatement': 'Test Problem',
          'solution': 'Test Solution',
          'targetMarket': 'Test Market',
          'businessModel': 'Test Model',
          'fundingRequired': 50000.0,
          'currency': 'USD',
          'businessStage': 'idea',
          'useOfFunds': 'Test Use',
          'status': 'draft',
          'supportingDocumentUrls': [],
          'createdAt': Timestamp.now(),
          'updatedAt': Timestamp.now(),
        });

        // Setup user data for entrepreneur name filtering
        await fakeFirestore.collection('users').doc('user1').set({
          'uid': 'user1',
          'fullName': 'John Entrepreneur',
          'email': 'john@example.com',
          'role': 'entrepreneur',
          'accountStatus': 'active',
          'profileComplete': true,
          'createdAt': Timestamp.now(),
        });

        await fakeFirestore.collection('users').doc('user2').set({
          'uid': 'user2',
          'fullName': 'Jane Founder',
          'email': 'jane@example.com',
          'role': 'entrepreneur',
          'accountStatus': 'active',
          'profileComplete': true,
          'createdAt': Timestamp.now(),
        });
      });

      test('fetches all proposals without search query', () async {
        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final proposals = await container.read(allProposalsProvider(null).future);

        expect(proposals, hasLength(2));
      });

      test('filters proposals by business name when search query is provided',
          () async {
        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final proposals = await container.read(allProposalsProvider('tech').future);

        expect(proposals, hasLength(1));
        expect(proposals[0].businessName, equals('Tech Startup'));
      });

      test('returns empty list when no proposals match search query', () async {
        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final proposals =
            await container.read(allProposalsProvider('nonexistent').future);

        expect(proposals, isEmpty);
      });
    });

    group('allReportsProvider', () {
      setUp(() async {
        // Setup test reports with explicit ordering (report1 newer than report2)
        await fakeFirestore.collection('reports').doc('report1').set({
          'reporterId': 'user1',
          'reportedUserId': 'user2',
          'reportedProposalId': null,
          'reason': 'spam',
          'description': 'Spamming users',
          'status': 'unresolved',
          'submittedAt': Timestamp.fromDate(DateTime(2024, 1, 2)),
        });

        await fakeFirestore.collection('reports').doc('report2').set({
          'reporterId': 'user3',
          'reportedUserId': null,
          'reportedProposalId': 'proposal1',
          'reason': 'inappropriate',
          'description': 'Inappropriate content',
          'status': 'resolved',
          'submittedAt': Timestamp.fromDate(DateTime(2024, 1, 1)),
          'resolvedAt': Timestamp.fromDate(DateTime(2024, 1, 1, 12)),
        });
      });

      test('fetches all reports', () async {
        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final reports = await container.read(allReportsProvider.future);

        expect(reports, hasLength(2));
        expect(reports[0].reason, equals('spam'));
        expect(reports[1].reason, equals('inappropriate'));
      });

      test('returns empty list when no reports exist', () async {
        // Clear all reports
        final reportDocs = await fakeFirestore.collection('reports').get();
        for (var doc in reportDocs.docs) {
          await doc.reference.delete();
        }

        container = ProviderContainer(
          overrides: [
            adminRepositoryProvider.overrideWithValue(
              AdminRepository(firestore: fakeFirestore),
            ),
          ],
        );

        final reports = await container.read(allReportsProvider.future);

        expect(reports, isEmpty);
      });
    });
  });
}
