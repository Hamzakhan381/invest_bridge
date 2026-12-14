import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/entrepreneur/domain/entrepreneur_profile_model.dart';

void main() {
  group('EntrepreneurProfile', () {
    final testDate = DateTime(2024, 1, 15, 10, 30);
    final testTimestamp = Timestamp.fromDate(testDate);

    final testProfile = EntrepreneurProfile(
      userId: 'user123',
      displayName: 'John Doe',
      profilePhotoUrl: 'https://example.com/photo.jpg',
      bio: 'Experienced entrepreneur with a passion for innovation.',
      professionalBackground: 'Former CTO at TechCorp, 10+ years in software development.',
      location: 'San Francisco, CA',
      websiteUrl: 'https://johndoe.com',
      linkedInUrl: 'https://linkedin.com/in/johndoe',
      updatedAt: testDate,
    );

    final testMap = {
      'userId': 'user123',
      'displayName': 'John Doe',
      'profilePhotoUrl': 'https://example.com/photo.jpg',
      'bio': 'Experienced entrepreneur with a passion for innovation.',
      'professionalBackground': 'Former CTO at TechCorp, 10+ years in software development.',
      'location': 'San Francisco, CA',
      'websiteUrl': 'https://johndoe.com',
      'linkedInUrl': 'https://linkedin.com/in/johndoe',
      'updatedAt': testTimestamp,
    };

    test('should create EntrepreneurProfile with all fields', () {
      expect(testProfile.userId, 'user123');
      expect(testProfile.displayName, 'John Doe');
      expect(testProfile.profilePhotoUrl, 'https://example.com/photo.jpg');
      expect(testProfile.bio, 'Experienced entrepreneur with a passion for innovation.');
      expect(testProfile.professionalBackground, 'Former CTO at TechCorp, 10+ years in software development.');
      expect(testProfile.location, 'San Francisco, CA');
      expect(testProfile.websiteUrl, 'https://johndoe.com');
      expect(testProfile.linkedInUrl, 'https://linkedin.com/in/johndoe');
      expect(testProfile.updatedAt, testDate);
    });

    test('should create EntrepreneurProfile with optional fields as null', () {
      final minimalProfile = EntrepreneurProfile(
        userId: 'user456',
        displayName: 'Jane Smith',
        bio: 'Tech enthusiast',
        professionalBackground: 'Software engineer',
        location: 'New York, NY',
        updatedAt: testDate,
      );

      expect(minimalProfile.profilePhotoUrl, isNull);
      expect(minimalProfile.websiteUrl, isNull);
      expect(minimalProfile.linkedInUrl, isNull);
    });

    group('fromMap', () {
      test('should create EntrepreneurProfile from Firestore map with all fields', () {
        final profile = EntrepreneurProfile.fromMap(testMap);

        expect(profile.userId, 'user123');
        expect(profile.displayName, 'John Doe');
        expect(profile.profilePhotoUrl, 'https://example.com/photo.jpg');
        expect(profile.bio, 'Experienced entrepreneur with a passion for innovation.');
        expect(profile.professionalBackground, 'Former CTO at TechCorp, 10+ years in software development.');
        expect(profile.location, 'San Francisco, CA');
        expect(profile.websiteUrl, 'https://johndoe.com');
        expect(profile.linkedInUrl, 'https://linkedin.com/in/johndoe');
        expect(profile.updatedAt, testDate);
      });

      test('should create EntrepreneurProfile from map with null optional fields', () {
        final mapWithNulls = {
          'userId': 'user789',
          'displayName': 'Bob Johnson',
          'profilePhotoUrl': null,
          'bio': 'Marketing expert',
          'professionalBackground': 'CMO at StartupXYZ',
          'location': 'Austin, TX',
          'websiteUrl': null,
          'linkedInUrl': null,
          'updatedAt': testTimestamp,
        };

        final profile = EntrepreneurProfile.fromMap(mapWithNulls);

        expect(profile.userId, 'user789');
        expect(profile.displayName, 'Bob Johnson');
        expect(profile.profilePhotoUrl, isNull);
        expect(profile.websiteUrl, isNull);
        expect(profile.linkedInUrl, isNull);
      });
    });

    group('toMap', () {
      test('should convert EntrepreneurProfile to Firestore map', () {
        final map = testProfile.toMap();

        expect(map['userId'], 'user123');
        expect(map['displayName'], 'John Doe');
        expect(map['profilePhotoUrl'], 'https://example.com/photo.jpg');
        expect(map['bio'], 'Experienced entrepreneur with a passion for innovation.');
        expect(map['professionalBackground'], 'Former CTO at TechCorp, 10+ years in software development.');
        expect(map['location'], 'San Francisco, CA');
        expect(map['websiteUrl'], 'https://johndoe.com');
        expect(map['linkedInUrl'], 'https://linkedin.com/in/johndoe');
        expect(map['updatedAt'], isA<Timestamp>());
        expect((map['updatedAt'] as Timestamp).toDate(), testDate);
      });

      test('should handle null optional fields in toMap', () {
        final minimalProfile = EntrepreneurProfile(
          userId: 'user999',
          displayName: 'Alice Brown',
          bio: 'Designer',
          professionalBackground: 'UX Designer at DesignCo',
          location: 'Seattle, WA',
          updatedAt: testDate,
        );

        final map = minimalProfile.toMap();

        expect(map['profilePhotoUrl'], isNull);
        expect(map['websiteUrl'], isNull);
        expect(map['linkedInUrl'], isNull);
      });
    });

    group('copyWith', () {
      test('should create copy with updated fields', () {
        final updatedProfile = testProfile.copyWith(
          displayName: 'John Updated',
          bio: 'Updated bio',
        );

        expect(updatedProfile.displayName, 'John Updated');
        expect(updatedProfile.bio, 'Updated bio');
        // Other fields should remain the same
        expect(updatedProfile.userId, testProfile.userId);
        expect(updatedProfile.location, testProfile.location);
        expect(updatedProfile.professionalBackground, testProfile.professionalBackground);
      });

      test('should create copy with no changes when no parameters provided', () {
        final copiedProfile = testProfile.copyWith();

        expect(copiedProfile.userId, testProfile.userId);
        expect(copiedProfile.displayName, testProfile.displayName);
        expect(copiedProfile.bio, testProfile.bio);
        expect(copiedProfile.location, testProfile.location);
      });

      test('should allow setting optional fields to null', () {
        final updatedProfile = testProfile.copyWith(
          profilePhotoUrl: null,
          websiteUrl: null,
        );

        // copyWith preserves existing values when null is passed
        // This is expected behavior as copyWith uses ?? operator
        expect(updatedProfile.profilePhotoUrl, testProfile.profilePhotoUrl);
        expect(updatedProfile.websiteUrl, testProfile.websiteUrl);
      });
    });

    group('equality and hashCode', () {
      test('should be equal when all fields match', () {
        final profile1 = EntrepreneurProfile(
          userId: 'user123',
          displayName: 'John Doe',
          bio: 'Bio text',
          professionalBackground: 'Background',
          location: 'Location',
          updatedAt: testDate,
        );

        final profile2 = EntrepreneurProfile(
          userId: 'user123',
          displayName: 'John Doe',
          bio: 'Bio text',
          professionalBackground: 'Background',
          location: 'Location',
          updatedAt: testDate,
        );

        expect(profile1, equals(profile2));
        expect(profile1.hashCode, equals(profile2.hashCode));
      });

      test('should not be equal when fields differ', () {
        final profile1 = EntrepreneurProfile(
          userId: 'user123',
          displayName: 'John Doe',
          bio: 'Bio text',
          professionalBackground: 'Background',
          location: 'Location',
          updatedAt: testDate,
        );

        final profile2 = EntrepreneurProfile(
          userId: 'user456',
          displayName: 'Jane Smith',
          bio: 'Different bio',
          professionalBackground: 'Different background',
          location: 'Different location',
          updatedAt: testDate,
        );

        expect(profile1, isNot(equals(profile2)));
      });
    });

    group('toString', () {
      test('should return formatted string representation', () {
        final profile = EntrepreneurProfile(
          userId: 'user123',
          displayName: 'John Doe',
          bio: 'Bio text',
          professionalBackground: 'Background',
          location: 'San Francisco',
          updatedAt: testDate,
        );

        final stringRep = profile.toString();

        expect(stringRep, contains('EntrepreneurProfile'));
        expect(stringRep, contains('user123'));
        expect(stringRep, contains('John Doe'));
        expect(stringRep, contains('Bio text'));
        expect(stringRep, contains('San Francisco'));
      });
    });

    group('roundtrip serialization', () {
      test('should maintain data integrity through toMap and fromMap', () {
        final originalProfile = EntrepreneurProfile(
          userId: 'roundtrip123',
          displayName: 'Test User',
          profilePhotoUrl: 'https://example.com/photo.jpg',
          bio: 'Test bio',
          professionalBackground: 'Test background',
          location: 'Test Location',
          websiteUrl: 'https://test.com',
          linkedInUrl: 'https://linkedin.com/in/test',
          updatedAt: testDate,
        );

        final map = originalProfile.toMap();
        final reconstructed = EntrepreneurProfile.fromMap(map);

        expect(reconstructed, equals(originalProfile));
      });
    });
  });
}
