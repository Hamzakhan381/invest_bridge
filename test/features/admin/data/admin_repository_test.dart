import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/admin/data/admin_repository.dart';
import 'package:invest_bridge/features/admin/domain/report_model.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:invest_bridge/features/proposals/domain/proposal_model.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late AdminRepository adminRepository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    adminRepository = AdminRepository(firestore: fakeFirestore);
  });

  group('AdminRepository - User Blocking and Unblocking', () {
    test('should block user successfully', () async {
      // Arrange - Requirement 22.3: Test user blocking functionality
      const userId = 'user-to-block';
      final userData = User(
        uid: userId,
        fullName: 'User To Block',
        email: 'block@example.com',
        role: 'entrepreneur',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      await fakeFirestore.collection('users').doc(userId).set(userData.toMap());

      // Act
      await adminRepository.blockUser(userId);

      // Assert
      final doc = await fakeFirestore.collection('users').doc(userId).get();
      expect(doc.exists, true);
      expect(doc.data()?['accountStatus'], 'blocked');
    });

    test('should unblock user successfully', () async {
      // Arrange - Requirement 22.4: Test user unblocking functionality
      const userId = 'user-to-unblock';
      final userData = User(
        uid: userId,
        fullName: 'User To Unblock',
        email: 'unblock@example.com',
        role: 'investor',
        accountStatus: 'blocked',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      await fakeFirestore.collection('users').doc(userId).set(userData.toMap());

      // Act
      await adminRepository.unblockUser(userId);

      // Assert
      final doc = await fakeFirestore.collection('users').doc(userId).get();
      expect(doc.exists, true);
      expect(doc.data()?['accountStatus'], 'active');
    });

    test('should handle blocking a non-existent user gracefully', () async {
      // Arrange
      const nonExistentUserId = 'non-existent-user';

      // Act & Assert - FakeFirebaseFirestore throws error for non-existent doc updates
      // In production Firestore, this would succeed but update no document
      expect(
        () => adminRepository.blockUser(nonExistentUserId),
        throwsA(isA<FirebaseException>()),
      );

      // Verify document does not exist
      final doc = await fakeFirestore
          .collection('users')
          .doc(nonExistentUserId)
          .get();
      expect(doc.exists, false);
    });

    test('should handle unblocking an already active user', () async {
      // Arrange
      const userId = 'already-active-user';
      final userData = User(
        uid: userId,
        fullName: 'Already Active',
        email: 'active@example.com',
        role: 'entrepreneur',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      await fakeFirestore.collection('users').doc(userId).set(userData.toMap());

      // Act
      await adminRepository.unblockUser(userId);

      // Assert - Should remain active
      final doc = await fakeFirestore.collection('users').doc(userId).get();
      expect(doc.data()?['accountStatus'], 'active');
    });

    test('should handle blocking an already blocked user', () async {
      // Arrange
      const userId = 'already-blocked-user';
      final userData = User(
        uid: userId,
        fullName: 'Already Blocked',
        email: 'blocked@example.com',
        role: 'investor',
        accountStatus: 'blocked',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      await fakeFirestore.collection('users').doc(userId).set(userData.toMap());

      // Act
      await adminRepository.blockUser(userId);

      // Assert - Should remain blocked
      final doc = await fakeFirestore.collection('users').doc(userId).get();
      expect(doc.data()?['accountStatus'], 'blocked');
    });

    test('should block multiple users independently', () async {
      // Arrange
      const user1Id = 'user-1';
      const user2Id = 'user-2';

      final user1Data = User(
        uid: user1Id,
        fullName: 'User One',
        email: 'user1@example.com',
        role: 'entrepreneur',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      final user2Data = User(
        uid: user2Id,
        fullName: 'User Two',
        email: 'user2@example.com',
        role: 'investor',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      await fakeFirestore.collection('users').doc(user1Id).set(user1Data.toMap());
      await fakeFirestore.collection('users').doc(user2Id).set(user2Data.toMap());

      // Act
      await adminRepository.blockUser(user1Id);

      // Assert
      final doc1 = await fakeFirestore.collection('users').doc(user1Id).get();
      final doc2 = await fakeFirestore.collection('users').doc(user2Id).get();

      expect(doc1.data()?['accountStatus'], 'blocked');
      expect(doc2.data()?['accountStatus'], 'active'); // User 2 should remain active
    });
  });

  group('AdminRepository - Proposal Removal', () {
    test('should remove proposal successfully', () async {
      // Arrange - Requirement 23.3: Test proposal removal
      const proposalId = 'proposal-to-remove';
      final proposalData = Proposal(
        id: proposalId,
        entrepreneurId: 'entrepreneur-123',
        businessName: 'Test Business',
        tagline: 'Test Tagline',
        industry: 'Technology',
        category: 'Software',
        description: 'Test Description',
        problemStatement: 'Test Problem',
        solution: 'Test Solution',
        targetMarket: 'Test Market',
        businessModel: 'Test Model',
        fundingRequired: 100000.0,
        currency: 'USD',
        businessStage: 'mvp',
        useOfFunds: 'Test Use',
        status: 'published',
        supportingDocumentUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('proposals')
          .doc(proposalId)
          .set(proposalData.toMap());

      // Act
      await adminRepository.removeProposal(proposalId);

      // Assert
      final doc = await fakeFirestore.collection('proposals').doc(proposalId).get();
      expect(doc.exists, true);
      expect(doc.data()?['status'], 'removed');
    });

    test('should remove draft proposal', () async {
      // Arrange
      const proposalId = 'draft-proposal';
      final proposalData = Proposal(
        id: proposalId,
        entrepreneurId: 'entrepreneur-456',
        businessName: 'Draft Business',
        tagline: 'Draft Tagline',
        industry: 'Finance',
        category: 'FinTech',
        description: 'Draft Description',
        problemStatement: 'Draft Problem',
        solution: 'Draft Solution',
        targetMarket: 'Draft Market',
        businessModel: 'Draft Model',
        fundingRequired: 50000.0,
        currency: 'EUR',
        businessStage: 'idea',
        useOfFunds: 'Draft Use',
        status: 'draft',
        supportingDocumentUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('proposals')
          .doc(proposalId)
          .set(proposalData.toMap());

      // Act
      await adminRepository.removeProposal(proposalId);

      // Assert
      final doc = await fakeFirestore.collection('proposals').doc(proposalId).get();
      expect(doc.data()?['status'], 'removed');
    });

    test('should remove closed proposal', () async {
      // Arrange
      const proposalId = 'closed-proposal';
      final proposalData = Proposal(
        id: proposalId,
        entrepreneurId: 'entrepreneur-789',
        businessName: 'Closed Business',
        tagline: 'Closed Tagline',
        industry: 'Healthcare',
        category: 'MedTech',
        description: 'Closed Description',
        problemStatement: 'Closed Problem',
        solution: 'Closed Solution',
        targetMarket: 'Closed Market',
        businessModel: 'Closed Model',
        fundingRequired: 200000.0,
        currency: 'GBP',
        businessStage: 'growth',
        useOfFunds: 'Closed Use',
        status: 'closed',
        supportingDocumentUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('proposals')
          .doc(proposalId)
          .set(proposalData.toMap());

      // Act
      await adminRepository.removeProposal(proposalId);

      // Assert
      final doc = await fakeFirestore.collection('proposals').doc(proposalId).get();
      expect(doc.data()?['status'], 'removed');
    });

    test('should handle removing already removed proposal', () async {
      // Arrange
      const proposalId = 'already-removed';
      final proposalData = Proposal(
        id: proposalId,
        entrepreneurId: 'entrepreneur-999',
        businessName: 'Already Removed',
        tagline: 'Already Removed Tagline',
        industry: 'Education',
        category: 'EdTech',
        description: 'Already Removed Description',
        problemStatement: 'Already Removed Problem',
        solution: 'Already Removed Solution',
        targetMarket: 'Already Removed Market',
        businessModel: 'Already Removed Model',
        fundingRequired: 75000.0,
        currency: 'USD',
        businessStage: 'prototype',
        useOfFunds: 'Already Removed Use',
        status: 'removed',
        supportingDocumentUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('proposals')
          .doc(proposalId)
          .set(proposalData.toMap());

      // Act
      await adminRepository.removeProposal(proposalId);

      // Assert - Should remain removed
      final doc = await fakeFirestore.collection('proposals').doc(proposalId).get();
      expect(doc.data()?['status'], 'removed');
    });

    test('should throw exception when removing non-existent proposal', () async {
      // Arrange
      const nonExistentProposalId = 'non-existent-proposal';

      // Act & Assert - Should throw FirebaseException
      expect(
        () => adminRepository.removeProposal(nonExistentProposalId),
        throwsA(isA<FirebaseException>()),
      );
    });
  });

  group('AdminRepository - Report Submission, Resolution, and Dismissal', () {
    test('should submit report successfully', () async {
      // Arrange - Requirement 24.3: Test report submission
      final report = Report(
        reporterId: 'reporter-123',
        reportedUserId: 'reported-user-456',
        reason: 'Spam',
        description: 'This user is posting spam content',
        status: 'pending', // Will be overridden to 'unresolved'
        submittedAt: DateTime.now().subtract(const Duration(hours: 1)),
      );

      // Act
      await adminRepository.submitReport(report);

      // Assert
      final querySnapshot = await fakeFirestore.collection('reports').get();
      expect(querySnapshot.docs.length, 1);

      final submittedReport = Report.fromMap(
        querySnapshot.docs.first.data(),
        querySnapshot.docs.first.id,
      );
      expect(submittedReport.reporterId, 'reporter-123');
      expect(submittedReport.reportedUserId, 'reported-user-456');
      expect(submittedReport.reason, 'Spam');
      expect(submittedReport.description, 'This user is posting spam content');
      expect(submittedReport.status, 'unresolved');
      expect(submittedReport.submittedAt, isNotNull);
    });

    test('should submit report against proposal', () async {
      // Arrange
      final report = Report(
        reporterId: 'reporter-789',
        reportedProposalId: 'proposal-123',
        reason: 'Inappropriate Content',
        description: 'This proposal contains inappropriate content',
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      // Act
      await adminRepository.submitReport(report);

      // Assert
      final querySnapshot = await fakeFirestore.collection('reports').get();
      expect(querySnapshot.docs.length, 1);

      final submittedReport = Report.fromMap(
        querySnapshot.docs.first.data(),
        querySnapshot.docs.first.id,
      );
      expect(submittedReport.reportedProposalId, 'proposal-123');
      expect(submittedReport.reportedUserId, isNull);
      expect(submittedReport.reason, 'Inappropriate Content');
    });

    test('should resolve report successfully', () async {
      // Arrange - Requirement 24.4: Test report resolution
      final report = Report(
        reporterId: 'reporter-321',
        reportedUserId: 'reported-user-654',
        reason: 'Harassment',
        description: 'User is harassing other users',
        status: 'unresolved',
        submittedAt: DateTime.now(),
      );

      final docRef = await fakeFirestore.collection('reports').add(report.toMap());
      final reportId = docRef.id;

      // Act
      await adminRepository.resolveReport(reportId);

      // Assert
      final doc = await fakeFirestore.collection('reports').doc(reportId).get();
      expect(doc.exists, true);
      expect(doc.data()?['status'], 'resolved');
      expect(doc.data()?['resolvedAt'], isNotNull);
      expect(doc.data()?['resolvedAt'], isA<Timestamp>());
    });

    test('should dismiss report successfully', () async {
      // Arrange - Requirement 24.4: Test report dismissal
      final report = Report(
        reporterId: 'reporter-111',
        reportedProposalId: 'proposal-999',
        reason: 'False Report',
        description: 'This report is not valid',
        status: 'unresolved',
        submittedAt: DateTime.now(),
      );

      final docRef = await fakeFirestore.collection('reports').add(report.toMap());
      final reportId = docRef.id;

      // Act
      await adminRepository.dismissReport(reportId);

      // Assert
      final doc = await fakeFirestore.collection('reports').doc(reportId).get();
      expect(doc.exists, true);
      expect(doc.data()?['status'], 'dismissed');
      expect(doc.data()?['resolvedAt'], isNotNull);
      expect(doc.data()?['resolvedAt'], isA<Timestamp>());
    });

    test('should retrieve all reports ordered by submission date', () async {
      // Arrange
      final report1 = Report(
        reporterId: 'reporter-1',
        reportedUserId: 'user-1',
        reason: 'Spam',
        description: 'First report',
        status: 'unresolved',
        submittedAt: DateTime.now().subtract(const Duration(days: 2)),
      );

      final report2 = Report(
        reporterId: 'reporter-2',
        reportedProposalId: 'proposal-2',
        reason: 'Inappropriate',
        description: 'Second report',
        status: 'resolved',
        submittedAt: DateTime.now().subtract(const Duration(days: 1)),
      );

      final report3 = Report(
        reporterId: 'reporter-3',
        reportedUserId: 'user-3',
        reason: 'Harassment',
        description: 'Third report',
        status: 'unresolved',
        submittedAt: DateTime.now(),
      );

      await fakeFirestore.collection('reports').add(report1.toMap());
      await fakeFirestore.collection('reports').add(report2.toMap());
      await fakeFirestore.collection('reports').add(report3.toMap());

      // Act
      final reports = await adminRepository.getAllReports();

      // Assert
      expect(reports.length, 3);
      // Should be ordered by submittedAt descending (most recent first)
      expect(reports[0].description, 'Third report');
      expect(reports[1].description, 'Second report');
      expect(reports[2].description, 'First report');
    });

    test('should handle resolving already resolved report', () async {
      // Arrange
      final report = Report(
        reporterId: 'reporter-222',
        reportedUserId: 'user-222',
        reason: 'Resolved',
        description: 'Already resolved report',
        status: 'resolved',
        submittedAt: DateTime.now().subtract(const Duration(days: 1)),
        resolvedAt: DateTime.now().subtract(const Duration(hours: 1)),
      );

      final docRef = await fakeFirestore.collection('reports').add(report.toMap());
      final reportId = docRef.id;

      // Act
      await adminRepository.resolveReport(reportId);

      // Assert - Should update resolvedAt timestamp
      final doc = await fakeFirestore.collection('reports').doc(reportId).get();
      expect(doc.data()?['status'], 'resolved');
      expect(doc.data()?['resolvedAt'], isNotNull);
    });

    test('should handle dismissing already dismissed report', () async {
      // Arrange
      final report = Report(
        reporterId: 'reporter-333',
        reportedProposalId: 'proposal-333',
        reason: 'Dismissed',
        description: 'Already dismissed report',
        status: 'dismissed',
        submittedAt: DateTime.now().subtract(const Duration(days: 1)),
        resolvedAt: DateTime.now().subtract(const Duration(hours: 1)),
      );

      final docRef = await fakeFirestore.collection('reports').add(report.toMap());
      final reportId = docRef.id;

      // Act
      await adminRepository.dismissReport(reportId);

      // Assert - Should update resolvedAt timestamp
      final doc = await fakeFirestore.collection('reports').doc(reportId).get();
      expect(doc.data()?['status'], 'dismissed');
      expect(doc.data()?['resolvedAt'], isNotNull);
    });

    test('should submit multiple reports independently', () async {
      // Arrange
      final report1 = Report(
        reporterId: 'reporter-a',
        reportedUserId: 'user-a',
        reason: 'Spam',
        description: 'Report A',
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      final report2 = Report(
        reporterId: 'reporter-b',
        reportedProposalId: 'proposal-b',
        reason: 'Inappropriate',
        description: 'Report B',
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      // Act
      await adminRepository.submitReport(report1);
      await adminRepository.submitReport(report2);

      // Assert
      final querySnapshot = await fakeFirestore.collection('reports').get();
      expect(querySnapshot.docs.length, 2);

      final reports = querySnapshot.docs
          .map((doc) => Report.fromMap(doc.data(), doc.id))
          .toList();

      expect(reports.any((r) => r.description == 'Report A'), true);
      expect(reports.any((r) => r.description == 'Report B'), true);
      expect(reports.every((r) => r.status == 'unresolved'), true);
    });
  });

  group('AdminRepository - Platform Statistics Aggregation', () {
    test('should return correct platform statistics with no data', () async {
      // Arrange - Requirement 24.3, 24.4: Test statistics aggregation
      // No data in the database

      // Act
      final stats = await adminRepository.getPlatformStatistics();

      // Assert
      expect(stats['users'], 0);
      expect(stats['proposals'], 0);
      expect(stats['unresolvedReports'], 0);
    });

    test('should count total registered users correctly', () async {
      // Arrange
      final user1 = User(
        uid: 'user-1',
        fullName: 'User One',
        email: 'user1@example.com',
        role: 'entrepreneur',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      final user2 = User(
        uid: 'user-2',
        fullName: 'User Two',
        email: 'user2@example.com',
        role: 'investor',
        accountStatus: 'blocked',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      final user3 = User(
        uid: 'user-3',
        fullName: 'User Three',
        email: 'user3@example.com',
        role: 'admin',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      await fakeFirestore.collection('users').doc('user-1').set(user1.toMap());
      await fakeFirestore.collection('users').doc('user-2').set(user2.toMap());
      await fakeFirestore.collection('users').doc('user-3').set(user3.toMap());

      // Act
      final stats = await adminRepository.getPlatformStatistics();

      // Assert
      expect(stats['users'], 3);
    });

    test('should count only published proposals', () async {
      // Arrange
      final publishedProposal1 = Proposal(
        id: 'proposal-1',
        entrepreneurId: 'entrepreneur-1',
        businessName: 'Published Business 1',
        tagline: 'Tagline 1',
        industry: 'Technology',
        category: 'Software',
        description: 'Description 1',
        problemStatement: 'Problem 1',
        solution: 'Solution 1',
        targetMarket: 'Market 1',
        businessModel: 'Model 1',
        fundingRequired: 100000.0,
        currency: 'USD',
        businessStage: 'mvp',
        useOfFunds: 'Use 1',
        status: 'published',
        supportingDocumentUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final publishedProposal2 = Proposal(
        id: 'proposal-2',
        entrepreneurId: 'entrepreneur-2',
        businessName: 'Published Business 2',
        tagline: 'Tagline 2',
        industry: 'Finance',
        category: 'FinTech',
        description: 'Description 2',
        problemStatement: 'Problem 2',
        solution: 'Solution 2',
        targetMarket: 'Market 2',
        businessModel: 'Model 2',
        fundingRequired: 200000.0,
        currency: 'EUR',
        businessStage: 'growth',
        useOfFunds: 'Use 2',
        status: 'published',
        supportingDocumentUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final draftProposal = Proposal(
        id: 'proposal-3',
        entrepreneurId: 'entrepreneur-3',
        businessName: 'Draft Business',
        tagline: 'Draft Tagline',
        industry: 'Healthcare',
        category: 'MedTech',
        description: 'Draft Description',
        problemStatement: 'Draft Problem',
        solution: 'Draft Solution',
        targetMarket: 'Draft Market',
        businessModel: 'Draft Model',
        fundingRequired: 150000.0,
        currency: 'GBP',
        businessStage: 'idea',
        useOfFunds: 'Draft Use',
        status: 'draft',
        supportingDocumentUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final closedProposal = Proposal(
        id: 'proposal-4',
        entrepreneurId: 'entrepreneur-4',
        businessName: 'Closed Business',
        tagline: 'Closed Tagline',
        industry: 'Education',
        category: 'EdTech',
        description: 'Closed Description',
        problemStatement: 'Closed Problem',
        solution: 'Closed Solution',
        targetMarket: 'Closed Market',
        businessModel: 'Closed Model',
        fundingRequired: 75000.0,
        currency: 'USD',
        businessStage: 'prototype',
        useOfFunds: 'Closed Use',
        status: 'closed',
        supportingDocumentUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('proposals')
          .doc('proposal-1')
          .set(publishedProposal1.toMap());
      await fakeFirestore
          .collection('proposals')
          .doc('proposal-2')
          .set(publishedProposal2.toMap());
      await fakeFirestore
          .collection('proposals')
          .doc('proposal-3')
          .set(draftProposal.toMap());
      await fakeFirestore
          .collection('proposals')
          .doc('proposal-4')
          .set(closedProposal.toMap());

      // Act
      final stats = await adminRepository.getPlatformStatistics();

      // Assert - Only published proposals should be counted
      expect(stats['proposals'], 2);
    });

    test('should count only unresolved reports', () async {
      // Arrange
      final unresolvedReport1 = Report(
        reporterId: 'reporter-1',
        reportedUserId: 'user-1',
        reason: 'Spam',
        description: 'Unresolved report 1',
        status: 'unresolved',
        submittedAt: DateTime.now(),
      );

      final unresolvedReport2 = Report(
        reporterId: 'reporter-2',
        reportedProposalId: 'proposal-2',
        reason: 'Inappropriate',
        description: 'Unresolved report 2',
        status: 'unresolved',
        submittedAt: DateTime.now(),
      );

      final resolvedReport = Report(
        reporterId: 'reporter-3',
        reportedUserId: 'user-3',
        reason: 'Harassment',
        description: 'Resolved report',
        status: 'resolved',
        submittedAt: DateTime.now().subtract(const Duration(days: 1)),
        resolvedAt: DateTime.now(),
      );

      final dismissedReport = Report(
        reporterId: 'reporter-4',
        reportedProposalId: 'proposal-4',
        reason: 'False Report',
        description: 'Dismissed report',
        status: 'dismissed',
        submittedAt: DateTime.now().subtract(const Duration(days: 2)),
        resolvedAt: DateTime.now(),
      );

      await fakeFirestore.collection('reports').add(unresolvedReport1.toMap());
      await fakeFirestore.collection('reports').add(unresolvedReport2.toMap());
      await fakeFirestore.collection('reports').add(resolvedReport.toMap());
      await fakeFirestore.collection('reports').add(dismissedReport.toMap());

      // Act
      final stats = await adminRepository.getPlatformStatistics();

      // Assert - Only unresolved reports should be counted
      expect(stats['unresolvedReports'], 2);
    });

    test('should return complete statistics with all data types', () async {
      // Arrange - Create comprehensive test data
      // Add users
      final user1 = User(
        uid: 'user-stats-1',
        fullName: 'Stats User 1',
        email: 'stats1@example.com',
        role: 'entrepreneur',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      final user2 = User(
        uid: 'user-stats-2',
        fullName: 'Stats User 2',
        email: 'stats2@example.com',
        role: 'investor',
        accountStatus: 'active',
        profileComplete: true,
        createdAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('users')
          .doc('user-stats-1')
          .set(user1.toMap());
      await fakeFirestore
          .collection('users')
          .doc('user-stats-2')
          .set(user2.toMap());

      // Add published proposals
      final publishedProposal = Proposal(
        id: 'proposal-stats-1',
        entrepreneurId: 'user-stats-1',
        businessName: 'Stats Business',
        tagline: 'Stats Tagline',
        industry: 'Technology',
        category: 'Software',
        description: 'Stats Description',
        problemStatement: 'Stats Problem',
        solution: 'Stats Solution',
        targetMarket: 'Stats Market',
        businessModel: 'Stats Model',
        fundingRequired: 100000.0,
        currency: 'USD',
        businessStage: 'mvp',
        useOfFunds: 'Stats Use',
        status: 'published',
        supportingDocumentUrls: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('proposals')
          .doc('proposal-stats-1')
          .set(publishedProposal.toMap());

      // Add unresolved reports
      final unresolvedReport = Report(
        reporterId: 'user-stats-2',
        reportedProposalId: 'proposal-stats-1',
        reason: 'Test',
        description: 'Stats report',
        status: 'unresolved',
        submittedAt: DateTime.now(),
      );

      await fakeFirestore.collection('reports').add(unresolvedReport.toMap());

      // Act
      final stats = await adminRepository.getPlatformStatistics();

      // Assert
      expect(stats['users'], 2);
      expect(stats['proposals'], 1);
      expect(stats['unresolvedReports'], 1);
      expect(stats.keys.length, 3);
    });

    test('should handle statistics with large numbers', () async {
      // Arrange - Create multiple users and proposals
      for (int i = 0; i < 10; i++) {
        final user = User(
          uid: 'user-$i',
          fullName: 'User $i',
          email: 'user$i@example.com',
          role: i % 2 == 0 ? 'entrepreneur' : 'investor',
          accountStatus: 'active',
          profileComplete: true,
          createdAt: DateTime.now(),
        );
        await fakeFirestore.collection('users').doc('user-$i').set(user.toMap());

        if (i % 2 == 0) {
          // Create proposals for entrepreneurs
          final proposal = Proposal(
            id: 'proposal-$i',
            entrepreneurId: 'user-$i',
            businessName: 'Business $i',
            tagline: 'Tagline $i',
            industry: 'Technology',
            category: 'Software',
            description: 'Description $i',
            problemStatement: 'Problem $i',
            solution: 'Solution $i',
            targetMarket: 'Market $i',
            businessModel: 'Model $i',
            fundingRequired: 100000.0 * (i + 1),
            currency: 'USD',
            businessStage: 'mvp',
            useOfFunds: 'Use $i',
            status: 'published',
            supportingDocumentUrls: [],
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
          await fakeFirestore
              .collection('proposals')
              .doc('proposal-$i')
              .set(proposal.toMap());
        }
      }

      // Act
      final stats = await adminRepository.getPlatformStatistics();

      // Assert
      expect(stats['users'], 10);
      expect(stats['proposals'], 5); // 5 entrepreneurs with published proposals
    });
  });
}

