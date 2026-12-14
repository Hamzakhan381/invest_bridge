import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';

void main() {
  group('User Model', () {
    final testDate = DateTime(2024, 1, 15, 10, 30);
    
    final testUserMap = {
      'uid': 'test-uid-123',
      'fullName': 'John Doe',
      'email': 'john.doe@example.com',
      'role': 'entrepreneur',
      'accountStatus': 'active',
      'profileComplete': true,
      'createdAt': Timestamp.fromDate(testDate),
      'fcmToken': 'test-fcm-token',
    };

    final testUser = User(
      uid: 'test-uid-123',
      fullName: 'John Doe',
      email: 'john.doe@example.com',
      role: 'entrepreneur',
      accountStatus: 'active',
      profileComplete: true,
      createdAt: testDate,
      fcmToken: 'test-fcm-token',
    );

    test('fromMap should correctly deserialize a user from Firestore', () {
      final user = User.fromMap(testUserMap);

      expect(user.uid, 'test-uid-123');
      expect(user.fullName, 'John Doe');
      expect(user.email, 'john.doe@example.com');
      expect(user.role, 'entrepreneur');
      expect(user.accountStatus, 'active');
      expect(user.profileComplete, true);
      expect(user.createdAt, testDate);
      expect(user.fcmToken, 'test-fcm-token');
    });

    test('fromMap should handle null fcmToken', () {
      final mapWithoutToken = Map<String, dynamic>.from(testUserMap)
        ..remove('fcmToken');

      final user = User.fromMap(mapWithoutToken);

      expect(user.fcmToken, isNull);
    });

    test('toMap should correctly serialize a user for Firestore', () {
      final map = testUser.toMap();

      expect(map['uid'], 'test-uid-123');
      expect(map['fullName'], 'John Doe');
      expect(map['email'], 'john.doe@example.com');
      expect(map['role'], 'entrepreneur');
      expect(map['accountStatus'], 'active');
      expect(map['profileComplete'], true);
      expect((map['createdAt'] as Timestamp).toDate(), testDate);
      expect(map['fcmToken'], 'test-fcm-token');
    });

    test('copyWith should create a new instance with updated fields', () {
      final updatedUser = testUser.copyWith(
        fullName: 'Jane Doe',
        profileComplete: false,
      );

      expect(updatedUser.uid, testUser.uid);
      expect(updatedUser.fullName, 'Jane Doe');
      expect(updatedUser.email, testUser.email);
      expect(updatedUser.role, testUser.role);
      expect(updatedUser.accountStatus, testUser.accountStatus);
      expect(updatedUser.profileComplete, false);
      expect(updatedUser.createdAt, testUser.createdAt);
      expect(updatedUser.fcmToken, testUser.fcmToken);
    });

    test('copyWith should return unchanged instance when no parameters provided', () {
      final copiedUser = testUser.copyWith();

      expect(copiedUser.uid, testUser.uid);
      expect(copiedUser.fullName, testUser.fullName);
      expect(copiedUser.email, testUser.email);
      expect(copiedUser.role, testUser.role);
      expect(copiedUser.accountStatus, testUser.accountStatus);
      expect(copiedUser.profileComplete, testUser.profileComplete);
      expect(copiedUser.createdAt, testUser.createdAt);
      expect(copiedUser.fcmToken, testUser.fcmToken);
    });

    test('equality operator should return true for identical users', () {
      final user1 = User.fromMap(testUserMap);
      final user2 = User.fromMap(testUserMap);

      expect(user1 == user2, true);
      expect(user1.hashCode == user2.hashCode, true);
    });

    test('equality operator should return false for different users', () {
      final user1 = testUser;
      final user2 = testUser.copyWith(uid: 'different-uid');

      expect(user1 == user2, false);
    });

    test('toString should return formatted string representation', () {
      final userString = testUser.toString();

      expect(userString, contains('User('));
      expect(userString, contains('uid: test-uid-123'));
      expect(userString, contains('fullName: John Doe'));
      expect(userString, contains('email: john.doe@example.com'));
      expect(userString, contains('role: entrepreneur'));
      expect(userString, contains('accountStatus: active'));
      expect(userString, contains('profileComplete: true'));
    });

    test('should handle investor role', () {
      final investorMap = Map<String, dynamic>.from(testUserMap)
        ..['role'] = 'investor';

      final investor = User.fromMap(investorMap);

      expect(investor.role, 'investor');
    });

    test('should handle blocked account status', () {
      final blockedUserMap = Map<String, dynamic>.from(testUserMap)
        ..['accountStatus'] = 'blocked';

      final blockedUser = User.fromMap(blockedUserMap);

      expect(blockedUser.accountStatus, 'blocked');
    });

    test('should handle incomplete profile', () {
      final incompleteProfileMap = Map<String, dynamic>.from(testUserMap)
        ..['profileComplete'] = false;

      final userWithIncompleteProfile = User.fromMap(incompleteProfileMap);

      expect(userWithIncompleteProfile.profileComplete, false);
    });
  });
}
