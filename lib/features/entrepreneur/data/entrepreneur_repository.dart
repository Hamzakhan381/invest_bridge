import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../domain/entrepreneur_profile_model.dart';
import '../../messaging/domain/conversation_model.dart';
import '../../notifications/domain/notification_model.dart';
import '../../proposals/domain/interest_request_model.dart';

/// Repository for entrepreneur profile data operations with Firestore and Firebase Storage.
/// 
/// Satisfies Requirements:
/// - 7.5: Saves entrepreneur profile data to Firestore entrepreneurProfiles collection
/// - 7.6: Accepts only JPEG, PNG, or WebP files of no more than 5 MB for profile photos
/// - 7.7: Uploads profile photos to Firebase Storage and stores download URL
/// - 12.3: Updates interest request status to Accepted in Firestore
/// - 12.6: Updates interest request status to Rejected in Firestore
class EntrepreneurRepository {
  final FirebaseFirestore _firestore;
  final FirebaseStorage? _storage;

  /// Maximum allowed file size for profile photos (5 MB)
  static const int maxProfilePhotoSize = 5 * 1024 * 1024;

  /// Allowed image formats for profile photos
  static const List<String> allowedImageFormats = ['jpg', 'jpeg', 'png', 'webp'];

  EntrepreneurRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        // ignore: prefer_initializing_formals
        _storage = storage;

