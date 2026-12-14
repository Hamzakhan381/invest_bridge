import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../../shared/utils/constants.dart';
import '../../auth/providers/auth_providers.dart';
import '../../messaging/domain/conversation_model.dart';
import '../../messaging/providers/messaging_providers.dart';
import '../../proposals/domain/interest_request_model.dart';
import '../../proposals/domain/proposal_model.dart';
import '../../proposals/providers/proposal_providers.dart'
    hide currentUserIdProvider;
import '../data/investor_repository.dart';
import '../domain/investor_profile_model.dart';

/// Provider for InvestorRepository instance.
/// 
/// **Validates: Requirements 8.1, 8.3**
/// 
/// This provider creates and manages a singleton instance of InvestorRepository
/// with Firebase dependencies injected. The repository handles all investor
/// profile data operations including creation, updates, and real-time streaming.
final investorRepositoryProvider = Provider<InvestorRepository>((ref) {
  return InvestorRepository(
    firestore: ref.watch(firebaseFirestoreProvider),
    storage: ref.watch(firebaseStorageProvider),
  );
});

/// FutureProvider that fetches the investor profile by user ID.
/// 
/// **Validates: Requirements 8.1, 8.3**
/// 
/// This provider retrieves the investor profile for the specified user ID
/// from Firestore. It's useful for one-time profile fetches and displays
/// where real-time updates are not required.
/// 
/// The provider is autodispose, meaning it will clean up when no longer watched.
/// 
/// Parameters:
/// - [userId] - The UID of the investor whose profile to fetch
/// 
/// Returns:
/// - [InvestorProfile?] - The investor profile if it exists, null otherwise
/// 
/// Throws:
/// - [FirebaseException] if the Firestore read fails
/// 
/// Example usage:
/// ```dart
/// final profileAsync = ref.watch(investorProfileProvider(userId));
/// profileAsync.when(
///   data: (profile) => profile != null 
///     ? Text(profile.displayName)
///     : Text('Profile not found'),
///   loading: () => CircularProgressIndicator(),
///   error: (error, stack) => Text('Error: $error'),
/// );
/// ```
final investorProfileProvider = FutureProvider.autoDispose
    .family<InvestorProfile?, String>((ref, userId) async {
  final repository = ref.watch(investorRepositoryProvider);
  return await repository.getProfile(userId);
});

/// StreamProvider that streams real-time investor profile updates by user ID.
/// 
/// **Validates: Requirements 8.1, 8.3**
/// 
/// This provider establishes a real-time connection to Firestore and streams
/// updates whenever the investor profile changes. It's ideal for profile
/// displays that need to stay synchronized with the database in real-time.
/// 
/// The provider is autodispose, meaning it will close the stream when no longer watched.
/// 
/// Parameters:
/// - [userId] - The UID of the investor whose profile to watch
/// 
/// Returns:
/// - Stream<[InvestorProfile?]> - A stream that emits the investor profile
///   whenever it changes in Firestore. Emits null if the profile doesn't exist.
/// 
/// Example usage:
/// ```dart
/// final profileStream = ref.watch(watchInvestorProfileProvider(userId));
/// profileStream.when(
///   data: (profile) => profile != null 
///     ? ProfileWidget(profile: profile)
///     : Text('Profile not found'),
///   loading: () => CircularProgressIndicator(),
///   error: (error, stack) => ErrorWidget(error: error),
/// );
/// ```
final watchInvestorProfileProvider = StreamProvider.autoDispose
    .family<InvestorProfile?, String>((ref, userId) {
  final repository = ref.watch(investorRepositoryProvider);
  return repository.watchProfile(userId);
});

/// Convenience provider that fetches the current authenticated user's investor profile.
/// 
/// **Validates: Requirements 8.1, 8.3**
/// 
/// This provider combines the current user ID provider with the profile provider
/// to fetch the profile of the currently authenticated investor. It automatically
/// handles cases where no user is authenticated.
/// 
/// Returns:
/// - [InvestorProfile?] - The current user's investor profile if authenticated
///   and profile exists, null otherwise
/// 
/// Throws:
/// - [FirebaseException] if the Firestore read fails
/// 
/// Example usage:
/// ```dart
/// final profileAsync = ref.watch(currentInvestorProfileProvider);
/// profileAsync.when(
///   data: (profile) => profile != null 
///     ? Text('Welcome, ${profile.displayName}')
///     : Text('Please create your profile'),
///   loading: () => CircularProgressIndicator(),
///   error: (error, stack) => Text('Error: $error'),
/// );
/// ```
final currentInvestorProfileProvider = FutureProvider.autoDispose<InvestorProfile?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  
  if (userId == null) {
    return null;
  }
  
  final repository = ref.watch(investorRepositoryProvider);
  return await repository.getProfile(userId);
});

