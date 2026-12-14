import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/proposal_repository.dart';
import '../domain/proposal_model.dart';

export '../../auth/providers/auth_providers.dart' show currentUserIdProvider;

/// Provider for ProposalRepository instance.
/// 
/// Creates and provides a ProposalRepository with Firebase dependencies.
/// This provider is used by other proposal-related providers to access
/// the repository layer.
/// 
/// **Validates**: Requirements 9.1, 11.1, 11.2
final proposalRepositoryProvider = Provider<ProposalRepository>((ref) {
  return ProposalRepository(
    ref.watch(firebaseFirestoreProvider),
    ref.watch(firebaseStorageProvider),
  );
});

/// StreamProvider that watches the authenticated user's proposals in real-time.
/// 
/// Streams all proposals owned by the current user, ordered by creation date
/// in descending order. Updates automatically when proposals are created,
/// updated, or deleted.
/// 
/// Returns `AsyncValue<List<Proposal>>`:
/// - AsyncData with list of proposals when data is available
/// - AsyncLoading while loading initial data
/// - AsyncError if the stream encounters an error
/// 
/// **Validates**: Requirements 9.1, 11.1, 11.2
final userProposalsProvider = StreamProvider.autoDispose<List<Proposal>>((ref) {
  final repository = ref.watch(proposalRepositoryProvider);
  final userId = ref.watch(currentUserIdProvider);

  // If no user is authenticated, return an empty stream
  if (userId == null) {
    return Stream.value([]);
  }

  return repository.watchUserProposals(userId);
});

/// FutureProvider family that fetches a single proposal by ID.
/// 
/// Takes a proposal ID as a parameter and retrieves the full proposal
/// document from Firestore.
/// 
/// [proposalId] - The ID of the proposal to fetch
/// 
/// Returns `AsyncValue<Proposal>`:
/// - AsyncData with the proposal when successfully fetched
/// - AsyncLoading while loading
/// - AsyncError if the proposal is not found or an error occurs
/// 
/// Usage:
/// ```dart
/// final proposalAsync = ref.watch(proposalDetailProvider('proposal123'));
/// proposalAsync.when(
///   data: (proposal) => Text(proposal.businessName),
///   loading: () => CircularProgressIndicator(),
///   error: (err, stack) => Text('Error: $err'),
/// );
/// ```
/// 
/// **Validates**: Requirements 11.1, 11.2
final proposalDetailProvider = FutureProvider.autoDispose.family<Proposal, String>(
  (ref, proposalId) async {
    final repository = ref.watch(proposalRepositoryProvider);
    return repository.getProposal(proposalId);
  },
);
