import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

/// Custom exception for authentication errors
/// 
/// Provides user-friendly error messages and error codes for handling
/// different authentication failures.
class AuthException implements Exception {
  final String message;
  final String code;

  AuthException(this.message, this.code);

  @override
  String toString() => 'AuthException: $message (code: $code)';
}

/// Abstract interface for authentication operations
/// 
/// Defines the contract for authentication services, allowing for
/// testability and potential alternative implementations.
/// 
/// Satisfies Requirements 1.4, 2.4, 3.3, 4.3:
/// - Requirement 1.4: User registration with email/password
/// - Requirement 2.4: User login with credential validation
/// - Requirement 3.3: Password reset email sending
/// - Requirement 4.3: User sign out
abstract class AuthService {
  /// Stream of authentication state changes
  /// 
  /// Emits null when user is signed out, User object when signed in
  Stream<firebase_auth.User?> get authStateChanges;

  /// Register a new user with email and password
  /// 
  /// Parameters:
  /// - email: User's email address
  /// - password: User's password
  /// - fullName: User's full name (stored separately in Firestore)
  /// - role: User's role ('entrepreneur' or 'investor')
  /// 
  /// Returns: UserCredential from Firebase Auth
  /// 
  /// Throws:
  /// - AuthException if registration fails
  /// 
  /// Requirements: 1.4, 1.8
  Future<firebase_auth.UserCredential> registerWithEmailAndPassword(
    String email,
    String password,
    String fullName,
    String role,
  );

  /// Sign in an existing user with email and password
  /// 
  /// Parameters:
  /// - email: User's email address
  /// - password: User's password
  /// 
  /// Returns: UserCredential from Firebase Auth
  /// 
  /// Throws:
  /// - AuthException if sign in fails
  /// 
  /// Requirements: 2.4, 2.6, 2.7
  Future<firebase_auth.UserCredential> signInWithEmailAndPassword(
    String email,
    String password,
  );

  /// Send password reset email to the specified address
  /// 
  /// Parameters:
  /// - email: User's email address
  /// 
  /// Throws:
  /// - AuthException if sending fails
  /// 
  /// Requirements: 3.3, 3.5, 3.6
  Future<void> sendPasswordResetEmail(String email);

  /// Sign out the current user
  /// 
  /// Throws:
  /// - AuthException if sign out fails
  /// 
  /// Requirements: 4.3
  Future<void> signOut();

  /// Get the currently signed-in user
  /// 
  /// Returns: Current Firebase User or null if not signed in
  firebase_auth.User? getCurrentUser();
}

/// Firebase implementation of AuthService
/// 
/// Wraps Firebase Authentication operations with error handling
/// and custom exception mapping.
class FirebaseAuthService implements AuthService {
  final firebase_auth.FirebaseAuth _firebaseAuth;

  FirebaseAuthService({firebase_auth.FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth ?? firebase_auth.FirebaseAuth.instance;

  @override
  Stream<firebase_auth.User?> get authStateChanges =>
      _firebaseAuth.authStateChanges();

  @override
  Future<firebase_auth.UserCredential> registerWithEmailAndPassword(
    String email,
    String password,
    String fullName,
    String role,
  ) async {
    try {
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Update display name in Firebase Auth
      await userCredential.user?.updateDisplayName(fullName);

      return userCredential;
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      throw AuthException(
        'An unexpected error occurred during registration',
        'unknown',
      );
    }
  }

  @override
  Future<firebase_auth.UserCredential> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      return userCredential;
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      throw AuthException(
        'An unexpected error occurred during sign in',
        'unknown',
      );
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      throw AuthException(
        'Failed to send reset email. Please try again.',
        'unknown',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (e) {
      throw AuthException(
        'Logout failed. Please try again.',
        'unknown',
      );
    }
  }

  @override
  firebase_auth.User? getCurrentUser() {
    return _firebaseAuth.currentUser;
  }

  /// Map FirebaseAuthException to custom AuthException with user-friendly messages
  /// 
  /// Requirement 1.8, 1.9: Display user-readable error messages without exposing raw error codes
  /// Requirement 2.6: Handle invalid credentials
  /// Requirement 2.7: Handle blocked accounts (checked at app layer, not Auth layer)
  AuthException _mapFirebaseAuthException(firebase_auth.FirebaseAuthException e) {
    switch (e.code) {
      // Registration errors
      case 'email-already-in-use':
        return AuthException(
          'An account with this email already exists.',
          e.code,
        );
      case 'weak-password':
        return AuthException(
          'Password is too weak. Please use a stronger password.',
          e.code,
        );
      case 'invalid-email':
        return AuthException(
          'The email address is invalid.',
          e.code,
        );
      
      // Sign in errors
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AuthException(
          'Invalid email or password.',
          e.code,
        );
      case 'user-disabled':
        return AuthException(
          'Your account has been suspended. Please contact support.',
          e.code,
        );
      
      // Password reset errors
      case 'too-many-requests':
        return AuthException(
          'Too many attempts. Please try again later.',
          e.code,
        );
      
      // Network errors
      case 'network-request-failed':
        return AuthException(
          'Network error. Please check your connection.',
          e.code,
        );
      
      // Generic error
      default:
        return AuthException(
          e.message ?? 'An authentication error occurred.',
          e.code,
        );
    }
  }
}
