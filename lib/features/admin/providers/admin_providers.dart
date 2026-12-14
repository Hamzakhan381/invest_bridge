import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../auth/domain/user_model.dart';
import '../../proposals/domain/proposal_model.dart';
import '../data/admin_repository.dart';
import '../domain/report_model.dart';

/// Provider for AdminRepository instance.
/// 
/// **Validates: Requirements 22.1, 22.3, 23.1, 24.1, 25.1**
/// 
/// This provider creates and provides access to the AdminRepository
/// which handles all administrative operations including user management,
/// proposal moderation, report management, and platform statistics retrieval.
final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(
    firestore: ref.watch(firebaseFirestoreProvider),
  );
});

/// Provider that fetches platform statistics.
/// 
/// **Validates: Requirements 22.1, 22.3**
/// 
/// Returns a map containing platform-wide statistics:
/// - 'users': Total number of registered users
/// - 'proposals': Total number of published proposals
/// - 'unresolvedReports': Total number of unresolved reports
/// 
/// The statistics are fetched once when the provider is first accessed and
/// cached until explicitly invalidated.
/// 
/// Usage:
/// ```dart
/// final statsAsync = ref.watch(platformStatisticsProvider);
/// statsAsync.when(
///   data: (stats) => StatsDisplay(
///     users: stats['users']!,
///     proposals: stats['proposals']!,
///     reports: stats['unresolvedReports']!,
///   ),
///   loading: () => CircularProgressIndicator(),
///   error: (error, stack) => ErrorWidget(error),
/// );
/// ```
/// 
/// To refresh the statistics:
/// ```dart
/// ref.invalidate(platformStatisticsProvider);
/// ```
final platformStatisticsProvider = FutureProvider.autoDispose<Map<String, int>>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getPlatformStatistics();
});

/// Provider that fetches all users with optional search filtering.
/// 
/// **Validates: Requirements 23.1, 22.3**
/// 
/// Returns a list of all registered users. When used with the [searchQuery]
/// parameter, it filters users whose Display Name or Email contains the
/// search text (case-insensitive).
/// 
/// Usage without search:
/// ```dart
/// final usersAsync = ref.watch(allUsersProvider(null));
/// ```
/// 
/// Usage with search:
/// ```dart
/// final usersAsync = ref.watch(allUsersProvider('john'));
/// ```
/// 
/// The result is cached and automatically refreshed when the search query
/// parameter changes.
final allUsersProvider = FutureProvider.autoDispose
    .family<List<User>, String?>((ref, searchQuery) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getAllUsers(searchQuery: searchQuery);
});

/// Provider that fetches all proposals with optional search filtering.
/// 
/// **Validates: Requirements 24.1, 22.3**
/// 
/// Returns a list of all proposals ordered by creation date (descending).
/// When used with the [searchQuery] parameter, it filters proposals whose
/// Business Name or Entrepreneur name contains the search text (case-insensitive).
/// 
/// Usage without search:
/// ```dart
/// final proposalsAsync = ref.watch(allProposalsProvider(null));
/// ```
/// 
/// Usage with search:
/// ```dart
/// final proposalsAsync = ref.watch(allProposalsProvider('tech'));
/// ```
/// 
/// The result is cached and automatically refreshed when the search query
/// parameter changes.
final allProposalsProvider = FutureProvider.autoDispose
    .family<List<Proposal>, String?>((ref, searchQuery) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getAllProposals(searchQuery: searchQuery);
});

/// Provider that fetches all reports.
/// 
/// **Validates: Requirements 25.1, 22.3**
/// 
/// Returns a list of all reports ordered by submission date (descending).
/// Reports include information about the reporter, reported subject (user or proposal),
/// reason, description, status (unresolved/resolved/dismissed), and timestamps.
/// 
/// Usage:
/// ```dart
/// final reportsAsync = ref.watch(allReportsProvider);
/// reportsAsync.when(
///   data: (reports) => ReportsList(reports: reports),
///   loading: () => CircularProgressIndicator(),
///   error: (error, stack) => ErrorWidget(error),
/// );
/// ```
/// 
/// To refresh the reports list:
/// ```dart
/// ref.invalidate(allReportsProvider);
/// ```
final allReportsProvider = FutureProvider.autoDispose<List<Report>>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getAllReports();
});

/// Detailed statistics model for [AdminDashboard].
class AdminDashboardStats {
  final int totalUsers;
  final int totalEntrepreneurs;
  final int totalInvestors;
  final int totalPublishedProposals;
  final int unresolvedReports;

  const AdminDashboardStats({
    required this.totalUsers,
    required this.totalEntrepreneurs,
    required this.totalInvestors,
    required this.totalPublishedProposals,
    required this.unresolvedReports,
  });
}

/// Combines platform counts and role breakdown for [AdminDashboard].
final adminDashboardStatsProvider =
    FutureProvider.autoDispose<AdminDashboardStats>((ref) async {
  final stats = await ref.watch(platformStatisticsProvider.future);
  final users = await ref.watch(allUsersProvider(null).future);

  final entrepreneurs =
      users.where((u) => u.role == 'entrepreneur').length;
  final investors = users.where((u) => u.role == 'investor').length;

  return AdminDashboardStats(
    totalUsers: stats['users'] ?? users.length,
    totalEntrepreneurs: entrepreneurs,
    totalInvestors: investors,
    totalPublishedProposals: stats['proposals'] ?? 0,
    unresolvedReports: stats['unresolvedReports'] ?? 0,
  );
});
