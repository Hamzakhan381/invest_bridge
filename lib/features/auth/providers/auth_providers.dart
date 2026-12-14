import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../data/auth_repository.dart';
import '../data/auth_service.dart';
import '../domain/user_model.dart';

/// Provider for AuthService instance.
/// 
/// Provides a singleton instance of FirebaseAuthService for authentication operations.
/// 
/// Satisfies Requirements 3.1, 3.2:
/// - Requirement 3.1: Provides centralized authentication service access
/// - Requirement 3.2: Enables dependency injection for authentication operations
final authServiceProvider = Provider<AuthService>((ref) {
  return FirebaseAuthService(
    firebaseAuth: ref.watch(firebaseAuthProvider),
  );
});

/// Provider for AuthRepository instance.
/// 
/// Provides a singleton instance of AuthRepository for user data operations.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    firestore: ref.watch(firebaseFirestoreProvider),
    firebaseAuth: ref.watch(firebaseAuthProvider),
  );
});

/// StreamProvider that listens to Firebase authentication state changes.
/// 
/// Streams the current Firebase Auth user, emitting null when signed out
/// and a User object when signed in.
/// 
/// Satisfies Requirements 3.2:
/// - Requirement 3.2: Streams authentication state changes for reactive UI updates
/// - Used by router for navigation guards and redirects
/// - Used by splash screen to determine initial route
final authStateProvider = StreamProvider<firebase_auth.User?>((ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.authStateChanges;
});

/// FutureProvider that fetches the current user document from Firestore.
/// 
/// Returns null if:
/// - User is not authenticated
/// - User document doesn't exist in Firestore
/// 
/// Returns User model when:
/// - User is authenticated and document exists
/// 
/// Satisfies Requirements 3.3:
/// - Requirement 3.3: Provides current User model from Firestore
/// - Used for checking account status (active/blocked)
/// - Used for checking profile completion status
/// - Used for routing decisions based on user role
final currentUserProvider = FutureProvider<User?>((ref) async {
  // Await the auth state stream's latest value so we don't resolve null while loading
  final firebaseUser = await ref.watch(authStateProvider.future);

  if (firebaseUser == null) {
    return null;
  }

  final authRepository = ref.watch(authRepositoryProvider);

  try {
    return await authRepository.getUserDocument(firebaseUser.uid);
  } catch (e) {
    throw Exception('Failed to load user data: $e');
  }
});

/// Provider for fetching any user document by UID.
final userByIdProvider =
    FutureProvider.autoDispose.family<User?, String>((ref, userId) async {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.getUserDocument(userId);
});

/// Provider for the current user's UID.
/// 
/// Returns null if no user is authenticated.
/// Convenience provider for components that only need the user ID.
final currentUserIdProvider = Provider<String?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.value?.uid;
});

/// Provider for checking if a user is authenticated.
/// 
/// Returns true if a Firebase Auth user is signed in, false otherwise.
/// Convenience provider for simple authentication checks.
final isAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.hasValue && authState.value != null;
});
