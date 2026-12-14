import 'package:cloud_firestore/cloud_firestore.dart';
import '../../auth/domain/user_model.dart';
import '../../proposals/domain/proposal_model.dart';
import '../domain/report_model.dart';

/// Repository for administrative operations with Firestore.
/// 
/// Satisfies Requirements:
/// - 22.1, 22.3, 22.4: Retrieves platform statistics for admin dashboard
/// - 23.1, 23.2, 23.3: Manages user data, search, and account status updates
/// - 24.1, 24.3, 24.4: Manages proposal moderation and removal
/// - 25.1, 25.2, 25.3, 25.4, 25.6: Manages report submission, retrieval, and status updates
class AdminRepository {
  final FirebaseFirestore _firestore;

  AdminRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Retrieves all users with optional search query filtering.
  /// 
  /// Requirement 23.1: Lists all registered users with Display Name, Email, Role,
  /// and account status (Active / Blocked).
  /// 
  /// Requirement 23.2: Filters the displayed user list to records whose Display Name
  /// or Email contains the entered text when a search query is provided.
  /// 
  /// [searchQuery] - Optional text to filter users by Display Name or Email
  /// 
  /// Returns a list of User models matching the search criteria.
  /// Throws [FirebaseException] if Firestore read fails.
  Future<List<User>> getAllUsers({String? searchQuery}) async {
    try {
      // Fetch all users
      final querySnapshot = await _firestore.collection('users').get();

      var users = querySnapshot.docs
          .map((doc) => User.fromMap(doc.data()))
          .toList();

      // Apply search filter if provided
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final lowerQuery = searchQuery.toLowerCase();
        users = users.where((user) {
          return user.fullName.toLowerCase().contains(lowerQuery) ||
              user.email.toLowerCase().contains(lowerQuery);
        }).toList();
      }

      return users;
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to retrieve users: ${e.message}',
      );
    }
  }

  /// Updates a user's account status to 'blocked'.
  /// 
  /// Requirement 23.4: Updates the user's account status to Blocked in Firestore
  /// when an Administrator blocks a user.
  /// 
  /// [userId] - The UID of the user to block
  /// 
  /// Throws [FirebaseException] if Firestore update fails.
  Future<void> blockUser(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'accountStatus': 'blocked',
      });
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to block user: ${e.message}',
      );
    }
  }

  /// Updates a user's account status to 'active'.
  /// 
  /// Requirement 23.5: Updates the user's account status to Active in Firestore
  /// when an Administrator unblocks a user.
  /// 
  /// [userId] - The UID of the user to unblock
  /// 
  /// Throws [FirebaseException] if Firestore update fails.
  Future<void> unblockUser(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'accountStatus': 'active',
      });
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to unblock user: ${e.message}',
      );
    }
  }

  /// Retrieves all proposals with optional search query filtering.
  /// 
  /// Requirement 24.1: Lists all proposals with Business Name, Entrepreneur name,
  /// Proposal_Status, and creation timestamp.
  /// 
  /// Requirement 24.2: Filters the displayed proposal list to records whose Business Name
  /// or Entrepreneur name contains the entered text when a search query is provided.
  /// 
  /// [searchQuery] - Optional text to filter proposals by Business Name or Entrepreneur name
  /// 
  /// Returns a list of Proposal models matching the search criteria.
  /// Throws [FirebaseException] if Firestore read fails.
  Future<List<Proposal>> getAllProposals({String? searchQuery}) async {
    try {
      // Fetch all proposals
      final querySnapshot = await _firestore
          .collection('proposals')
          .orderBy('createdAt', descending: true)
          .get();

      var proposals = querySnapshot.docs
          .map((doc) => Proposal.fromMap(doc.data(), doc.id))
          .toList();

      // Apply search filter if provided
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final lowerQuery = searchQuery.toLowerCase();
        
        // We need to fetch entrepreneur names for filtering
        // Create a map of entrepreneurId to fullName
        final entrepreneurIds = proposals.map((p) => p.entrepreneurId).toSet();
        final entrepreneurNames = <String, String>{};
        
        for (final entrepreneurId in entrepreneurIds) {
          try {
            final userDoc = await _firestore
                .collection('users')
                .doc(entrepreneurId)
                .get();
            if (userDoc.exists && userDoc.data() != null) {
              entrepreneurNames[entrepreneurId] = 
                  (userDoc.data()!['fullName'] as String).toLowerCase();
            }
          } catch (e) {
            // If we can't fetch a specific user, just skip them
            continue;
          }
        }
        
        proposals = proposals.where((proposal) {
          final businessNameMatch = 
              proposal.businessName.toLowerCase().contains(lowerQuery);
          final entrepreneurNameMatch = 
              entrepreneurNames[proposal.entrepreneurId]?.contains(lowerQuery) ?? false;
          return businessNameMatch || entrepreneurNameMatch;
        }).toList();
      }

      return proposals;
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to retrieve proposals: ${e.message}',
      );
    }
  }

  /// Updates a proposal's status to 'removed'.
  /// 
  /// Requirement 24.5: Sets the proposal's status to Removed in Firestore when an
  /// Administrator confirms removal, making it invisible to Investors and Entrepreneurs
  /// in all non-admin views.
  /// 
  /// [proposalId] - The ID of the proposal to remove
  /// 
  /// Throws [FirebaseException] if Firestore update fails.
  Future<void> removeProposal(String proposalId) async {
    try {
      await _firestore.collection('proposals').doc(proposalId).update({
        'status': 'removed',
      });
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to remove proposal: ${e.message}',
      );
    }
  }

  /// Retrieves all reports ordered by submission date.
  /// 
  /// Requirement 25.1: Lists all Reports with reporter Display Name, report subject
  /// (Display Name for user reports or Business Name for proposal reports), report reason,
  /// submission timestamp, and resolution status (Unresolved / Resolved / Dismissed).
  /// 
  /// Returns a list of all Report models.
  /// Throws [FirebaseException] if Firestore read fails.
  Future<List<Report>> getAllReports() async {
    try {
      final querySnapshot = await _firestore
          .collection('reports')
          .orderBy('submittedAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => Report.fromMap(doc.data(), doc.id))
          .toList();
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to retrieve reports: ${e.message}',
      );
    }
  }

  /// Updates a report's status to 'resolved'.
  /// 
  /// Requirement 25.3: Updates the Report's status to Resolved in Firestore when
  /// an Administrator resolves a Report.
  /// 
  /// [reportId] - The ID of the report to resolve
  /// 
  /// Throws [FirebaseException] if Firestore update fails.
  Future<void> resolveReport(String reportId) async {
    try {
      await _firestore.collection('reports').doc(reportId).update({
        'status': 'resolved',
        'resolvedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to resolve report: ${e.message}',
      );
    }
  }

  /// Updates a report's status to 'dismissed'.
  /// 
  /// Requirement 25.4: Updates the Report's status to Dismissed in Firestore when
  /// an Administrator dismisses a Report.
  /// 
  /// [reportId] - The ID of the report to dismiss
  /// 
  /// Throws [FirebaseException] if Firestore update fails.
  Future<void> dismissReport(String reportId) async {
    try {
      await _firestore.collection('reports').doc(reportId).update({
        'status': 'dismissed',
        'resolvedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to dismiss report: ${e.message}',
      );
    }
  }

  /// Creates a new report document.
  /// 
  /// Requirement 25.6: Allows any authenticated user to submit a Report against a
  /// Proposal or another user by selecting a reason from a predefined list and
  /// providing an optional description of no more than 1000 characters.
  /// 
  /// [report] - The Report model to submit
  /// 
  /// Throws [FirebaseException] if Firestore write fails.
  Future<void> submitReport(Report report) async {
    try {
      final reportWithTimestamp = report.copyWith(
        submittedAt: DateTime.now(),
        status: 'unresolved',
      );

      await _firestore
          .collection('reports')
          .add(reportWithTimestamp.toMap());
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to submit report: ${e.message}',
      );
    }
  }

  /// Aggregates and returns platform statistics.
  /// 
  /// Requirement 22.3: Displays on the Admin dashboard: total registered users,
  /// total published proposals, and total unresolved Reports.
  /// 
  /// Requirement 22.4: Retrieves aggregate counts from Firestore using server-side
  /// queries scoped to the Administrator role.
  /// 
  /// Returns a map with keys 'users', 'proposals', and 'unresolvedReports' containing
  /// their respective counts.
  /// Throws [FirebaseException] if Firestore read fails.
  Future<Map<String, int>> getPlatformStatistics() async {
    try {
      // Get total users count
      final usersSnapshot = await _firestore.collection('users').get();
      final totalUsers = usersSnapshot.docs.length;

      // Get total published proposals count
      final proposalsSnapshot = await _firestore
          .collection('proposals')
          .where('status', isEqualTo: 'published')
          .get();
      final totalProposals = proposalsSnapshot.docs.length;

      // Get unresolved reports count
      final reportsSnapshot = await _firestore
          .collection('reports')
          .where('status', isEqualTo: 'unresolved')
          .get();
      final unresolvedReports = reportsSnapshot.docs.length;

      return {
        'users': totalUsers,
        'proposals': totalProposals,
        'unresolvedReports': unresolvedReports,
      };
    } on FirebaseException catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: e.code,
        message: 'Failed to retrieve platform statistics: ${e.message}',
      );
    }
  }
}
