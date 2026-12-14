import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../domain/proposal_model.dart';

/// Filter parameters for searching proposals.
/// 
/// Used to filter proposals by industry, category, business stage,
/// and funding range.
/// 
/// **Requirements**: 14.3, 14.4
class ProposalFilters {
  final String? industry;
  final String? category;
  final String? businessStage;
  final double? minFunding;
  final double? maxFunding;

  const ProposalFilters({
    this.industry,
    this.category,
    this.businessStage,
    this.minFunding,
    this.maxFunding,
  });

  bool get hasFilters =>
      industry != null ||
      category != null ||
      businessStage != null ||
      minFunding != null ||
      maxFunding != null;
}

/// Repository for managing proposal data in Firestore and Firebase Storage.
/// 
/// Provides methods for creating, updating, deleting, and querying proposals,
/// as well as managing associated files (images and documents).
/// 
/// **Requirements**: 9.6, 9.7, 10.3, 11.2
class ProposalRepository {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  ProposalRepository(this._firestore, this._storage);

  /// Creates a new proposal document in Firestore.
  /// 
  /// Writes the proposal data to the `proposals` collection and returns
  /// the generated document ID.
  /// 
  /// [proposal] - The proposal to create
  /// 
  /// Returns the Firestore document ID of the created proposal.
  /// 
  /// Throws [FirebaseException] if the Firestore write fails.
  /// 
  /// **Validates**: Requirements 9.6
  Future<String> createProposal(Proposal proposal) async {
    try {
      final docRef = await _firestore.collection('proposals').add(proposal.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create proposal: $e');
    }
  }

  /// Updates an existing proposal document in Firestore.
  /// 
  /// Overwrites the existing proposal document with the provided data.
  /// Updates the `updatedAt` timestamp to the current time.
  /// 
  /// [proposalId] - The ID of the proposal to update
  /// [proposal] - The updated proposal data
  /// 
  /// Throws [FirebaseException] if the Firestore write fails.
  /// 
  /// **Validates**: Requirements 9.7
  Future<void> updateProposal(String proposalId, Proposal proposal) async {
    try {
      // Ensure updatedAt is set to current time
      final updatedProposal = proposal.copyWith(
        updatedAt: DateTime.now(),
      );
      
      await _firestore
          .collection('proposals')
          .doc(proposalId)
          .update(updatedProposal.toMap());
    } catch (e) {
      throw Exception('Failed to update proposal: $e');
    }
  }

  /// Deletes a proposal document and all associated files from Storage.
  /// 
  /// This method performs the following operations:
  /// 1. Deletes all associated files from Firebase Storage
  /// 2. Removes the proposal document from Firestore
  /// 3. Cancels all Pending interest requests linked to the proposal
  /// 
  /// [proposalId] - The ID of the proposal to delete
  /// 
  /// Throws [FirebaseException] if the Firestore or Storage delete fails.
  /// 
  /// **Validates**: Requirements 10.3
  Future<void> deleteProposal(String proposalId) async {
    try {
      // First, get the proposal to access file URLs
      final proposalDoc = await _firestore
          .collection('proposals')
          .doc(proposalId)
          .get();

      if (!proposalDoc.exists) {
        throw Exception('Proposal not found');
      }

      final proposal = Proposal.fromMap(proposalDoc.data()!, proposalDoc.id);

      // Delete all associated files from Storage
      await _deleteProposalFiles(proposal);

      // Cancel all pending interest requests for this proposal
      await _cancelPendingInterestRequests(proposalId);

      // Delete the proposal document
      await _firestore.collection('proposals').doc(proposalId).delete();
    } catch (e) {
      throw Exception('Failed to delete proposal: $e');
    }
  }

  /// Retrieves a single proposal by ID.
  /// 
  /// [proposalId] - The ID of the proposal to retrieve
  /// 
  /// Returns the proposal if found.
  /// 
  /// Throws [Exception] if the proposal is not found or the read fails.
  Future<Proposal> getProposal(String proposalId) async {
    try {
      final docSnapshot = await _firestore
          .collection('proposals')
          .doc(proposalId)
          .get();

      if (!docSnapshot.exists) {
        throw Exception('Proposal not found');
      }

      return Proposal.fromMap(docSnapshot.data()!, docSnapshot.id);
    } catch (e) {
      throw Exception('Failed to get proposal: $e');
    }
  }

  /// Returns a stream of proposals for a specific entrepreneur.
  /// 
  /// Listens to real-time updates of all proposals owned by the given user,
  /// ordered by creation timestamp in descending order.
  /// 
  /// [userId] - The UID of the entrepreneur
  /// 
  /// Returns a stream that emits the list of proposals whenever changes occur.
  /// 
  /// **Validates**: Requirements 11.2
  Stream<List<Proposal>> watchUserProposals(String userId) {
    return _firestore
        .collection('proposals')
        .where('entrepreneurId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Proposal.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  /// Retrieves published proposals with pagination.
  /// 
  /// Returns proposals with status 'published', ordered by creation date descending.
  /// 
  /// [limit] - Maximum number of proposals to retrieve (default: 20)
  /// [startAfter] - Document ID to start after for pagination (optional)
  /// 
  /// Returns a list of published proposals.
  /// 
  /// **Validates**: Requirements 14.1
  Future<List<Proposal>> getPublishedProposals({
    int limit = 20,
    String? startAfter,
  }) async {
    try {
      Query query = _firestore
          .collection('proposals')
          .where('status', isEqualTo: 'published')
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        final startDoc = await _firestore
            .collection('proposals')
            .doc(startAfter)
            .get();
        query = query.startAfterDocument(startDoc);
      }

      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        return Proposal.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    } catch (e) {
      throw Exception('Failed to get published proposals: $e');
    }
  }

  /// Searches and filters published proposals.
  /// 
  /// Retrieves published proposals and applies client-side filtering for search text
  /// (business name, tagline) and funding range. Server-side filtering is applied for
  /// industry, category, and business stage when available.
  /// 
  /// [searchQuery] - Text to search in business name and tagline (case-insensitive)
  /// [filters] - Optional filters for industry, category, business stage, and funding range
  /// [limit] - Maximum number of proposals to retrieve before filtering (default: 100)
  /// 
  /// Returns a list of proposals matching the search query and filters.
  /// 
  /// **Validates**: Requirements 14.2, 14.3, 14.4
  Future<List<Proposal>> searchProposals(
    String searchQuery, {
    ProposalFilters? filters,
    int limit = 100,
  }) async {
    try {
      // Start with base query for published proposals
      Query query = _firestore
          .collection('proposals')
          .where('status', isEqualTo: 'published')
          .orderBy('createdAt', descending: true);

      // Apply server-side filters where possible
      if (filters != null) {
        if (filters.industry != null) {
          query = query.where('industry', isEqualTo: filters.industry);
        }
        if (filters.category != null) {
          query = query.where('category', isEqualTo: filters.category);
        }
        if (filters.businessStage != null) {
          query = query.where('businessStage', isEqualTo: filters.businessStage);
        }
      }

      // Limit the initial query to avoid fetching too many documents
      query = query.limit(limit);

      final snapshot = await query.get();
      List<Proposal> proposals = snapshot.docs.map((doc) {
        return Proposal.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();

      // Apply client-side filtering for search text
      if (searchQuery.isNotEmpty) {
        final lowerQuery = searchQuery.toLowerCase();
        proposals = proposals.where((proposal) {
          final businessName = proposal.businessName.toLowerCase();
          final tagline = proposal.tagline.toLowerCase();
          return businessName.contains(lowerQuery) || tagline.contains(lowerQuery);
        }).toList();
      }

      // Apply client-side filtering for funding range
      if (filters != null) {
        if (filters.minFunding != null) {
          proposals = proposals.where((proposal) {
            return proposal.fundingRequired >= filters.minFunding!;
          }).toList();
        }
        if (filters.maxFunding != null) {
          proposals = proposals.where((proposal) {
            return proposal.fundingRequired <= filters.maxFunding!;
          }).toList();
        }
      }

      return proposals;
    } catch (e) {
      throw Exception('Failed to search proposals: $e');
    }
  }

  /// Uploads a proposal image to Firebase Storage.
  /// 
  /// Stores the image in the path: `proposals/{proposalId}/images/{filename}`
  /// 
  /// [proposalId] - The ID of the proposal
  /// [imageFile] - The image file to upload
  /// 
  /// Returns the download URL of the uploaded image.
  /// 
  /// Throws [FirebaseException] if the upload fails.
  Future<String> uploadProposalImage(String proposalId, File imageFile) async {
    try {
      final filename = imageFile.path.split('/').last;
      final ref = _storage.ref().child('proposals/$proposalId/images/$filename');
      
      final uploadTask = await ref.putFile(imageFile);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload proposal image: $e');
    }
  }

  /// Uploads a supporting document to Firebase Storage.
  /// 
  /// Stores the document in the path: `proposals/{proposalId}/documents/{filename}`
  /// 
  /// [proposalId] - The ID of the proposal
  /// [documentFile] - The document file to upload
  /// 
  /// Returns the download URL of the uploaded document.
  /// 
  /// Throws [FirebaseException] if the upload fails.
  Future<String> uploadSupportingDocument(String proposalId, File documentFile) async {
    try {
      final filename = documentFile.path.split('/').last;
      final ref = _storage.ref().child('proposals/$proposalId/documents/$filename');
      
      final uploadTask = await ref.putFile(documentFile);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload supporting document: $e');
    }
  }

  /// Deletes all files associated with a proposal from Firebase Storage.
  /// 
  /// Removes the entire proposal folder including:
  /// - Business logo
  /// - Proposal image
  /// - All supporting documents
  /// 
  /// [proposal] - The proposal whose files should be deleted
  /// 
  /// This is a private helper method used during proposal deletion.
  Future<void> _deleteProposalFiles(Proposal proposal) async {
    try {
      final proposalId = proposal.id;
      if (proposalId == null) return;

      // Delete the entire proposal folder in Storage
      final proposalFolderRef = _storage.ref().child('proposals/$proposalId');
      
      // List and delete all files in the proposal folder
      final listResult = await proposalFolderRef.listAll();
      
      // Delete all files in root folder
      for (var fileRef in listResult.items) {
        await fileRef.delete();
      }
      
      // Delete all files in subfolders (images, documents)
      for (var folderRef in listResult.prefixes) {
        final subListResult = await folderRef.listAll();
        for (var fileRef in subListResult.items) {
          await fileRef.delete();
        }
      }
    } catch (e) {
      // Log error but don't throw - we still want to delete the Firestore document
      // even if Storage cleanup fails
      // TODO: Use a proper logging framework in production
      // ignore: avoid_print
      print('Error deleting proposal files: $e');
    }
  }

  /// Cancels all pending interest requests for a proposal.
  /// 
  /// Updates the status of all pending interest requests linked to the proposal
  /// to 'withdrawn'. This prevents investors from continuing to interact with
  /// requests for deleted proposals.
  /// 
  /// [proposalId] - The ID of the proposal whose requests should be cancelled
  /// 
  /// This is a private helper method used during proposal deletion.
  /// 
  /// **Validates**: Requirements 10.3
  Future<void> _cancelPendingInterestRequests(String proposalId) async {
    try {
      final pendingRequests = await _firestore
          .collection('interestRequests')
          .where('proposalId', isEqualTo: proposalId)
          .where('status', isEqualTo: 'pending')
          .get();

      // Use a batch write for efficiency
      final batch = _firestore.batch();
      
      for (var doc in pendingRequests.docs) {
        batch.update(doc.reference, {
          'status': 'withdrawn',
          'respondedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
    } catch (e) {
      // Log error but don't throw - proposal deletion should proceed
      // even if cancelling requests fails
      // TODO: Use a proper logging framework in production
      // ignore: avoid_print
      print('Error cancelling pending interest requests: $e');
    }
  }

  /// Uploads a business logo to Firebase Storage.
  /// 
  /// Stores the logo in the path: `proposals/{proposalId}/logo/{filename}`
  /// 
  /// [proposalId] - The ID of the proposal
  /// [logoFile] - The logo file to upload
  /// 
  /// Returns the download URL of the uploaded logo.
  /// 
  /// Throws [FirebaseException] if the upload fails.
  Future<String> uploadBusinessLogo(String proposalId, File logoFile) async {
    try {
      final filename = logoFile.path.split('/').last;
      final ref = _storage.ref().child('proposals/$proposalId/logo/$filename');
      
      final uploadTask = await ref.putFile(logoFile);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload business logo: $e');
    }
  }
}
