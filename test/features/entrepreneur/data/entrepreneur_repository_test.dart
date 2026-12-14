import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/entrepreneur/data/entrepreneur_repository.dart';
import 'package:invest_bridge/features/entrepreneur/domain/entrepreneur_profile_model.dart';
import 'package:invest_bridge/features/proposals/domain/interest_request_model.dart';

/// Unit tests for EntrepreneurRepository
/// 
/// Note: These tests focus on Firestore operations (profile CRUD, interest request management).
/// File upload testing (uploadProfilePhoto) requires Firebase Storage emulator or integration tests
/// since it involves actual file I/O and cloud storage operations.
void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late EntrepreneurRepository repository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    repository = EntrepreneurRepository(firestore: fakeFirestore);
  });

  group('EntrepreneurRepository - createProfile', () {
    test('should create entrepreneur profile document with correct data', () async {
      // Arrange
      const userId = 'test-entrepreneur-123';
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'John Entrepreneur',
        bio: 'Experienced founder in tech industry',
        professionalBackground: 'Former CTO at TechCorp',
        location: 'San Francisco, CA',
        websiteUrl: 'https://example.com',
        linkedInUrl: 'https://linkedin.com/in/john',
        updatedAt: DateTime.now(),
      );

      // Act
      await repository.createProfile(userId, profile);

      // Assert
      final doc = await fakeFirestore.collection('entrepreneurProfiles').doc(userId).get();
      expect(doc.exists, true);
      expect(doc.data()?['userId'], userId);
      expect(doc.data()?['displayName'], 'John Entrepreneur');
      expect(doc.data()?['bio'], 'Experienced founder in tech industry');
      expect(doc.data()?['professionalBackground'], 'Former CTO at TechCorp');
      expect(doc.data()?['location'], 'San Francisco, CA');
      expect(doc.data()?['websiteUrl'], 'https://example.com');
      expect(doc.data()?['linkedInUrl'], 'https://linkedin.com/in/john');
      expect(doc.data()?['updatedAt'], isA<Timestamp>());
    });

    test('should update timestamp when creating profile', () async {
      // Arrange
      const userId = 'test-entrepreneur-456';
      final oldTimestamp = DateTime.now().subtract(const Duration(days: 1));
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Jane Entrepreneur',
        bio: 'Serial entrepreneur',
        professionalBackground: 'Founded 3 successful startups',
        location: 'New York, NY',
        updatedAt: oldTimestamp,
      );

      // Act
      await repository.createProfile(userId, profile);

      // Assert
      final doc = await fakeFirestore.collection('entrepreneurProfiles').doc(userId).get();
      final savedTimestamp = (doc.data()?['updatedAt'] as Timestamp).toDate();
      expect(savedTimestamp.isAfter(oldTimestamp), true);
    });

    test('should create profile without optional fields', () async {
      // Arrange
      const userId = 'test-entrepreneur-789';
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Minimal Entrepreneur',
        bio: 'Just starting out',
        professionalBackground: 'First-time founder',
        location: 'Remote',
        updatedAt: DateTime.now(),
      );

      // Act
      await repository.createProfile(userId, profile);

      // Assert
      final doc = await fakeFirestore.collection('entrepreneurProfiles').doc(userId).get();
      expect(doc.exists, true);
      expect(doc.data()?['websiteUrl'], null);
      expect(doc.data()?['linkedInUrl'], null);
      expect(doc.data()?['profilePhotoUrl'], null);
    });
  });

  group('EntrepreneurRepository - updateProfile', () {
    test('should update existing entrepreneur profile', () async {
      // Arrange
      const userId = 'test-entrepreneur-update-1';
      final originalProfile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Original Name',
        bio: 'Original bio',
        professionalBackground: 'Original background',
        location: 'Original Location',
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(originalProfile.toMap());

      final updatedProfile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Updated Name',
        bio: 'Updated bio with more details',
        professionalBackground: 'Updated background with achievements',
        location: 'New Location',
        websiteUrl: 'https://newsite.com',
        updatedAt: DateTime.now(),
      );

      // Act
      await repository.updateProfile(userId, updatedProfile);

      // Assert
      final doc = await fakeFirestore.collection('entrepreneurProfiles').doc(userId).get();
      expect(doc.data()?['displayName'], 'Updated Name');
      expect(doc.data()?['bio'], 'Updated bio with more details');
      expect(doc.data()?['professionalBackground'], 'Updated background with achievements');
      expect(doc.data()?['location'], 'New Location');
      expect(doc.data()?['websiteUrl'], 'https://newsite.com');
    });

    test('should update profile photo URL', () async {
      // Arrange
      const userId = 'test-entrepreneur-update-2';
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Photo Update Test',
        bio: 'Testing photo updates',
        professionalBackground: 'Background',
        location: 'Location',
        profilePhotoUrl: 'https://old-photo.com/image.jpg',
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(profile.toMap());

      final updatedProfile = profile.copyWith(
        profilePhotoUrl: 'https://new-photo.com/updated.jpg',
      );

      // Act
      await repository.updateProfile(userId, updatedProfile);

      // Assert
      final doc = await fakeFirestore.collection('entrepreneurProfiles').doc(userId).get();
      expect(doc.data()?['profilePhotoUrl'], 'https://new-photo.com/updated.jpg');
    });
  });

  group('EntrepreneurRepository - getProfile', () {
    test('should retrieve existing entrepreneur profile', () async {
      // Arrange
      const userId = 'test-entrepreneur-get-1';
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Get Test User',
        bio: 'Bio for retrieval test',
        professionalBackground: 'Background info',
        location: 'Test City',
        websiteUrl: 'https://gettest.com',
        linkedInUrl: 'https://linkedin.com/in/gettest',
        profilePhotoUrl: 'https://photo.com/test.jpg',
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(profile.toMap());

      // Act
      final result = await repository.getProfile(userId);

      // Assert
      expect(result.userId, userId);
      expect(result.displayName, 'Get Test User');
      expect(result.bio, 'Bio for retrieval test');
      expect(result.professionalBackground, 'Background info');
      expect(result.location, 'Test City');
      expect(result.websiteUrl, 'https://gettest.com');
      expect(result.linkedInUrl, 'https://linkedin.com/in/gettest');
      expect(result.profilePhotoUrl, 'https://photo.com/test.jpg');
    });

    test('should throw exception when profile does not exist', () async {
      // Arrange
      const nonExistentUserId = 'non-existent-user';

      // Act & Assert
      expect(
        () => repository.getProfile(nonExistentUserId),
        throwsA(isA<FirebaseException>().having(
          (e) => e.code,
          'code',
          'not-found',
        )),
      );
    });
  });

  group('EntrepreneurRepository - uploadProfilePhoto validation', () {
    test('should have correct maximum file size of 5 MB', () {
      expect(EntrepreneurRepository.maxProfilePhotoSize, 5 * 1024 * 1024);
    });

    test('should have correct allowed image formats', () {
      expect(
        EntrepreneurRepository.allowedImageFormats,
        ['jpg', 'jpeg', 'png', 'webp'],
      );
    });

    test('should allow JPEG format', () {
      expect(EntrepreneurRepository.allowedImageFormats.contains('jpeg'), true);
    });

    test('should allow JPG format', () {
      expect(EntrepreneurRepository.allowedImageFormats.contains('jpg'), true);
    });

    test('should allow PNG format', () {
      expect(EntrepreneurRepository.allowedImageFormats.contains('png'), true);
    });

    test('should allow WebP format', () {
      expect(EntrepreneurRepository.allowedImageFormats.contains('webp'), true);
    });

    test('should not allow GIF format', () {
      expect(EntrepreneurRepository.allowedImageFormats.contains('gif'), false);
    });

    test('should not allow BMP format', () {
      expect(EntrepreneurRepository.allowedImageFormats.contains('bmp'), false);
    });
  });

  group('EntrepreneurRepository - acceptInterestRequest', () {
    test('should update interest request status to accepted', () async {
      // Arrange
      const requestId = 'test-request-accept-1';
      final request = InterestRequest(
        id: requestId,
        investorId: 'investor-123',
        entrepreneurId: 'entrepreneur-123',
        proposalId: 'proposal-123',
        message: 'Interested in your proposal',
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      await fakeFirestore.collection('interestRequests').doc(requestId).set(request.toMap());

      // Act
      await repository.acceptInterestRequest(requestId);

      // Assert
      final doc = await fakeFirestore.collection('interestRequests').doc(requestId).get();
      expect(doc.data()?['status'], 'accepted');
      expect(doc.data()?['respondedAt'], isA<Timestamp>());
    });
  });

  group('EntrepreneurRepository - rejectInterestRequest', () {
    test('should update interest request status to rejected', () async {
      // Arrange
      const requestId = 'test-request-reject-1';
      final request = InterestRequest(
        id: requestId,
        investorId: 'investor-789',
        entrepreneurId: 'entrepreneur-789',
        proposalId: 'proposal-789',
        message: 'Interested in collaboration',
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      await fakeFirestore.collection('interestRequests').doc(requestId).set(request.toMap());

      // Act
      await repository.rejectInterestRequest(requestId);

      // Assert
      final doc = await fakeFirestore.collection('interestRequests').doc(requestId).get();
      expect(doc.data()?['status'], 'rejected');
      expect(doc.data()?['respondedAt'], isA<Timestamp>());
    });
  });

  group('EntrepreneurRepository - watchInterestRequests', () {
    test('should stream interest requests for specific entrepreneur', () async {
      // Arrange
      const entrepreneurId = 'entrepreneur-stream-1';

      final request1 = InterestRequest(
        id: 'request-1',
        investorId: 'investor-1',
        entrepreneurId: entrepreneurId,
        proposalId: 'proposal-1',
        message: 'First request',
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      final request2 = InterestRequest(
        id: 'request-2',
        investorId: 'investor-2',
        entrepreneurId: entrepreneurId,
        proposalId: 'proposal-2',
        message: 'Second request',
        status: 'pending',
        submittedAt: DateTime.now().add(const Duration(minutes: 1)),
      );

      await fakeFirestore.collection('interestRequests').doc('request-1').set(request1.toMap());
      await fakeFirestore.collection('interestRequests').doc('request-2').set(request2.toMap());

      // Act
      final stream = repository.watchInterestRequests(entrepreneurId);
      final requests = await stream.first;

      // Assert
      expect(requests.length, 2);
      expect(requests[0].id, 'request-2'); // More recent first (descending order)
      expect(requests[1].id, 'request-1');
    });

    test('should only return requests for the specified entrepreneur', () async {
      // Arrange
      const entrepreneurId1 = 'entrepreneur-filter-1';
      const entrepreneurId2 = 'entrepreneur-filter-2';

      final request1 = InterestRequest(
        id: 'request-ent1-1',
        investorId: 'investor-1',
        entrepreneurId: entrepreneurId1,
        proposalId: 'proposal-1',
        message: 'Request for entrepreneur 1',
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      final request2 = InterestRequest(
        id: 'request-ent2-1',
        investorId: 'investor-2',
        entrepreneurId: entrepreneurId2,
        proposalId: 'proposal-2',
        message: 'Request for entrepreneur 2',
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      await fakeFirestore.collection('interestRequests').doc('request-ent1-1').set(request1.toMap());
      await fakeFirestore.collection('interestRequests').doc('request-ent2-1').set(request2.toMap());

      // Act
      final stream = repository.watchInterestRequests(entrepreneurId1);
      final requests = await stream.first;

      // Assert
      expect(requests.length, 1);
      expect(requests[0].entrepreneurId, entrepreneurId1);
      expect(requests[0].id, 'request-ent1-1');
    });

    test('should update stream when new interest request is added', () async {
      // Arrange
      const entrepreneurId = 'entrepreneur-stream-update-1';
      
      final request1 = InterestRequest(
        id: 'request-initial',
        investorId: 'investor-1',
        entrepreneurId: entrepreneurId,
        proposalId: 'proposal-1',
        message: 'Initial request',
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      await fakeFirestore.collection('interestRequests').doc('request-initial').set(request1.toMap());

      // Act
      final stream = repository.watchInterestRequests(entrepreneurId);
      
      // Get initial snapshot
      final initialRequests = await stream.first;
      expect(initialRequests.length, 1);

      // Add a new request
      final request2 = InterestRequest(
        id: 'request-new',
        investorId: 'investor-2',
        entrepreneurId: entrepreneurId,
        proposalId: 'proposal-2',
        message: 'New request',
        status: 'pending',
        submittedAt: DateTime.now().add(const Duration(minutes: 1)),
      );

      await fakeFirestore.collection('interestRequests').doc('request-new').set(request2.toMap());

      // Get updated snapshot
      final updatedRequests = await stream.first;

      // Assert
      expect(updatedRequests.length, 2);
      expect(updatedRequests[0].id, 'request-new'); // Most recent first
      expect(updatedRequests[1].id, 'request-initial');
    });

    test('should update stream when interest request status changes', () async {
      // Arrange
      const entrepreneurId = 'entrepreneur-stream-status-1';
      const requestId = 'request-status-change';
      
      final request = InterestRequest(
        id: requestId,
        investorId: 'investor-1',
        entrepreneurId: entrepreneurId,
        proposalId: 'proposal-1',
        message: 'Request to be accepted',
        status: 'pending',
        submittedAt: DateTime.now(),
      );

      await fakeFirestore.collection('interestRequests').doc(requestId).set(request.toMap());

      // Act
      final stream = repository.watchInterestRequests(entrepreneurId);
      
      // Get initial snapshot
      final initialRequests = await stream.first;
      expect(initialRequests[0].status, 'pending');

      // Accept the request
      await repository.acceptInterestRequest(requestId);

      // Get updated snapshot
      final updatedRequests = await stream.first;

      // Assert
      expect(updatedRequests.length, 1);
      expect(updatedRequests[0].status, 'accepted');
      expect(updatedRequests[0].respondedAt, isNotNull);
    });

    test('should return empty list when no requests exist for entrepreneur', () async {
      // Arrange
      const entrepreneurId = 'entrepreneur-no-requests';

      // Act
      final stream = repository.watchInterestRequests(entrepreneurId);
      final requests = await stream.first;

      // Assert
      expect(requests, isEmpty);
    });
  });
}
