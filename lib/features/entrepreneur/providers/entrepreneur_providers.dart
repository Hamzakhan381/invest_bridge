import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../../shared/utils/constants.dart';
import '../../auth/providers/auth_providers.dart';
import '../../messaging/domain/conversation_model.dart';
import '../../proposals/domain/interest_request_model.dart';
import '../../proposals/domain/proposal_model.dart';
import '../data/entrepreneur_repository.dart';
import '../domain/entrepreneur_profile_model.dart';

/// Provider for EntrepreneurRepository instance
/// 
/// **Validates: Requirement 7.1**
/// 
/// This provider creates and provides access to the EntrepreneurRepository
/// which handles all entrepreneur profile-related data operations including
/// creating, updating, and retrieving profiles, as well as managing profile
/// photo uploads and interest request responses.
final entrepreneurRepositoryProvider = Provider<EntrepreneurRepository>((ref) {
  return EntrepreneurRepository(
    firestore: ref.watch(firebaseFirestoreProvider),
    storage: ref.watch(firebaseStorageProvider),
  );
});

/// Provider that fetches an entrepreneur profile by user ID
/// 
/// **Validates: Requirement 7.1**
/// 
/// This provider requires [userId] parameter to identify which entrepreneur's
/// profile to fetch. It returns a Future that resolves to the EntrepreneurProfile.
/// 
/// The profile is fetched once when the provider is first accessed and cached
/// until the provider is disposed (when navigating away or when explicitly
/// invalidated).
/// 
/// Usage:
/// ```dart
/// final profileAsync = ref.watch(entrepreneurProfileProvider(userId));
/// profileAsync.when(
///   data: (profile) => ProfileView(profile: profile),
///   loading: () => CircularProgressIndicator(),
///   error: (error, stack) => ErrorWidget(error),
/// );
/// ```
/// 
/// To refresh the profile data:
/// ```dart
/// ref.invalidate(entrepreneurProfileProvider(userId));
/// ```
final entrepreneurProfileProvider = FutureProvider.autoDispose
    .family<EntrepreneurProfile, String>((ref, userId) async {
  final repository = ref.watch(entrepreneurRepositoryProvider);
  return repository.getProfile(userId);
});

/// Provider that streams real-time updates for an entrepreneur profile
/// 
/// **Validates: Requirement 7.3**
/// 
/// This provider requires [userId] parameter to identify which entrepreneur's
/// profile to stream. It returns a Stream of EntrepreneurProfile that
/// automatically updates whenever the profile data changes in Firestore.
/// 
/// The stream is automatically managed by Riverpod and will be disposed
/// when no longer watched by any widgets.
/// 
/// Usage:
/// ```dart
/// final profileAsync = ref.watch(watchEntrepreneurProfileProvider(userId));
/// profileAsync.when(
///   data: (profile) => ProfileView(profile: profile),
///   loading: () => CircularProgressIndicator(),
///   error: (error, stack) => ErrorWidget(error),
/// );
/// ```
/// 
/// Use this provider when you need real-time updates (e.g., on the profile
/// edit screen where changes should reflect immediately). Use
/// [entrepreneurProfileProvider] for one-time fetches (e.g., viewing another
/// user's profile).
final watchEntrepreneurProfileProvider = StreamProvider.autoDispose
    .family<EntrepreneurProfile, String>((ref, userId) {
  final repository = ref.watch(entrepreneurRepositoryProvider);
  return repository.watchProfile(userId);
});

/// Represents a recent activity event shown on the Entrepreneur Dashboard.
class EntrepreneurActivityItem {
  final String id;
  final String title;
  final String subtitle;
  final DateTime timestamp;
  final String type; // 'interest_request' | 'conversation'

  const EntrepreneurActivityItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.type,
  });
}

/// Summary data model for [entrepreneurDashboardProvider].
class EntrepreneurDashboardSummary {
  final int draftCount;
  final int publishedCount;
  final int closedCount;
  final int pendingRequestCount;
  final List<EntrepreneurActivityItem> recentActivities;