  /// Creates a new entrepreneur profile document in Firestore.
  /// 
  /// Requirement 7.5: Saves the profile data to the entrepreneurProfiles collection
  /// under the authenticated user's UID.
  /// 
  /// [userId] - The UID of the authenticated entrepreneur
  /// [profile] - The EntrepreneurProfile model to save
  /// 
  /// Throws [FirebaseException] if Firestore write fails.
  Future<void> createProfile(String userId, EntrepreneurProfile profile) async {
    try {
      final profileWithUpdatedTimestamp = profile.copyWith(
        userId: userId,
        updatedAt: DateTime.now(),
      );

      await _firestore
          .collection('entrepreneurProfiles')
          .doc(userId)
          .set(profileWithUpdatedTimestamp.toMap());
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to create entrepreneur profile: ${e.message}',
      );
    }
  }

  /// Updates an existing entrepreneur profile document in Firestore.
  /// 
  /// Requirement 7.7: Overwrites the existing Firestore document when an entrepreneur
  /// updates their profile.
  /// 
  /// [userId] - The UID of the authenticated entrepreneur
  /// [profile] - The updated EntrepreneurProfile model
  /// 
  /// Throws [FirebaseException] if Firestore write fails.
  Future<void> updateProfile(String userId, EntrepreneurProfile profile) async {
    try {
      final profileWithUpdatedTimestamp = profile.copyWith(
        userId: userId,
        updatedAt: DateTime.now(),
      );

      await _firestore
          .collection('entrepreneurProfiles')
          .doc(userId)
          .set(profileWithUpdatedTimestamp.toMap());
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to update entrepreneur profile: ${e.message}',
      );
    }
  }

  /// Retrieves an entrepreneur profile from Firestore by user ID.
  /// 
  /// Requirement 7.8: Fetches profile data to display on public profile pages.
  /// 
  /// [userId] - The UID of the entrepreneur whose profile to retrieve
  /// 
  /// Returns the [EntrepreneurProfile] if found.
  /// Throws [FirebaseException] if the profile does not exist or if Firestore read fails.
  Future<EntrepreneurProfile> getProfile(String userId) async {
    try {
      final doc = await _firestore
          .collection('entrepreneurProfiles')
          .doc(userId)
          .get();

      if (!doc.exists || doc.data() == null) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'not-found',
          message: 'Entrepreneur profile not found',
        );
      }

      return EntrepreneurProfile.fromMap(doc.data()!);
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to retrieve entrepreneur profile: ${e.message}',
      );
    }
  }

  /// Uploads a profile photo to Firebase Storage and returns the download URL.
  /// 
  /// Requirement 7.6: Accepts only JPEG, PNG, or WebP files of no more than 5 MB.
  /// Requirement 7.7: Uploads the image to Firebase Storage and returns the download URL.
  /// 
  /// [userId] - The UID of the entrepreneur (used for storage path)
  /// [imageFile] - The image file to upload
  /// 
  /// Returns the download URL of the uploaded image.
  /// Throws [ArgumentError] if the file format is invalid or size exceeds the limit.
  /// Throws [FirebaseException] if the upload fails.
  Future<String> uploadProfilePhoto(String userId, File imageFile) async {
    final storage = _storage ?? FirebaseStorage.instance;
    
    // Validate file size
    final fileSize = await imageFile.length();
    if (fileSize > maxProfilePhotoSize) {
      throw ArgumentError(
        'Profile photo size exceeds the maximum allowed size of 5 MB. '
        'Current size: ${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB',
      );
    }

    // Validate file format
    final fileName = imageFile.path.split('/').last.toLowerCase();
    final fileExtension = fileName.split('.').last;

    if (!allowedImageFormats.contains(fileExtension)) {
      throw ArgumentError(
        'Invalid image format. Only JPEG, PNG, and WebP formats are allowed. '
        'Current format: $fileExtension',
      );
    }

    try {
      // Create a unique file path in Firebase Storage
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final storagePath = 'profiles/entrepreneurs/$userId/photo_$timestamp.$fileExtension';

      // Upload the file
      final storageRef = storage.ref().child(storagePath);
      final uploadTask = await storageRef.putFile(imageFile);

      // Get the download URL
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

  /// Accepts an interest request by updating its status to 'accepted',
  /// creating a conversation if none exists (Requirement 12.4), and
  /// creating an in-app notification for the investor (Requirement 12.5).
  /// 
  /// [requestId] - The ID of the interest request to accept
  /// 
  /// Throws [FirebaseException] if the update fails.
  Future<void> acceptInterestRequest(String requestId) async {
    try {
      final docRef = _firestore.collection('interestRequests').doc(requestId);
      final requestSnap = await docRef.get();

      await docRef.update({
        'status': 'accepted',
        'respondedAt': Timestamp.fromDate(DateTime.now()),
      });

      final data = requestSnap.data();
      if (data == null) return;

      final investorId = data['investorId'] as String?;
      final entrepreneurId = data['entrepreneurId'] as String?;
      final proposalId = data['proposalId'] as String?;

      if (investorId == null || entrepreneurId == null || proposalId == null) {
        return;
      }

      // Requirement 12.4: Create conversation if one doesn't already exist
      try {
        final existingConvs = await _firestore
            .collection('conversations')
            .where('participantIds', arrayContains: entrepreneurId)
            .where('proposalId', isEqualTo: proposalId)
            .get();

        final alreadyExists = existingConvs.docs.any((doc) {
          final participants = List<String>.from(
            doc.data()['participantIds'] as List? ?? const [],
          );
          return participants.contains(investorId);
        });

        if (!alreadyExists) {
          final now = DateTime.now();
          final conversation = Conversation(
            participantIds: [entrepreneurId, investorId],
            proposalId: proposalId,
            lastMessageText: '',
            lastMessageTimestamp: now,
            unreadCounts: {
              entrepreneurId: 0,
              investorId: 0,
            },
            createdAt: now,
          );
          await _firestore.collection('conversations').add(conversation.toMap());
        }
      } catch (_) {
        // Conversation creation best-effort if already handled by caller
      }

      // Requirement 12.5 / Task 20.3: Notify the investor
      try {
        final notification = AppNotification(
          userId: investorId,
          title: 'Interest Request Accepted',
          body: 'An entrepreneur has accepted your interest request.',
          type: 'request_accepted',
          relatedId: proposalId,
          isRead: false,
          createdAt: DateTime.now(),
        );
        await _firestore.collection('notifications').add(notification.toMap());
      } catch (_) {
        // Notification failure must not reverse accepted request
      }
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to accept interest request: ${e.message}',
      );
    }
  }

  /// Rejects an interest request by updating its status to 'rejected' and
  /// creating an in-app notification for the investor (Requirement 12.6).
  /// 
  /// [requestId] - The ID of the interest request to reject
  /// 
  /// Throws [FirebaseException] if the update fails.
  Future<void> rejectInterestRequest(String requestId) async {
    try {
      final docRef = _firestore.collection('interestRequests').doc(requestId);
      final requestSnap = await docRef.get();

      await docRef.update({
        'status': 'rejected',
        'respondedAt': Timestamp.fromDate(DateTime.now()),
      });

      final data = requestSnap.data();
      final investorId = data?['investorId'] as String?;
      final proposalId = data?['proposalId'] as String?;

      if (investorId != null) {
        try {
          final notification = AppNotification(
            userId: investorId,
            title: 'Interest Request Declined',
            body: 'Your interest request was declined by the entrepreneur.',
            type: 'request_rejected',
            relatedId: proposalId,
            isRead: false,
            createdAt: DateTime.now(),
          );
          await _firestore.collection('notifications').add(notification.toMap());
        } catch (_) {
          // Notification failure must not reverse rejected request
        }
      }
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to reject interest request: ${e.message}',
      );
    }
  }

  /// Streams all interest requests for the given entrepreneur in real-time.
  /// 
  /// Requirement 12.1: Retrieves all Interest_Requests for the authenticated entrepreneur's
  /// proposals, ordered by submission timestamp descending.
  /// 
  /// [entrepreneurId] - The UID of the entrepreneur
  /// 
  /// Returns a stream of InterestRequest lists.
  Stream<List<InterestRequest>> watchInterestRequests(String entrepreneurId) {
    return _firestore
        .collection('interestRequests')
        .where('entrepreneurId', isEqualTo: entrepreneurId)
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => InterestRequest.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  /// Streams real-time updates for an entrepreneur profile.
  /// 
  /// Requirement 7.3: Provides real-time profile updates via Firestore stream.
  /// 
  /// [userId] - The UID of the entrepreneur whose profile to stream
  /// 
  /// Returns a stream of EntrepreneurProfile.
  /// Emits an error if the profile does not exist.
  Stream<EntrepreneurProfile> watchProfile(String userId) {
    return _firestore
        .collection('entrepreneurProfiles')
        .doc(userId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'not-found',
          message: 'Entrepreneur profile not found',
        );
      }
      return EntrepreneurProfile.fromMap(snapshot.data()!);
    });
  }
}
