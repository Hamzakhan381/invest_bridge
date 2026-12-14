import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:invest_bridge/features/auth/data/auth_service.dart';

import 'auth_service_test.mocks.dart';

@GenerateMocks([
  firebase_auth.FirebaseAuth,
  firebase_auth.UserCredential,
  firebase_auth.User,
])
void main() {
  late MockFirebaseAuth mockFirebaseAuth;
  late FirebaseAuthService authService;
  late MockUserCredential mockUserCredential;
  late MockUser mockUser;

  setUp(() {
    mockFirebaseAuth = MockFirebaseAuth();
    mockUserCredential = MockUserCredential();
    mockUser = MockUser();
    authService = FirebaseAuthService(firebaseAuth: mockFirebaseAuth);
  });

  group('AuthService - Registration', () {
    const testEmail = 'test@example.com';
    const testPassword = 'password123';
    const testFullName = 'Test User';
    const testRole = 'entrepreneur';

    test('registerWithEmailAndPassword succeeds with valid credentials', () async {
      // Arrange
      when(mockFirebaseAuth.createUserWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenAnswer((_) async => mockUserCredential);

      when(mockUserCredential.user).thenReturn(mockUser);
      when(mockUser.updateDisplayName(testFullName)).thenAnswer((_) async => {});

      // Act
      final result = await authService.registerWithEmailAndPassword(
        testEmail,
        testPassword,
        testFullName,
        testRole,
      );

      // Assert
      expect(result, equals(mockUserCredential));
      verify(mockFirebaseAuth.createUserWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).called(1);
      verify(mockUser.updateDisplayName(testFullName)).called(1);
    });

    test('registerWithEmailAndPassword throws AuthException for email-already-in-use', () async {
      // Arrange
      when(mockFirebaseAuth.createUserWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenThrow(
        firebase_auth.FirebaseAuthException(code: 'email-already-in-use'),
      );

      // Act & Assert
      expect(
        () => authService.registerWithEmailAndPassword(
          testEmail,
          testPassword,
          testFullName,
          testRole,
        ),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'An account with this email already exists.' &&
              e.code == 'email-already-in-use'),
        ),
      );
    });

    test('registerWithEmailAndPassword throws AuthException for weak-password', () async {
      // Arrange
      when(mockFirebaseAuth.createUserWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenThrow(
        firebase_auth.FirebaseAuthException(code: 'weak-password'),
      );

      // Act & Assert
      expect(
        () => authService.registerWithEmailAndPassword(
          testEmail,
          testPassword,
          testFullName,
          testRole,
        ),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'Password is too weak. Please use a stronger password.' &&
              e.code == 'weak-password'),
        ),
      );
    });

    test('registerWithEmailAndPassword throws AuthException for invalid-email', () async {
      // Arrange
      when(mockFirebaseAuth.createUserWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenThrow(
        firebase_auth.FirebaseAuthException(code: 'invalid-email'),
      );

      // Act & Assert
      expect(
        () => authService.registerWithEmailAndPassword(
          testEmail,
          testPassword,
          testFullName,
          testRole,
        ),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'The email address is invalid.' &&
              e.code == 'invalid-email'),
        ),
      );
    });

    test('registerWithEmailAndPassword throws generic AuthException for unknown error', () async {
      // Arrange
      when(mockFirebaseAuth.createUserWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenThrow(Exception('Unknown error'));

      // Act & Assert
      expect(
        () => authService.registerWithEmailAndPassword(
          testEmail,
          testPassword,
          testFullName,
          testRole,
        ),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'An unexpected error occurred during registration' &&
              e.code == 'unknown'),
        ),
      );
    });
  });

  group('AuthService - Sign In', () {
    const testEmail = 'test@example.com';
    const testPassword = 'password123';

    test('signInWithEmailAndPassword succeeds with valid credentials', () async {
      // Arrange
      when(mockFirebaseAuth.signInWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenAnswer((_) async => mockUserCredential);

      // Act
      final result = await authService.signInWithEmailAndPassword(
        testEmail,
        testPassword,
      );

      // Assert
      expect(result, equals(mockUserCredential));
      verify(mockFirebaseAuth.signInWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).called(1);
    });

    test('signInWithEmailAndPassword throws AuthException for user-not-found', () async {
      // Arrange
      when(mockFirebaseAuth.signInWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenThrow(
        firebase_auth.FirebaseAuthException(code: 'user-not-found'),
      );

      // Act & Assert
      expect(
        () => authService.signInWithEmailAndPassword(testEmail, testPassword),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'Invalid email or password.' &&
              e.code == 'user-not-found'),
        ),
      );
    });

    test('signInWithEmailAndPassword throws AuthException for wrong-password', () async {
      // Arrange
      when(mockFirebaseAuth.signInWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenThrow(
        firebase_auth.FirebaseAuthException(code: 'wrong-password'),
      );

      // Act & Assert
      expect(
        () => authService.signInWithEmailAndPassword(testEmail, testPassword),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'Invalid email or password.' &&
              e.code == 'wrong-password'),
        ),
      );
    });

    test('signInWithEmailAndPassword throws AuthException for invalid-credential', () async {
      // Arrange
      when(mockFirebaseAuth.signInWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenThrow(
        firebase_auth.FirebaseAuthException(code: 'invalid-credential'),
      );

      // Act & Assert
      expect(
        () => authService.signInWithEmailAndPassword(testEmail, testPassword),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'Invalid email or password.' &&
              e.code == 'invalid-credential'),
        ),
      );
    });

    test('signInWithEmailAndPassword throws AuthException for user-disabled', () async {
      // Arrange
      when(mockFirebaseAuth.signInWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenThrow(
        firebase_auth.FirebaseAuthException(code: 'user-disabled'),
      );

      // Act & Assert
      expect(
        () => authService.signInWithEmailAndPassword(testEmail, testPassword),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'Your account has been suspended. Please contact support.' &&
              e.code == 'user-disabled'),
        ),
      );
    });

    test('signInWithEmailAndPassword throws AuthException for network error', () async {
      // Arrange
      when(mockFirebaseAuth.signInWithEmailAndPassword(
        email: testEmail,
        password: testPassword,
      )).thenThrow(
        firebase_auth.FirebaseAuthException(code: 'network-request-failed'),
      );

      // Act & Assert
      expect(
        () => authService.signInWithEmailAndPassword(testEmail, testPassword),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'Network error. Please check your connection.' &&
              e.code == 'network-request-failed'),
        ),
      );
    });
  });

  group('AuthService - Password Reset', () {
    const testEmail = 'test@example.com';

    test('sendPasswordResetEmail succeeds with valid email', () async {
      // Arrange
      when(mockFirebaseAuth.sendPasswordResetEmail(email: testEmail))
          .thenAnswer((_) async => {});

      // Act
      await authService.sendPasswordResetEmail(testEmail);

      // Assert
      verify(mockFirebaseAuth.sendPasswordResetEmail(email: testEmail)).called(1);
    });

    test('sendPasswordResetEmail throws AuthException for too-many-requests', () async {
      // Arrange
      when(mockFirebaseAuth.sendPasswordResetEmail(email: testEmail))
          .thenThrow(
        firebase_auth.FirebaseAuthException(code: 'too-many-requests'),
      );

      // Act & Assert
      expect(
        () => authService.sendPasswordResetEmail(testEmail),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'Too many attempts. Please try again later.' &&
              e.code == 'too-many-requests'),
        ),
      );
    });

    test('sendPasswordResetEmail throws generic AuthException for unknown error', () async {
      // Arrange
      when(mockFirebaseAuth.sendPasswordResetEmail(email: testEmail))
          .thenThrow(Exception('Unknown error'));

      // Act & Assert
      expect(
        () => authService.sendPasswordResetEmail(testEmail),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'Failed to send reset email. Please try again.' &&
              e.code == 'unknown'),
        ),
      );
    });
  });

  group('AuthService - Sign Out', () {
    test('signOut succeeds', () async {
      // Arrange
      when(mockFirebaseAuth.signOut()).thenAnswer((_) async => {});

      // Act
      await authService.signOut();

      // Assert
      verify(mockFirebaseAuth.signOut()).called(1);
    });

    test('signOut throws AuthException on failure', () async {
      // Arrange
      when(mockFirebaseAuth.signOut()).thenThrow(Exception('Sign out failed'));

      // Act & Assert
      expect(
        () => authService.signOut(),
        throwsA(
          predicate<AuthException>((e) =>
              e.message == 'Logout failed. Please try again.' &&
              e.code == 'unknown'),
        ),
      );
    });
  });

  group('AuthService - Get Current User', () {
    test('getCurrentUser returns current user when signed in', () {
      // Arrange
      when(mockFirebaseAuth.currentUser).thenReturn(mockUser);

      // Act
      final result = authService.getCurrentUser();

      // Assert
      expect(result, equals(mockUser));
      verify(mockFirebaseAuth.currentUser).called(1);
    });

    test('getCurrentUser returns null when not signed in', () {
      // Arrange
      when(mockFirebaseAuth.currentUser).thenReturn(null);

      // Act
      final result = authService.getCurrentUser();

      // Assert
      expect(result, isNull);
      verify(mockFirebaseAuth.currentUser).called(1);
    });
  });

  group('AuthService - Auth State Changes', () {
    test('authStateChanges emits auth state stream', () {
      // Arrange
      final streamController = Stream<firebase_auth.User?>.fromIterable([mockUser, null]);
      when(mockFirebaseAuth.authStateChanges()).thenAnswer((_) => streamController);

      // Act
      final stream = authService.authStateChanges;

      // Assert
      expect(stream, emitsInOrder([mockUser, null]));
    });
  });
}
