import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../domain/investor_profile_model.dart';
import '../../notifications/domain/notification_model.dart';
import '../../proposals/domain/interest_request_model.dart';

/// Repository for investor profile data operations with Firestore and Firebase Storage.
/// 
/// Satisfies Requirements:
/// - 8.4: Saves investor profile data to Firestore investorProfiles collection
/// - 8.5: Accepts only JPEG, PNG, or WebP files of no more than 5 MB
/// - 8.6: Uploads profile photos to Firebase Storage and stores download URL
class InvestorRepository {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  /// Maximum allowed file size for profile photos (5 MB)
  static const int maxPhotoSizeBytes = 5 * 1024 * 1024; // 5 MB

  /// Allowed image formats for profile photos
  static const List<String> allowedImageFormats = ['jpg', 'jpeg', 'png', 'webp'];

  InvestorRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  /// Creates a new investor profile in Firestore.
  /// 
  /// Requirement 8.4: Saves the profile data to the Firestore investorProfiles 
  /// collection under the authenticated user's UID.
  /// 
  /// Throws [FirebaseException] if Firestore write fails.
  Future<void> createProfile(String userId, InvestorProfile profile) async {
    try {
      await _firestore
          .collection('investorProfiles')
          .doc(userId)
          .set(profile.toMap());
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to create investor profile: ${e.message}',
      );
    }
  }

  /// Updates an existing investor profile in Firestore.
  /// 
  /// Requirement 8.6: Overwrites the existing Firestore document when an 
  /// Investor updates their profile.
  /// 
  /// Throws [FirebaseException] if Firestore update fails.
  Future<void> updateProfile(String userId, InvestorProfile profile) async {
    try {
      await _firestore
          .collection('investorProfiles')
          .doc(userId)
          .set(profile.toMap());
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to update investor profile: ${e.message}',
      );
    }
  }

  /// Retrieves an investor profile from Firestore by user ID.
  /// 
  /// Returns the [InvestorProfile] if found, null otherwise.
  /// Throws [FirebaseException] if Firestore read fails.
  Future<InvestorProfile?> getProfile(String userId) async {
    try {
      final doc = await _firestore
          .collection('investorProfiles')
          .doc(userId)
          .get();

      if (!doc.exists || doc.data() == null) {
        return null;
      }

      return InvestorProfile.fromMap(doc.data()!);
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to retrieve investor profile: ${e.message}',
      );
    }
  }

  /// Uploads a profile photo to Firebase Storage and returns the download URL.
  /// 
  /// Requirement 8.5: Accepts only JPEG, PNG, or WebP files of no more than 5 MB.
  /// Requirement 8.6: Uploads the image to Firebase Storage and stores the 
  /// resulting download URL in the profile document.
  /// 
  /// Validates file size and format before upload.
  /// 
  /// Throws [ArgumentError] if file validation fails.
  /// Throws [FirebaseException] if upload fails.
  Future<String> uploadProfilePhoto(String userId, File imageFile) async {
    // Requirement 8.5: Validate file size (max 5 MB)
    final fileSize = await imageFile.length();
    if (fileSize > maxPhotoSizeBytes) {
      throw ArgumentError(
        'Profile photo size exceeds maximum allowed size of 5 MB. '
        'File size: ${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB',
      );
    }

    // Requirement 8.5: Validate file format (JPEG, PNG, WebP only)
    final fileName = imageFile.path.split('/').last.toLowerCase();
    final fileExtension = fileName.split('.').last;

    if (!allowedImageFormats.contains(fileExtension)) {
      throw ArgumentError(
        'Profile photo format not supported. '
        'Allowed formats: ${allowedImageFormats.join(', ').toUpperCase()}. '
        'Received: ${fileExtension.toUpperCase()}',
      );
    }

    try {
      // Create storage reference with user ID and timestamp for uniqueness
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final storageRef = _storage
          .ref()
          .child('investor_profiles')
          .child(userId)
          .child('profile_photo_$timestamp.$fileExtension');

      // Upload file to Firebase Storage
      final uploadTask = await storageRef.putFile(imageFile);

      // Get and return download URL
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'firebase_storage',
        code: e.code,
        message: 'Failed to upload profile photo: ${e.message}',
      );
    }
  }

  /// Deletes a profile photo from Firebase Storage.
  /// 
  /// Used to clean up old profile photos when uploading a new one.
  /// 
  /// Silently fails if deletion is unsuccessful - this shouldn't block profile updates.
  Future<void> deleteProfilePhoto(String photoUrl) async {
    try {
      final ref = _storage.refFromURL(photoUrl);
      await ref.delete();
    } on FirebaseException {
      // Silently fail - deletion failure shouldn't block profile updates
      // In production, this should be logged to a monitoring service
    }
  }

  /// Streams real-time updates to an investor profile.
  /// 
  /// Useful for keeping UI in sync when profile changes occur.
  /// 
  /// Returns a stream of [InvestorProfile] or null if the profile doesn't exist.
  Stream<InvestorProfile?> watchProfile(String userId) {
    return _firestore
        .collection('investorProfiles')
        .doc(userId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return InvestorProfile.fromMap(snapshot.data()!);
    });
  }

  /// Sends a new interest request to an entrepreneur for a specific proposal.
  /// 
  /// Requirement 16.4: Creates an Interest_Request document in the Firestore 
  /// interestRequests collection with Investor UID, Entrepreneur UID, Proposal ID, 
  /// message, Request_Status of Pending, and submission timestamp.
  /// 
  /// [request] - The interest request to create
  /// 
  /// Returns the ID of the newly created interest request document.
  /// 
  /// Throws [FirebaseException] if Firestore write fails.
  Future<String> sendInterestRequest(InterestRequest request) async {
    try {
      final docRef = await _firestore
          .collection('interestRequests')
          .add(request.toMap());

      // Requirement 16.5 / Task 20.3: Notify entrepreneur without reversing request on failure
      try {
        final notification = AppNotification(
          userId: request.entrepreneurId,
          title: 'New Interest Request',
          body: 'An investor expressed interest in your proposal.',
          type: 'interest_request',
          relatedId: request.proposalId,
          isRead: false,
          createdAt: DateTime.now(),
        );
        await _firestore.collection('notifications').add(notification.toMap());
      } catch (_) {
        // Log/ignore notification failure without reversing created InterestRequest
      }

      return docRef.id;
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to send interest request: ${e.message}',
      );
    }
  }

  /// Withdraws a pending interest request by updating its status to 'withdrawn'.
  /// 
  /// Requirement 17.4: Updates the Request_Status to Withdrawn in Firestore when 
  /// an Investor withdraws their interest request.
  /// 
  /// [requestId] - The ID of the interest request to withdraw
  /// 
  /// Throws [FirebaseException] if Firestore update fails.
  Future<void> withdrawInterestRequest(String requestId) async {
    try {
      await _firestore
          .collection('interestRequests')
          .doc(requestId)
          .update({
        'status': 'withdrawn',
      });
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to withdraw interest request: ${e.message}',
      );
    }
  }

  /// Streams real-time updates of interest requests sent by an investor.
  /// 
  /// Returns a stream of all interest requests where the investorId matches the 
  /// given userId, ordered by submission timestamp descending (most recent first).
  /// 
  /// [investorId] - The UID of the investor whose sent requests to watch
  /// 
  /// Returns a stream of [List<InterestRequest>] that updates in real-time.
  Stream<List<InterestRequest>> watchSentRequests(String investorId) {
    return _firestore
        .collection('interestRequests')
        .where('investorId', isEqualTo: investorId)
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => InterestRequest.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  /// Checks if an investor already has an interest request for a specific proposal.
  /// 
  /// Requirement 16.6: Checks if an investor already has a request (Pending, 
  /// Accepted, or Rejected) for a proposal to prevent duplicate submissions.
  /// 
  /// [investorId] - The UID of the investor
  /// [proposalId] - The ID of the proposal
  /// 
  /// Returns the existing [InterestRequest] if found, null otherwise.
  /// Only considers requests with status 'pending', 'accepted', or 'rejected'.
  /// Withdrawn requests are excluded to allow re-submission after withdrawal.
  /// 
  /// Throws [FirebaseException] if Firestore query fails.
  Future<InterestRequest?> getExistingRequest(
    String investorId,
    String proposalId,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('interestRequests')
          .where('investorId', isEqualTo: investorId)
          .where('proposalId', isEqualTo: proposalId)
          .where('status', whereIn: ['pending', 'accepted', 'rejected'])
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return null;
      }

      final doc = querySnapshot.docs.first;
      return InterestRequest.fromMap(doc.data(), doc.id);
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to check existing interest request: ${e.message}',
      );
    }
  }
}
