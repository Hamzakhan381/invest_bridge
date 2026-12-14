import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/app/providers.dart';
import 'package:invest_bridge/features/auth/data/auth_repository.dart';
import 'package:invest_bridge/features/auth/data/auth_service.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';

void main() {
  group('Auth Providers Tests', () {
    late MockFirebaseAuth mockAuth;
    late FakeFirebaseFirestore fakeFirestore;
    late ProviderContainer container;

    setUp(() {
      mockAuth = MockFirebaseAuth(signedIn: false);
      fakeFirestore = FakeFirebaseFirestore();
    });

    tearDown(() {
      container.dispose();
    });

    test('authServiceProvider provides FirebaseAuthService instance', () {
      container = ProviderContainer(
        overrides: [
          firebaseAuthProvider.overrideWithValue(mockAuth),
        ],
      );
      final authService = container.read(authServiceProvider);

      expect(authService, isA<AuthService>());
      expect(authService, isA<FirebaseAuthService>());
    });

    test('authRepositoryProvider provides AuthRepository instance', () {
      container = ProviderContainer(
        overrides: [
          firebaseAuthProvider.overrideWithValue(mockAuth),
          firebaseFirestoreProvider.overrideWithValue(fakeFirestore),
        ],
      );
      final authRepository = container.read(authRepositoryProvider);

      expect(authRepository, isA<AuthRepository>());
    });

    test('authStateProvider emits null when user is not signed in', () async {
      container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(
            FirebaseAuthService(firebaseAuth: mockAuth),
          ),
        ],
      );

      final user = await container.read(authStateProvider.future);
      expect(user, isNull);
    });

    test('authStateProvider emits User when user is signed in', () async {
      // Create a mock user
      final mockUser = MockUser(
        uid: 'test-uid',
        email: 'test@example.com',
        displayName: 'Test User',
      );

      mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

      container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(
            FirebaseAuthService(firebaseAuth: mockAuth),
          ),
        ],
      );

      final user = await container.read(authStateProvider.future);
      final authState = container.read(authStateProvider);

      expect(authState.hasValue, isTrue);
      expect(user, isA<firebase_auth.User>());
      expect(user?.uid, equals('test-uid'));
    });

    test('currentUserProvider returns null when user is not authenticated',
        () async {
      container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(
            FirebaseAuthService(firebaseAuth: mockAuth),
          ),
          authRepositoryProvider.overrideWithValue(
            AuthRepository(firestore: fakeFirestore, firebaseAuth: mockAuth),
          ),
        ],
      );

      final currentUser = await container.read(currentUserProvider.future);

      expect(currentUser, isNull);
    });

    test(
        'currentUserProvider returns User model when user is authenticated and document exists',
        () async {
      // Create a mock user
      final mockUser = MockUser(
        uid: 'test-uid',
        email: 'test@example.com',
        displayName: 'Test User',
      );

      mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

      // Create user document in fake Firestore
      final userData = User(
        uid: 'test-uid',
        fullName: 'Test User',
        email: 'test@example.com',
        role: 'entrepreneur',
        accountStatus: 'active',
        profileComplete: false,
        createdAt: DateTime.now(),
      );

      await fakeFirestore
          .collection('users')
          .doc('test-uid')
          .set(userData.toMap());

      container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(
            FirebaseAuthService(firebaseAuth: mockAuth),
          ),
          authRepositoryProvider.overrideWithValue(
            AuthRepository(firestore: fakeFirestore, firebaseAuth: mockAuth),
          ),
        ],
      );

      final currentUser = await container.read(currentUserProvider.future);

      expect(currentUser, isNotNull);
      expect(currentUser!.uid, equals('test-uid'));
      expect(currentUser.email, equals('test@example.com'));
      expect(currentUser.role, equals('entrepreneur'));
    });

    test('currentUserIdProvider returns null when user is not authenticated',
        () {
      container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(
            FirebaseAuthService(firebaseAuth: mockAuth),
          ),
        ],
      );

      final userId = container.read(currentUserIdProvider);

      expect(userId, isNull);
    });

    test('currentUserIdProvider returns UID when user is authenticated', () async {
      final mockUser = MockUser(
        uid: 'test-uid',
        email: 'test@example.com',
        displayName: 'Test User',
      );

      mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

      container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(
            FirebaseAuthService(firebaseAuth: mockAuth),
          ),
        ],
      );

      // Wait for the stream to emit
      await container.read(authStateProvider.future);

      final userId = container.read(currentUserIdProvider);

      expect(userId, equals('test-uid'));
    });

    test('isAuthenticatedProvider returns false when user is not authenticated',
        () {
      container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(
            FirebaseAuthService(firebaseAuth: mockAuth),
          ),
        ],
      );

      final isAuthenticated = container.read(isAuthenticatedProvider);

      expect(isAuthenticated, isFalse);
    });

    test('isAuthenticatedProvider returns true when user is authenticated', () async {
      final mockUser = MockUser(
        uid: 'test-uid',
        email: 'test@example.com',
        displayName: 'Test User',
      );

      mockAuth = MockFirebaseAuth(signedIn: true, mockUser: mockUser);

      container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(
            FirebaseAuthService(firebaseAuth: mockAuth),
          ),
        ],
      );

      // Wait for the auth state stream to emit
      await container.read(authStateProvider.future);

      final isAuthenticated = container.read(isAuthenticatedProvider);

      expect(isAuthenticated, isTrue);
    });
  });
}
