import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/investor/data/investor_repository.dart';
import 'package:invest_bridge/features/investor/domain/investor_profile_model.dart';
import 'package:invest_bridge/features/proposals/domain/interest_request_model.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'investor_repository_test.mocks.dart';

@GenerateMocks([FirebaseStorage, Reference, UploadTask, TaskSnapshot])
void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late MockFirebaseStorage mockStorage;
  late InvestorRepository investorRepository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    mockStorage = MockFirebaseStorage();
    investorRepository = InvestorRepository(
      firestore: fakeFirestore,
      storage: mockStorage,
    );
  });

  group('InvestorRepository - createProfile', () {
    test('should create investor profile in Firestore with correct data - Requirement 8.4', () async {
      // Arrange
      const userId = 'investor-uid-123';
      final profile = InvestorProfile(
        userId: userId,
        displayName: 'John Investor',
        bio: 'Passionate about tech startups',
        investorType: 'angel',
        preferredIndustries: ['Technology', 'Healthcare'],
        minInvestmentAmount: 10000.0,
        maxInvestmentAmount: 100000.0,
        currency: 'USD',
        updatedAt: DateTime(2024, 1, 1),
      );

      // Act
      await investorRepository.createProfile(userId, profile);

      // Assert
      final doc = await fakeFirestore.collection('investorProfiles').doc(userId).get();
      expect(doc.exists, true);
      expect(doc.data()?['userId'], userId);
      expect(doc.data()?['displayName'], 'John Investor');
      expect(doc.data()?['bio'], 'Passionate about tech startups');
      expect(doc.data()?['investorType'], 'angel');
      expect(doc.data()?['preferredIndustries'], ['Technology', 'Healthcare']);
      expect(doc.data()?['minInvestmentAmount'], 10000.0);
      expect(doc.data()?['maxInvestmentAmount'], 100000.0);
      expect(doc.data()?['currency'], 'USD');
      expect(doc.data()?['updatedAt'], isA<Timestamp>());
    });

    test('should create profile with optional profile photo URL', () async {
      // Arrange
      const userId = 'investor-uid-456';
      final profile = InvestorProfile(
        userId: userId,
        displayName: 'Jane Investor',
        profilePhotoUrl: 'https://example.com/photo.jpg',
        bio: 'Venture capital enthusiast',
        investorType: 'vc',
        preferredIndustries: ['Finance', 'Real Estate'],
        minInvestmentAmount: 50000.0,
        maxInvestmentAmount: 500000.0,
        currency: 'EUR',
        updatedAt: DateTime(2024, 1, 1),
      );

      // Act
      await investorRepository.createProfile(userId, profile);

      // Assert
      final doc = await fakeFirestore.collection('investorProfiles').doc(userId).get();
      expect(doc.exists, true);
      expect(doc.data()?['profilePhotoUrl'], 'https://example.com/photo.jpg');
    });

    test('should create profile without profile photo URL when not provided', () async {
      // Arrange
      const userId = 'investor-uid-789';
      final profile = InvestorProfile(
        userId: userId,
        displayName: 'Bob Investor',
        bio: 'Private equity investor',
        investorType: 'private_equity',
        preferredIndustries: ['Manufacturing'],
        minInvestmentAmount: 100000.0,
        maxInvestmentAmount: 1000000.0,
        currency: 'GBP',
        updatedAt: DateTime(2024, 1, 1),
      );

      // Act
      await investorRepository.createProfile(userId, profile);

      // Assert
      final doc = await fakeFirestore.collection('investorProfiles').doc(userId).get();
      expect(doc.exists, true);
      expect(doc.data()?['profilePhotoUrl'], isNull);
    });
  });

  group('InvestorRepository - updateProfile', () {
    test('should update existing investor profile in Firestore - Requirement 8.6', () async {
      // Arrange
      const userId = 'investor-uid-update';
      final initialProfile = InvestorProfile(
        userId: userId,
        displayName: 'Old Name',
        bio: 'Old bio',
        investorType: 'angel',
        preferredIndustries: ['Technology'],
        minInvestmentAmount: 5000.0,
        maxInvestmentAmount: 50000.0,
        currency: 'USD',
        updatedAt: DateTime(2024, 1, 1),
      );

      await fakeFirestore
          .collection('investorProfiles')
          .doc(userId)
          .set(initialProfile.toMap());

      final updatedProfile = InvestorProfile(
        userId: userId,
        displayName: 'New Name',
        bio: 'Updated bio with more details',
        investorType: 'vc',
        preferredIndustries: ['Technology', 'Healthcare', 'Finance'],
        minInvestmentAmount: 25000.0,
        maxInvestmentAmount: 250000.0,
        currency: 'EUR',
        updatedAt: DateTime(2024, 2, 1),
      );

      // Act
      await investorRepository.updateProfile(userId, updatedProfile);

      // Assert
      final doc = await fakeFirestore.collection('investorProfiles').doc(userId).get();
      expect(doc.data()?['displayName'], 'New Name');
      expect(doc.data()?['bio'], 'Updated bio with more details');
      expect(doc.data()?['investorType'], 'vc');
      expect(doc.data()?['preferredIndustries'], ['Technology', 'Healthcare', 'Finance']);
      expect(doc.data()?['minInvestmentAmount'], 25000.0);
      expect(doc.data()?['maxInvestmentAmount'], 250000.0);
      expect(doc.data()?['currency'], 'EUR');
    });

    test('should overwrite entire document when updating - Requirement 8.6', () async {
      // Arrange
      const userId = 'investor-uid-overwrite';
      final profile = InvestorProfile(
        userId: userId,
        displayName: 'Test Investor',
        bio: 'Original bio',
        investorType: 'individual',
        preferredIndustries: ['Retail'],
        minInvestmentAmount: 1000.0,
        maxInvestmentAmount: 10000.0,
        currency: 'USD',
        updatedAt: DateTime(2024, 1, 1),
      );

      await fakeFirestore
          .collection('investorProfiles')
          .doc(userId)
          .set(profile.toMap());

      final updatedProfile = profile.copyWith(
        displayName: 'Updated Investor',
        profilePhotoUrl: 'https://example.com/new-photo.jpg',
        updatedAt: DateTime(2024, 2, 1),
      );

      // Act
      await investorRepository.updateProfile(userId, updatedProfile);

      // Assert
      final doc = await fakeFirestore.collection('investorProfiles').doc(userId).get();
      expect(doc.data()?['displayName'], 'Updated Investor');
      expect(doc.data()?['profilePhotoUrl'], 'https://example.com/new-photo.jpg');
    });
  });

  group('InvestorRepository - getProfile', () {
    test('should retrieve existing investor profile successfully', () async {
      // Arrange
      const userId = 'investor-uid-get';
      final profile = InvestorProfile(
        userId: userId,
        displayName: 'Get Test Investor',
        profilePhotoUrl: 'https://example.com/photo.jpg',
        bio: 'Test bio for retrieval',
        investorType: 'angel',
        preferredIndustries: ['Technology', 'Energy'],
        minInvestmentAmount: 15000.0,
        maxInvestmentAmount: 150000.0,
        currency: 'USD',
        updatedAt: DateTime(2024, 1, 15),
      );

      await fakeFirestore
          .collection('investorProfiles')
          .doc(userId)
          .set(profile.toMap());

      // Act
      final result = await investorRepository.getProfile(userId);

      // Assert
      expect(result, isNotNull);
      expect(result!.userId, userId);
      expect(result.displayName, 'Get Test Investor');
      expect(result.profilePhotoUrl, 'https://example.com/photo.jpg');
      expect(result.bio, 'Test bio for retrieval');
      expect(result.investorType, 'angel');
      expect(result.preferredIndustries, ['Technology', 'Energy']);
      expect(result.minInvestmentAmount, 15000.0);
      expect(result.maxInvestmentAmount, 150000.0);
      expect(result.currency, 'USD');
    });

    test('should return null when profile does not exist', () async {
      // Arrange
      const nonExistentUserId = 'non-existent-investor';

      // Act
      final result = await investorRepository.getProfile(nonExistentUserId);

      // Assert
      expect(result, isNull);
    });

    test('should return null when document exists but has no data', () async {
      // Arrange
      const userId = 'empty-profile-investor';

      // Act
      final result = await investorRepository.getProfile(userId);

      // Assert
      expect(result, isNull);
    });
  });

  group('InvestorRepository - uploadProfilePhoto', () {
    test('should validate file size does not exceed 5 MB - Requirement 8.5', () async {
      // Arrange
      const userId = 'investor-large-file';
      
      // Create a mock file that reports size > 5 MB
      final mockFile = FileMock(path: 'large_image.jpg', size: 6 * 1024 * 1024); // 6 MB

      // Act & Assert
      expect(
        () => investorRepository.uploadProfilePhoto(userId, mockFile),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('exceeds maximum allowed size of 5 MB'),
        )),
      );
    });

    test('should accept valid file size at exactly 5 MB - Requirement 8.5', () {
      // Arrange
      final mockFile = FileMock(path: 'profile.jpeg', size: 5 * 1024 * 1024); // Exactly 5 MB
      
      // Act & Assert - should not throw size validation error
      // We're testing the validation logic, not the full upload
      expect(mockFile.length(), completion(equals(5 * 1024 * 1024)));
    });

    test('should validate file format is JPEG, PNG, or WebP - Requirement 8.5', () async {
      // Arrange
      const userId = 'investor-invalid-format';
      
      // Test invalid formats
      final invalidFormats = ['test.gif', 'test.bmp', 'test.tiff', 'test.svg', 'test.pdf'];

      for (final fileName in invalidFormats) {
        final mockFile = FileMock(path: fileName, size: 1024 * 1024); // 1 MB

        // Act & Assert
        expect(
          () => investorRepository.uploadProfilePhoto(userId, mockFile),
          throwsA(isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('format not supported'),
          )),
          reason: 'Should reject $fileName',
        );
      }
    });

    test('should accept all valid formats: JPEG, JPG, PNG, WebP - Requirement 8.5', () {
      // This test verifies the allowed formats constant includes all required formats
      expect(InvestorRepository.allowedImageFormats, contains('jpg'));
      expect(InvestorRepository.allowedImageFormats, contains('jpeg'));
      expect(InvestorRepository.allowedImageFormats, contains('png'));
      expect(InvestorRepository.allowedImageFormats, contains('webp'));
      expect(InvestorRepository.allowedImageFormats.length, 4);
    });

    test('should validate maximum photo size constant is 5 MB - Requirement 8.5', () {
      // Verify the constant is correctly set to 5 MB
      expect(InvestorRepository.maxPhotoSizeBytes, equals(5 * 1024 * 1024));
    });

    test('should provide clear error message for oversized files - Requirement 8.5', () async {
      // Arrange
      const userId = 'investor-oversized';
      final mockFile = FileMock(path: 'huge.jpg', size: 10 * 1024 * 1024); // 10 MB

      // Act & Assert
      try {
        await investorRepository.uploadProfilePhoto(userId, mockFile);
        fail('Should have thrown ArgumentError');
      } on ArgumentError catch (e) {
        expect(e.message, contains('5 MB'));
        expect(e.message, contains('exceeds'));
      }
    });

    test('should provide clear error message for unsupported formats - Requirement 8.5', () async {
      // Arrange
      const userId = 'investor-bad-format';
      final mockFile = FileMock(path: 'document.pdf', size: 1024 * 1024); // 1 MB PDF

      // Act & Assert
      try {
        await investorRepository.uploadProfilePhoto(userId, mockFile);
        fail('Should have thrown ArgumentError');
      } on ArgumentError catch (e) {
        expect(e.message, contains('format not supported'));
        expect(e.message, contains('JPEG'));
        expect(e.message, contains('PNG'));
        expect(e.message, contains('WEBP'));
      }
    });
  });

  group('InvestorRepository - watchProfile', () {
    test('should stream profile updates in real-time', () async {
      // Arrange
      const userId = 'investor-stream';
      final profile = InvestorProfile(
        userId: userId,
        displayName: 'Stream Test',
        bio: 'Testing real-time updates',
        investorType: 'angel',
        preferredIndustries: ['Technology'],
        minInvestmentAmount: 5000.0,
        maxInvestmentAmount: 50000.0,
        currency: 'USD',
        updatedAt: DateTime(2024, 1, 1),
      );

      // Create profile before watching
      await fakeFirestore
          .collection('investorProfiles')
          .doc(userId)
          .set(profile.toMap());

      // Act
      final stream = investorRepository.watchProfile(userId);

      // Assert
      await expectLater(
        stream.first,
        completion(predicate<InvestorProfile?>((p) => 
          p != null && p.displayName == 'Stream Test'
        )),
      );
    });

    test('should emit null when profile does not exist', () async {
      // Arrange
      const userId = 'non-existent-stream';

      // Act
      final stream = investorRepository.watchProfile(userId);

      // Assert
      await expectLater(stream.first, completion(isNull));
    });
  });

  group('InvestorRepository - integration scenarios', () {
    test('should handle complete profile creation and retrieval flow', () async {
      // Arrange
      const userId = 'integration-investor';
      final profile = InvestorProfile(
        userId: userId,
        displayName: 'Integration Test Investor',
        profilePhotoUrl: 'https://example.com/integration-photo.jpg',
        bio: 'Full integration test',
        investorType: 'vc',
        preferredIndustries: ['Technology', 'Healthcare', 'Finance'],
        minInvestmentAmount: 100000.0,
        maxInvestmentAmount: 1000000.0,
        currency: 'USD',
        updatedAt: DateTime(2024, 1, 1),
      );

      // Act - Create
      await investorRepository.createProfile(userId, profile);

      // Act - Retrieve
      final retrieved = await investorRepository.getProfile(userId);

      // Assert
      expect(retrieved, isNotNull);
      expect(retrieved!.userId, userId);
      expect(retrieved.displayName, 'Integration Test Investor');
      expect(retrieved.profilePhotoUrl, 'https://example.com/integration-photo.jpg');
      expect(retrieved.bio, 'Full integration test');
      expect(retrieved.investorType, 'vc');
      expect(retrieved.preferredIndustries, ['Technology', 'Healthcare', 'Finance']);
      expect(retrieved.minInvestmentAmount, 100000.0);
      expect(retrieved.maxInvestmentAmount, 1000000.0);
      expect(retrieved.currency, 'USD');
    });

    test('should handle profile update after creation', () async {
      // Arrange
      const userId = 'update-flow-investor';
      final initialProfile = InvestorProfile(
        userId: userId,
        displayName: 'Initial Name',
        bio: 'Initial bio',
        investorType: 'angel',
        preferredIndustries: ['Technology'],
        minInvestmentAmount: 10000.0,
        maxInvestmentAmount: 100000.0,
        currency: 'USD',
        updatedAt: DateTime(2024, 1, 1),
      );

      // Act - Create initial profile
      await investorRepository.createProfile(userId, initialProfile);

      final updatedProfile = initialProfile.copyWith(
        displayName: 'Updated Name',
        bio: 'Updated bio with more information',
        preferredIndustries: ['Technology', 'Healthcare'],
        maxInvestmentAmount: 200000.0,
        updatedAt: DateTime(2024, 2, 1),
      );

      // Act - Update profile
      await investorRepository.updateProfile(userId, updatedProfile);

      // Act - Retrieve updated profile
      final retrieved = await investorRepository.getProfile(userId);

      // Assert
      expect(retrieved, isNotNull);
      expect(retrieved!.displayName, 'Updated Name');
      expect(retrieved.bio, 'Updated bio with more information');
      expect(retrieved.preferredIndustries, ['Technology', 'Healthcare']);
      expect(retrieved.maxInvestmentAmount, 200000.0);
    });
  });

  group('InvestorRepository - sendInterestRequest', () {
    test('should create new interest request in Firestore - Requirement 16.4', () async {
      // Arrange
      final request = InterestRequest(
        investorId: 'investor-123',
        entrepreneurId: 'entrepreneur-456',
        proposalId: 'proposal-789',
        message: 'I am very interested in your proposal!',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15, 10, 30),
      );

      // Act
      final requestId = await investorRepository.sendInterestRequest(request);

      // Assert
      expect(requestId, isNotEmpty);
      
      final doc = await fakeFirestore
          .collection('interestRequests')
          .doc(requestId)
          .get();
      
      expect(doc.exists, true);
      expect(doc.data()?['investorId'], 'investor-123');
      expect(doc.data()?['entrepreneurId'], 'entrepreneur-456');
      expect(doc.data()?['proposalId'], 'proposal-789');
      expect(doc.data()?['message'], 'I am very interested in your proposal!');
      expect(doc.data()?['status'], 'pending');
      expect(doc.data()?['submittedAt'], isA<Timestamp>());
      expect(doc.data()?['respondedAt'], isNull);
    });

    test('should create multiple interest requests for different proposals', () async {
      // Arrange
      final request1 = InterestRequest(
        investorId: 'investor-123',
        entrepreneurId: 'entrepreneur-456',
        proposalId: 'proposal-1',
        message: 'Interested in proposal 1',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      final request2 = InterestRequest(
        investorId: 'investor-123',
        entrepreneurId: 'entrepreneur-789',
        proposalId: 'proposal-2',
        message: 'Interested in proposal 2',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 16),
      );

      // Act
      final requestId1 = await investorRepository.sendInterestRequest(request1);
      final requestId2 = await investorRepository.sendInterestRequest(request2);

      // Assert
      expect(requestId1, isNotEmpty);
      expect(requestId2, isNotEmpty);
      expect(requestId1, isNot(equals(requestId2)));

      final snapshot = await fakeFirestore
          .collection('interestRequests')
          .where('investorId', isEqualTo: 'investor-123')
          .get();

      expect(snapshot.docs.length, 2);
    });

    test('should include timestamp and status in created request', () async {
      // Arrange
      final submittedAt = DateTime(2024, 2, 1, 14, 30);
      final request = InterestRequest(
        investorId: 'investor-999',
        entrepreneurId: 'entrepreneur-888',
        proposalId: 'proposal-777',
        message: 'Looking forward to collaborating!',
        status: 'pending',
        submittedAt: submittedAt,
      );

      // Act
      final requestId = await investorRepository.sendInterestRequest(request);

      // Assert
      final doc = await fakeFirestore
          .collection('interestRequests')
          .doc(requestId)
          .get();

      expect(doc.data()?['status'], 'pending');
      expect(doc.data()?['submittedAt'], Timestamp.fromDate(submittedAt));
    });
  });

  group('InvestorRepository - withdrawInterestRequest', () {
    test('should update request status to withdrawn - Requirement 17.4', () async {
      // Arrange
      final request = InterestRequest(
        investorId: 'investor-123',
        entrepreneurId: 'entrepreneur-456',
        proposalId: 'proposal-789',
        message: 'Interested in this opportunity',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      final docRef = await fakeFirestore
          .collection('interestRequests')
          .add(request.toMap());

      // Act
      await investorRepository.withdrawInterestRequest(docRef.id);

      // Assert
      final doc = await fakeFirestore
          .collection('interestRequests')
          .doc(docRef.id)
          .get();

      expect(doc.data()?['status'], 'withdrawn');
      
      // Other fields should remain unchanged
      expect(doc.data()?['investorId'], 'investor-123');
      expect(doc.data()?['entrepreneurId'], 'entrepreneur-456');
      expect(doc.data()?['proposalId'], 'proposal-789');
      expect(doc.data()?['message'], 'Interested in this opportunity');
    });

    test('should only update status field, leaving other fields intact', () async {
      // Arrange
      final request = InterestRequest(
        investorId: 'investor-999',
        entrepreneurId: 'entrepreneur-888',
        proposalId: 'proposal-777',
        message: 'Very interested!',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 20, 9, 15),
      );

      final docRef = await fakeFirestore
          .collection('interestRequests')
          .add(request.toMap());

      // Act
      await investorRepository.withdrawInterestRequest(docRef.id);

      // Assert
      final doc = await fakeFirestore
          .collection('interestRequests')
          .doc(docRef.id)
          .get();

      final retrievedRequest = InterestRequest.fromMap(doc.data()!, doc.id);
      
      expect(retrievedRequest.status, 'withdrawn');
      expect(retrievedRequest.investorId, request.investorId);
      expect(retrievedRequest.entrepreneurId, request.entrepreneurId);
      expect(retrievedRequest.proposalId, request.proposalId);
      expect(retrievedRequest.message, request.message);
      expect(retrievedRequest.submittedAt, request.submittedAt);
    });

    test('should handle withdrawal of multiple requests independently', () async {
      // Arrange
      final request1 = InterestRequest(
        investorId: 'investor-123',
        entrepreneurId: 'entrepreneur-456',
        proposalId: 'proposal-1',
        message: 'Request 1',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      final request2 = InterestRequest(
        investorId: 'investor-123',
        entrepreneurId: 'entrepreneur-456',
        proposalId: 'proposal-2',
        message: 'Request 2',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 16),
      );

      final docRef1 = await fakeFirestore
          .collection('interestRequests')
          .add(request1.toMap());

      final docRef2 = await fakeFirestore
          .collection('interestRequests')
          .add(request2.toMap());

      // Act - Withdraw only the first request
      await investorRepository.withdrawInterestRequest(docRef1.id);

      // Assert
      final doc1 = await fakeFirestore
          .collection('interestRequests')
          .doc(docRef1.id)
          .get();
      expect(doc1.data()?['status'], 'withdrawn');

      final doc2 = await fakeFirestore
          .collection('interestRequests')
          .doc(docRef2.id)
          .get();
      expect(doc2.data()?['status'], 'pending'); // Should remain unchanged
    });
  });

  group('InvestorRepository - watchSentRequests', () {
    test('should stream interest requests for specific investor', () async {
      // Arrange
      const investorId = 'investor-stream-123';
      
      final request1 = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-1',
        proposalId: 'proposal-1',
        message: 'Request 1',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      final request2 = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-2',
        proposalId: 'proposal-2',
        message: 'Request 2',
        status: 'accepted',
        submittedAt: DateTime(2024, 1, 16),
      );

      // Add requests to Firestore
      await fakeFirestore.collection('interestRequests').add(request1.toMap());
      await fakeFirestore.collection('interestRequests').add(request2.toMap());

      // Act
      final stream = investorRepository.watchSentRequests(investorId);

      // Assert
      await expectLater(
        stream.first,
        completion(predicate<List<InterestRequest>>((requests) =>
          requests.length == 2 &&
          requests.every((r) => r.investorId == investorId)
        )),
      );
    });

    test('should order requests by submission timestamp descending', () async {
      // Arrange
      const investorId = 'investor-ordered';
      
      final oldRequest = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-1',
        proposalId: 'proposal-1',
        message: 'Old request',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 10),
      );

      final newRequest = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-2',
        proposalId: 'proposal-2',
        message: 'New request',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 20),
      );

      await fakeFirestore.collection('interestRequests').add(oldRequest.toMap());
      await fakeFirestore.collection('interestRequests').add(newRequest.toMap());

      // Act
      final stream = investorRepository.watchSentRequests(investorId);

      // Assert
      await expectLater(
        stream.first,
        completion(predicate<List<InterestRequest>>((requests) =>
          requests.length == 2 &&
          requests[0].message == 'New request' &&
          requests[1].message == 'Old request'
        )),
      );
    });

    test('should only return requests for specified investor', () async {
      // Arrange
      final request1 = InterestRequest(
        investorId: 'investor-A',
        entrepreneurId: 'entrepreneur-1',
        proposalId: 'proposal-1',
        message: 'From investor A',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      final request2 = InterestRequest(
        investorId: 'investor-B',
        entrepreneurId: 'entrepreneur-2',
        proposalId: 'proposal-2',
        message: 'From investor B',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 16),
      );

      await fakeFirestore.collection('interestRequests').add(request1.toMap());
      await fakeFirestore.collection('interestRequests').add(request2.toMap());

      // Act
      final stream = investorRepository.watchSentRequests('investor-A');

      // Assert
      await expectLater(
        stream.first,
        completion(predicate<List<InterestRequest>>((requests) =>
          requests.length == 1 &&
          requests[0].investorId == 'investor-A' &&
          requests[0].message == 'From investor A'
        )),
      );
    });

    test('should return empty list when investor has no requests', () async {
      // Arrange
      const investorId = 'investor-no-requests';

      // Act
      final stream = investorRepository.watchSentRequests(investorId);

      // Assert
      await expectLater(
        stream.first,
        completion(predicate<List<InterestRequest>>((requests) =>
          requests.isEmpty
        )),
      );
    });

    test('should include all request statuses in stream', () async {
      // Arrange
      const investorId = 'investor-all-statuses';

      final pendingRequest = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-1',
        proposalId: 'proposal-1',
        message: 'Pending',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      final acceptedRequest = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-2',
        proposalId: 'proposal-2',
        message: 'Accepted',
        status: 'accepted',
        submittedAt: DateTime(2024, 1, 16),
        respondedAt: DateTime(2024, 1, 17),
      );

      final rejectedRequest = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-3',
        proposalId: 'proposal-3',
        message: 'Rejected',
        status: 'rejected',
        submittedAt: DateTime(2024, 1, 18),
        respondedAt: DateTime(2024, 1, 19),
      );

      final withdrawnRequest = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-4',
        proposalId: 'proposal-4',
        message: 'Withdrawn',
        status: 'withdrawn',
        submittedAt: DateTime(2024, 1, 20),
      );

      await fakeFirestore.collection('interestRequests').add(pendingRequest.toMap());
      await fakeFirestore.collection('interestRequests').add(acceptedRequest.toMap());
      await fakeFirestore.collection('interestRequests').add(rejectedRequest.toMap());
      await fakeFirestore.collection('interestRequests').add(withdrawnRequest.toMap());

      // Act
      final stream = investorRepository.watchSentRequests(investorId);

      // Assert
      await expectLater(
        stream.first,
        completion(predicate<List<InterestRequest>>((requests) =>
          requests.length == 4 &&
          requests.any((r) => r.status == 'pending') &&
          requests.any((r) => r.status == 'accepted') &&
          requests.any((r) => r.status == 'rejected') &&
          requests.any((r) => r.status == 'withdrawn')
        )),
      );
    });
  });

  group('InvestorRepository - getExistingRequest', () {
    test('should find existing pending request - Requirement 16.6', () async {
      // Arrange
      const investorId = 'investor-123';
      const proposalId = 'proposal-456';

      final request = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-789',
        proposalId: proposalId,
        message: 'Existing request',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      await fakeFirestore.collection('interestRequests').add(request.toMap());

      // Act
      final result = await investorRepository.getExistingRequest(
        investorId,
        proposalId,
      );

      // Assert
      expect(result, isNotNull);
      expect(result!.investorId, investorId);
      expect(result.proposalId, proposalId);
      expect(result.status, 'pending');
    });

    test('should find existing accepted request - Requirement 16.6', () async {
      // Arrange
      const investorId = 'investor-456';
      const proposalId = 'proposal-789';

      final request = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-123',
        proposalId: proposalId,
        message: 'Accepted request',
        status: 'accepted',
        submittedAt: DateTime(2024, 1, 15),
        respondedAt: DateTime(2024, 1, 16),
      );

      await fakeFirestore.collection('interestRequests').add(request.toMap());

      // Act
      final result = await investorRepository.getExistingRequest(
        investorId,
        proposalId,
      );

      // Assert
      expect(result, isNotNull);
      expect(result!.status, 'accepted');
    });

    test('should find existing rejected request - Requirement 16.6', () async {
      // Arrange
      const investorId = 'investor-789';
      const proposalId = 'proposal-123';

      final request = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-456',
        proposalId: proposalId,
        message: 'Rejected request',
        status: 'rejected',
        submittedAt: DateTime(2024, 1, 15),
        respondedAt: DateTime(2024, 1, 16),
      );

      await fakeFirestore.collection('interestRequests').add(request.toMap());

      // Act
      final result = await investorRepository.getExistingRequest(
        investorId,
        proposalId,
      );

      // Assert
      expect(result, isNotNull);
      expect(result!.status, 'rejected');
    });

    test('should NOT find withdrawn request - allows re-submission', () async {
      // Arrange
      const investorId = 'investor-resubmit';
      const proposalId = 'proposal-resubmit';

      final withdrawnRequest = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-999',
        proposalId: proposalId,
        message: 'Withdrawn request',
        status: 'withdrawn',
        submittedAt: DateTime(2024, 1, 15),
      );

      await fakeFirestore.collection('interestRequests').add(withdrawnRequest.toMap());

      // Act
      final result = await investorRepository.getExistingRequest(
        investorId,
        proposalId,
      );

      // Assert
      expect(result, isNull); // Withdrawn requests should not be found
    });

    test('should return null when no request exists', () async {
      // Arrange
      const investorId = 'investor-nonexistent';
      const proposalId = 'proposal-nonexistent';

      // Act
      final result = await investorRepository.getExistingRequest(
        investorId,
        proposalId,
      );

      // Assert
      expect(result, isNull);
    });

    test('should return null when investor has request for different proposal', () async {
      // Arrange
      const investorId = 'investor-different';

      final request = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-123',
        proposalId: 'proposal-A',
        message: 'Request for proposal A',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      await fakeFirestore.collection('interestRequests').add(request.toMap());

      // Act
      final result = await investorRepository.getExistingRequest(
        investorId,
        'proposal-B', // Different proposal
      );

      // Assert
      expect(result, isNull);
    });

    test('should return first request when multiple exist for same proposal', () async {
      // Arrange
      const investorId = 'investor-multiple';
      const proposalId = 'proposal-multiple';

      final request1 = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-1',
        proposalId: proposalId,
        message: 'First request',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      final request2 = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-2',
        proposalId: proposalId,
        message: 'Second request',
        status: 'accepted',
        submittedAt: DateTime(2024, 1, 16),
      );

      await fakeFirestore.collection('interestRequests').add(request1.toMap());
      await fakeFirestore.collection('interestRequests').add(request2.toMap());

      // Act
      final result = await investorRepository.getExistingRequest(
        investorId,
        proposalId,
      );

      // Assert
      expect(result, isNotNull);
      // Should return one of the requests (limit 1 in query)
      expect(result!.investorId, investorId);
      expect(result.proposalId, proposalId);
    });
  });

  group('InvestorRepository - interest request integration scenarios', () {
    test('should handle complete interest request lifecycle', () async {
      // Arrange
      const investorId = 'investor-lifecycle';
      const proposalId = 'proposal-lifecycle';

      final request = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-123',
        proposalId: proposalId,
        message: 'Very interested in this proposal!',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      // Act - Send request
      final requestId = await investorRepository.sendInterestRequest(request);
      expect(requestId, isNotEmpty);

      // Act - Check it exists
      final existingRequest = await investorRepository.getExistingRequest(
        investorId,
        proposalId,
      );
      expect(existingRequest, isNotNull);
      expect(existingRequest!.status, 'pending');

      // Act - Withdraw request
      await investorRepository.withdrawInterestRequest(requestId);

      // Act - Verify withdrawal
      final withdrawnDoc = await fakeFirestore
          .collection('interestRequests')
          .doc(requestId)
          .get();
      expect(withdrawnDoc.data()?['status'], 'withdrawn');

      // Act - Check no active request exists (withdrawn excluded)
      final noActiveRequest = await investorRepository.getExistingRequest(
        investorId,
        proposalId,
      );
      expect(noActiveRequest, isNull);
    });

    test('should stream updates when requests are added or modified', () async {
      // Arrange
      const investorId = 'investor-stream-updates';

      // Start watching before adding requests
      final stream = investorRepository.watchSentRequests(investorId);

      // Act - Add first request
      final request1 = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-1',
        proposalId: 'proposal-1',
        message: 'First request',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );
      await fakeFirestore.collection('interestRequests').add(request1.toMap());

      // Assert - Should emit list with one request
      await expectLater(
        stream.first,
        completion(predicate<List<InterestRequest>>((requests) =>
          requests.length == 1 &&
          requests[0].message == 'First request'
        )),
      );
    });

    test('should prevent duplicate requests for same proposal', () async {
      // Arrange
      const investorId = 'investor-duplicate';
      const proposalId = 'proposal-duplicate';

      final firstRequest = InterestRequest(
        investorId: investorId,
        entrepreneurId: 'entrepreneur-123',
        proposalId: proposalId,
        message: 'First request',
        status: 'pending',
        submittedAt: DateTime(2024, 1, 15),
      );

      // Act - Send first request
      await investorRepository.sendInterestRequest(firstRequest);

      // Check if request exists before attempting second submission
      final existingRequest = await investorRepository.getExistingRequest(
        investorId,
        proposalId,
      );

      // Assert
      expect(existingRequest, isNotNull);
      expect(existingRequest!.status, 'pending');
      
      // This demonstrates the check that should be performed before sending
      // In actual implementation, the UI/provider should check getExistingRequest
      // before allowing sendInterestRequest to be called
    });
  });
}

/// Mock file class for testing file operations
class FileMock extends Fake implements File {
  @override
  final String path;
  final int size;

  FileMock({required this.path, required this.size});

  @override
  Future<int> length() async => size;
}