  const EntrepreneurDashboardSummary({
    required this.draftCount,
    required this.publishedCount,
    required this.closedCount,
    required this.pendingRequestCount,
    required this.recentActivities,
  });

  int get totalProposals => draftCount + publishedCount + closedCount;
}

/// StreamProvider that watches interest requests for the authenticated entrepreneur.
///
/// **Validates: Requirements 11.5, 12.1**
final interestRequestsStreamProvider =
    StreamProvider.autoDispose<List<InterestRequest>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return Stream.value([]);
  }
  final repository = ref.watch(entrepreneurRepositoryProvider);
  return repository.watchInterestRequests(userId);
});

/// FutureProvider that fetches summary data for the Entrepreneur Dashboard.
///
/// Retrieves proposals scoped to the entrepreneur UID, pending request counts,
/// and up to [maxRecentActivityEvents] (20) recent activity events ordered by
/// descending timestamp.
///
/// **Validates: Requirements 11.1, 11.2**
final entrepreneurDashboardProvider =
    FutureProvider.autoDispose<EntrepreneurDashboardSummary>((ref) async {
  final userId = ref.watch(currentUserIdProvider) ??
      (await ref.watch(authStateProvider.future))?.uid;

  if (userId == null) {
    return const EntrepreneurDashboardSummary(
      draftCount: 0,
      publishedCount: 0,
      closedCount: 0,
      pendingRequestCount: 0,
      recentActivities: [],
    );
  }

  final firestore = ref.watch(firebaseFirestoreProvider);

  // Fetch entrepreneur's proposals
  final proposalsSnap = await firestore
      .collection('proposals')
      .where('entrepreneurId', isEqualTo: userId)
      .get();

  int draftCount = 0;
  int publishedCount = 0;
  int closedCount = 0;
  final proposalNames = <String, String>{};

  for (final doc in proposalsSnap.docs) {
    final proposal = Proposal.fromMap(doc.data(), doc.id);
    proposalNames[doc.id] = proposal.businessName;
    switch (proposal.status) {
      case 'draft':
        draftCount++;
        break;
      case 'published':
        publishedCount++;
        break;
      case 'closed':
        closedCount++;
        break;
    }
  }

  // Fetch entrepreneur's interest requests
  final requestsSnap = await firestore
      .collection('interestRequests')
      .where('entrepreneurId', isEqualTo: userId)
      .get();

  int pendingRequestCount = 0;
  final activities = <EntrepreneurActivityItem>[];

  for (final doc in requestsSnap.docs) {
    final req = InterestRequest.fromMap(doc.data(), doc.id);
    if (req.status == 'pending') {
      pendingRequestCount++;
    }
    final proposalTitle = proposalNames[req.proposalId] ?? 'your proposal';
    activities.add(
      EntrepreneurActivityItem(
        id: 'req_${doc.id}',
        title: req.status == 'pending'
            ? 'New interest request'
            : 'Interest request ${req.status}',
        subtitle: 'For $proposalTitle',
        timestamp: req.submittedAt,
        type: 'interest_request',
      ),
    );
  }

  // Fetch accepted conversations
  final conversationsSnap = await firestore
      .collection('conversations')
      .where('participantIds', arrayContains: userId)
      .get();

  for (final doc in conversationsSnap.docs) {
    final conv = Conversation.fromMap(doc.data(), doc.id);
    final proposalTitle = proposalNames[conv.proposalId] ?? 'a proposal';
    activities.add(
      EntrepreneurActivityItem(
        id: 'conv_${doc.id}',
        title: 'Conversation started',
        subtitle: 'Discussing $proposalTitle',
        timestamp: conv.createdAt,
        type: 'conversation',
      ),
    );
  }

  activities.sort((a, b) => b.timestamp.compareTo(a.timestamp));

  return EntrepreneurDashboardSummary(
    draftCount: draftCount,
    publishedCount: publishedCount,
    closedCount: closedCount,
    pendingRequestCount: pendingRequestCount,
    recentActivities: activities.take(maxRecentActivityEvents).toList(),
  );
});
