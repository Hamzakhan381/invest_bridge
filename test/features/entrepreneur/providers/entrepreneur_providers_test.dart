import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/entrepreneur/data/entrepreneur_repository.dart';
import 'package:invest_bridge/features/entrepreneur/domain/entrepreneur_profile_model.dart';
import 'package:invest_bridge/features/entrepreneur/providers/entrepreneur_providers.dart';

/// Unit tests for Entrepreneur Providers
/// 
/// **Validates: Requirements 7.1, 7.3**
/// 
/// These tests verify that:
/// - entrepreneurRepositoryProvider correctly provides an EntrepreneurRepository instance
/// - entrepreneurProfileProvider fetches entrepreneur profiles by user ID
/// - watchEntrepreneurProfileProvider streams real-time profile updates
void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late EntrepreneurRepository repository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    repository = EntrepreneurRepository(firestore: fakeFirestore);
  });

  group('entrepreneurRepositoryProvider', () {
    test('should provide EntrepreneurRepository instance', () {
      // Arrange
      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      final result = container.read(entrepreneurRepositoryProvider);

      // Assert
      expect(result, isA<EntrepreneurRepository>());
    });
  });

  group('entrepreneurProfileProvider', () {
    test('should fetch entrepreneur profile by user ID', () async {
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
        profilePhotoUrl: 'https://photo.com/john.jpg',
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(profile.toMap());

      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      final result = await container.read(entrepreneurProfileProvider(userId).future);

      // Assert
      expect(result.userId, userId);
      expect(result.displayName, 'John Entrepreneur');
      expect(result.bio, 'Experienced founder in tech industry');
      expect(result.professionalBackground, 'Former CTO at TechCorp');
      expect(result.location, 'San Francisco, CA');
      expect(result.websiteUrl, 'https://example.com');
      expect(result.linkedInUrl, 'https://linkedin.com/in/john');
      expect(result.profilePhotoUrl, 'https://photo.com/john.jpg');
    });

    test('should return loading state initially', () {
      // Arrange
      const userId = 'test-entrepreneur-456';
      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      final result = container.read(entrepreneurProfileProvider(userId));

      // Assert
      expect(result, isA<AsyncLoading>());
    });

    test('should return error state when profile does not exist', () async {
      // Arrange
      const userId = 'non-existent-user';
      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      try {
        await container.read(entrepreneurProfileProvider(userId).future);
        fail('Expected FirebaseException to be thrown');
      } catch (error) {
        // Assert
        expect(error, isA<FirebaseException>());
        expect((error as FirebaseException).code, 'not-found');
      }
    });

    test('should fetch profile with minimal required fields', () async {
      // Arrange
      const userId = 'test-entrepreneur-minimal';
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Minimal User',
        bio: 'Just starting out',
        professionalBackground: 'First-time founder',
        location: 'Remote',
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(profile.toMap());

      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      final result = await container.read(entrepreneurProfileProvider(userId).future);

      // Assert
      expect(result.userId, userId);
      expect(result.displayName, 'Minimal User');
      expect(result.websiteUrl, null);
      expect(result.linkedInUrl, null);
      expect(result.profilePhotoUrl, null);
    });

    test('should cache profile data until invalidated', () async {
      // Arrange
      const userId = 'test-entrepreneur-cache';
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Cache Test',
        bio: 'Testing caching behavior',
        professionalBackground: 'Background',
        location: 'Location',
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(profile.toMap());

      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act - First read
      final result1 = await container.read(entrepreneurProfileProvider(userId).future);

      // Update the profile in Firestore
      final updatedProfile = profile.copyWith(
        displayName: 'Updated Cache Test',
      );
      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(updatedProfile.toMap());

      // Second read without invalidation - should return cached data
      final result2 = await container.read(entrepreneurProfileProvider(userId).future);

      // Assert - Should be the same (cached)
      expect(result1.displayName, result2.displayName);
      expect(result2.displayName, 'Cache Test'); // Not updated

      // Invalidate and read again
      container.invalidate(entrepreneurProfileProvider(userId));
      final result3 = await container.read(entrepreneurProfileProvider(userId).future);

      // Assert - Should be updated
      expect(result3.displayName, 'Updated Cache Test');
    });
  });

  group('watchEntrepreneurProfileProvider', () {
    test('should stream entrepreneur profile by user ID', () async {
      // Arrange
      const userId = 'test-entrepreneur-stream-123';
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Stream Test User',
        bio: 'Testing real-time updates',
        professionalBackground: 'Background info',
        location: 'Test City',
        websiteUrl: 'https://streamtest.com',
        profilePhotoUrl: 'https://photo.com/stream.jpg',
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(profile.toMap());

      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      final sub = container.listen(
        watchEntrepreneurProfileProvider(userId),
        (previous, next) {},
      );

      // Wait for stream to populate
      await Future.delayed(const Duration(milliseconds: 100));

      final result = sub.read().value!;

      // Assert
      expect(result.userId, userId);
      expect(result.displayName, 'Stream Test User');
      expect(result.bio, 'Testing real-time updates');
      expect(result.location, 'Test City');
      expect(result.websiteUrl, 'https://streamtest.com');
      expect(result.profilePhotoUrl, 'https://photo.com/stream.jpg');
    });

    test('should emit updates when profile changes', () async {
      // Arrange
      const userId = 'test-entrepreneur-stream-update';
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Original Name',
        bio: 'Original bio',
        professionalBackground: 'Original background',
        location: 'Original Location',
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(profile.toMap());

      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      final sub = container.listen(
        watchEntrepreneurProfileProvider(userId),
        (previous, next) {},
      );

      // Wait for initial state
      await Future.delayed(const Duration(milliseconds: 100));

      final initialProfile = sub.read().value!;
      expect(initialProfile.displayName, 'Original Name');
      expect(initialProfile.bio, 'Original bio');

      // Update the profile
      final updatedProfile = profile.copyWith(
        displayName: 'Updated Name',
        bio: 'Updated bio',
      );
      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(updatedProfile.toMap());

      // Wait for stream to update
      await Future.delayed(const Duration(milliseconds: 100));

      final finalProfile = sub.read().value!;

      // Assert
      expect(finalProfile.displayName, 'Updated Name');
      expect(finalProfile.bio, 'Updated bio');
    });

    test('should emit error when profile does not exist', () async {
      // Arrange
      const userId = 'non-existent-stream-user';
      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      final sub = container.listen(
        watchEntrepreneurProfileProvider(userId),
        (previous, next) {},
      );

      // Wait for stream to process
      await Future.delayed(const Duration(milliseconds: 100));

      // Assert
      expect(sub.read().hasError, true);
      expect(sub.read().error, isA<FirebaseException>());
      expect((sub.read().error as FirebaseException).code, 'not-found');
    });

    test('should return loading state initially', () {
      // Arrange
      const userId = 'test-entrepreneur-stream-loading';
      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      final result = container.read(watchEntrepreneurProfileProvider(userId));

      // Assert
      expect(result, isA<AsyncLoading>());
    });

    test('should stream profile photo URL updates', () async {
      // Arrange
      const userId = 'test-entrepreneur-stream-photo';
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Photo Stream Test',
        bio: 'Testing photo updates',
        professionalBackground: 'Background',
        location: 'Location',
        profilePhotoUrl: 'https://photo.com/original.jpg',
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(profile.toMap());

      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      final sub = container.listen(
        watchEntrepreneurProfileProvider(userId),
        (previous, next) {},
      );

      // Wait for initial state
      await Future.delayed(const Duration(milliseconds: 100));

      final initialProfile = sub.read().value!;
      expect(initialProfile.profilePhotoUrl, 'https://photo.com/original.jpg');

      // Update the profile photo
      final updatedProfile = profile.copyWith(
        profilePhotoUrl: 'https://photo.com/updated.jpg',
      );
      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(updatedProfile.toMap());

      // Wait for stream to update
      await Future.delayed(const Duration(milliseconds: 100));

      final finalProfile = sub.read().value!;

      // Assert
      expect(finalProfile.profilePhotoUrl, 'https://photo.com/updated.jpg');
    });

    test('should stream optional field updates', () async {
      // Arrange
      const userId = 'test-entrepreneur-stream-optional';
      final profile = EntrepreneurProfile(
        userId: userId,
        displayName: 'Optional Fields Test',
        bio: 'Testing optional field updates',
        professionalBackground: 'Background',
        location: 'Location',
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(profile.toMap());

      final container = ProviderContainer(
        overrides: [
          entrepreneurRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Act
      final sub = container.listen(
        watchEntrepreneurProfileProvider(userId),
        (previous, next) {},
      );

      // Wait for initial state
      await Future.delayed(const Duration(milliseconds: 100));

      final initialProfile = sub.read().value!;
      expect(initialProfile.websiteUrl, null);
      expect(initialProfile.linkedInUrl, null);

      // Update with optional fields
      final updatedProfile = profile.copyWith(
        websiteUrl: 'https://newsite.com',
        linkedInUrl: 'https://linkedin.com/in/test',
      );
      await fakeFirestore.collection('entrepreneurProfiles').doc(userId).set(updatedProfile.toMap());

      // Wait for stream to update
      await Future.delayed(const Duration(milliseconds: 100));

      final finalProfile = sub.read().value!;

      // Assert
      expect(finalProfile.websiteUrl, 'https://newsite.com');
      expect(finalProfile.linkedInUrl, 'https://linkedin.com/in/test');
    });
  });
}