/// FutureProvider that fetches an investor profile by userId for public profile views.
///
/// **Validates: Requirements 8.7**
///
/// This is an alias for [investorProfileProvider] with a more intention-revealing name,
/// used specifically when displaying a public investor profile view screen.
/// The autoDispose family provider ensures the cache is released when the view is closed.
///
/// Parameters:
/// - [userId] - The UID of the investor whose profile to fetch
///
/// Returns:
/// - [InvestorProfile?] - The investor profile if it exists, null otherwise
///
/// Throws:
/// - [FirebaseException] if the Firestore read fails
final investorProfileByUserIdProvider =
    FutureProvider.autoDispose.family<InvestorProfile?, String>((ref, userId) async {
  final repository = ref.watch(investorRepositoryProvider);
  return await repository.getProfile(userId);
});

/// Convenience provider that streams the current authenticated user's investor profile.
/// 
/// **Validates: Requirements 8.1, 8.3**
/// 
/// This provider combines the current user ID provider with the stream profile provider
/// to watch the profile of the currently authenticated investor in real-time. It 
/// automatically handles cases where no user is authenticated.
/// 
/// Returns:
/// - Stream<[InvestorProfile?]> - A stream that emits the current user's profile
///   whenever it changes. Emits null if not authenticated or profile doesn't exist.
/// 
/// Example usage:
/// ```dart
/// final profileStream = ref.watch(watchCurrentInvestorProfileProvider);
/// profileStream.when(
///   data: (profile) => profile != null 
///     ? ProfileEditForm(profile: profile)
///     : CreateProfilePrompt(),
///   loading: () => LoadingIndicator(),
///   error: (error, stack) => ErrorDisplay(error: error),
/// );
/// ```
final watchCurrentInvestorProfileProvider = StreamProvider.autoDispose<InvestorProfile?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  
  if (userId == null) {
    return Stream.value(null);
  }
  
  final repository = ref.watch(investorRepositoryProvider);
  return repository.watchProfile(userId);
});

/// Summary data for the Investor Dashboard.
class InvestorDashboardSummary {
  final List<Proposal> recommendedProposals;
  final int pendingCount;
  final int acceptedCount;
  final int rejectedCount;
  final List<Conversation> activeConversations;

  const InvestorDashboardSummary({
    required this.recommendedProposals,
    required this.pendingCount,
    required this.acceptedCount,
    required this.rejectedCount,
    required this.activeConversations,
  });
}

/// StreamProvider watching all interest requests sent by the current investor.
///
/// **Validates: Requirements 13.4, 17.1, 17.6**
final sentRequestsStreamProvider =
    StreamProvider.autoDispose<List<InterestRequest>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return Stream.value([]);
  }
  final repository = ref.watch(investorRepositoryProvider);
  return repository.watchSentRequests(userId);
});

/// StreamProvider watching active conversations for the current investor.
///
/// **Validates: Requirements 13.5**
final activeConversationsStreamProvider =
    StreamProvider.autoDispose<List<Conversation>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return Stream.value([]);
  }
  final messagingRepo = ref.watch(messagingRepositoryProvider);
  return messagingRepo.watchConversations(userId);
});

/// FutureProvider fetching initial recommended proposals and summary counts
/// for the Investor Dashboard.
///
/// **Validates: Requirements 13.1, 13.2**
final investorDashboardProvider =
    FutureProvider.autoDispose<InvestorDashboardSummary>((ref) async {
  final userId = ref.watch(currentUserIdProvider) ??
      (await ref.watch(authStateProvider.future))?.uid;

  final proposalRepo = ref.watch(proposalRepositoryProvider);
  final recommended = await proposalRepo.getPublishedProposals(
    limit: maxRecommendedProposals,
  );

  if (userId == null) {
    return InvestorDashboardSummary(
      recommendedProposals: recommended,
      pendingCount: 0,
      acceptedCount: 0,
      rejectedCount: 0,
      activeConversations: const [],
    );
  }

  final firestore = ref.watch(firebaseFirestoreProvider);
  final requestsSnap = await firestore
      .collection('interestRequests')
      .where('investorId', isEqualTo: userId)
      .get();

  int pending = 0;
  int accepted = 0;
  int rejected = 0;

  for (final doc in requestsSnap.docs) {
    final req = InterestRequest.fromMap(doc.data(), doc.id);
    switch (req.status) {
      case 'pending':
        pending++;
        break;
      case 'accepted':
        accepted++;
        break;
      case 'rejected':
        rejected++;
        break;
    }
  }

  final conversationsSnap = await firestore
      .collection('conversations')
      .where('participantIds', arrayContains: userId)
      .get();
  final conversations = conversationsSnap.docs
      .map((doc) => Conversation.fromMap(doc.data(), doc.id))
      .toList()
    ..sort((a, b) => b.lastMessageTimestamp.compareTo(a.lastMessageTimestamp));

  return InvestorDashboardSummary(
    recommendedProposals: recommended,
    pendingCount: pending,
    acceptedCount: accepted,
    rejectedCount: rejected,
    activeConversations: conversations,
  );
});
