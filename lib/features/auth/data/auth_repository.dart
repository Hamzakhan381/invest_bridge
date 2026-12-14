import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/foundation.dart';
import '../domain/user_model.dart';

/// Repository for authentication-related data operations with Firestore.
/// 
/// Satisfies Requirements:
/// - 1.4: Creates user documents in Firestore after Firebase Auth registration
/// - 1.7: Implements rollback logic - deletes Firebase Auth account if Firestore write fails
/// - 2.4: Retrieves user documents to check account status and profile completion
/// - 5.2: Provides user document access for auth state routing
class AuthRepository {
  final FirebaseFirestore _firestore;
  final firebase_auth.FirebaseAuth _firebaseAuth;

  AuthRepository({
    FirebaseFirestore? firestore,
    firebase_auth.FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? firebase_auth.FirebaseAuth.instance;

  /// Creates a user document in Firestore after successful Firebase Authentication registration.
  /// 
  /// Requirement 1.4: Stores user's Full Name, Email, Role, account status (active), 
  /// and creation timestamp in Firestore users collection.
  /// 
  /// Throws [FirebaseException] if Firestore write fails.
  Future<void> createUserDocument({
    required String uid,
    required String fullName,
    required String email,
    required String role,
  }) async {
    try {
      final user = User(
        uid: uid,
        fullName: fullName,
        email: email,
        role: role,
        accountStatus: 'active',
        profileComplete: false,
        createdAt: DateTime.now(),
        fcmToken: null,
      );

      await _firestore.collection('users').doc(uid).set(user.toMap());
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to create user document: ${e.message}',
      );
    }
  }

  /// Retrieves a user document from Firestore by UID.
  /// 
  /// Requirement 2.4: Fetches user data to check account status and profile completion.
  /// Requirement 5.2: Provides user data for splash screen auth state routing.
  /// 
  /// Returns the [User] model if found, null otherwise.
  /// Throws [FirebaseException] if Firestore read fails.
  Future<User?> getUserDocument(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      
      if (!doc.exists || doc.data() == null) {
        return null;
      }

      return User.fromMap(doc.data()!);
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to retrieve user document: ${e.message}',
      );
    }
  }

  /// Updates user document fields in Firestore.
  /// 
  /// Used to update profile completion status after user completes profile setup.
  /// 
  /// Throws [FirebaseException] if Firestore update fails.
  Future<void> updateUserDocument({
    required String uid,
    Map<String, dynamic>? updates,
  }) async {
    try {
      if (updates == null || updates.isEmpty) {
        return;
      }

      await _firestore.collection('users').doc(uid).update(updates);
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to update user document: ${e.message}',
      );
    }
  }

  /// Registers a new user with Firebase Authentication and creates their Firestore document.
  /// 
  /// Requirement 1.4: Creates Firebase Auth account and Firestore user document.
  /// Requirement 1.7: Implements rollback - if Firestore write fails after Firebase Auth 
  /// account creation, deletes the auth account to prevent partial user records.
  /// 
  /// Returns the created [User] model on success.
  /// Throws [FirebaseException] if registration fails.
  Future<User> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    firebase_auth.UserCredential? userCredential;

    try {
      // Step 1: Create Firebase Authentication account
      userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCredential.user!.uid;

      // Step 2: Create Firestore user document
      try {
        await createUserDocument(
          uid: uid,
          fullName: fullName,
          email: email,
          role: role,
        );

        // Step 3: Retrieve and return the created user document
        final user = await getUserDocument(uid);
        if (user == null) {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'user-not-found',
            message: 'User document was not created successfully',
          );
        }

        return user;
      } catch (firestoreError) {
        // Requirement 1.7: Rollback - Delete Firebase Auth account if Firestore write fails
        try {
          await userCredential.user?.delete();
        } catch (deleteError) {
          // Log the rollback failure but throw the original Firestore error
          // In production, this should be logged to a monitoring service
          debugPrint('Warning: Failed to delete Firebase Auth account during rollback: $deleteError');
        }

        // Re-throw the Firestore error
        rethrow;
      }
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw FirebaseException(
        plugin: 'firebase_auth',
        code: e.code,
        message: _mapAuthErrorToMessage(e.code),
      );
    }
  }

  /// Maps Firebase Auth error codes to user-friendly messages.
  /// 
  /// Requirement 1.8: Displays specific error message when email already exists.
  /// Requirement 1.9: Displays user-readable error messages without exposing raw error codes.
  String _mapAuthErrorToMessage(String errorCode) {
    switch (errorCode) {
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'operation-not-allowed':
        return 'Registration is currently disabled.';
      case 'weak-password':
        return 'The password is too weak.';
      default:
        return 'Registration failed. Please try again.';
    }
  }

  /// Deletes a Firebase Authentication user account.
  /// 
  /// Used internally for rollback when Firestore write fails.
  Future<void> deleteAuthAccount(String uid) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null && user.uid == uid) {
        await user.delete();
      }
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw FirebaseException(
        plugin: 'firebase_auth',
        code: e.code,
        message: 'Failed to delete auth account: ${e.message}',
      );
    }
  }
}
