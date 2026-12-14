import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/error_display.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/theme_toggle_button.dart';
import '../../../shared/widgets/welcome_banner.dart';
import '../../auth/presentation/logout_handler.dart';
import '../providers/admin_providers.dart';
import 'proposal_moderation_screen.dart';
import 'report_management_screen.dart';
import 'user_management_screen.dart';

/// Dashboard screen for Administrator users displaying platform statistics
/// and navigation to User Management, Proposal Moderation, and Report Management.
class AdminDashboard extends ConsumerWidget {
  const AdminDashboard({super.key});

  void _navigate(
    BuildContext context, {
    required String route,
    required WidgetBuilder fallbackBuilder,
  }) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(route);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: fallbackBuilder),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminDashboardStatsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: const [
          ThemeModeToggleButton(),
          LogoutIconButton(),
        ],
      ),
      body: statsAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading statistics...'),
        error: (error, _) => ErrorDisplay(
          message: 'Failed to load platform statistics. Please try again.',
          onRetry: () {
            ref.invalidate(platformStatisticsProvider);
            ref.invalidate(allUsersProvider(null));
            ref.invalidate(adminDashboardStatsProvider);
          },
        ),
        data: (stats) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(platformStatisticsProvider);
              ref.invalidate(allUsersProvider(null));
              ref.invalidate(adminDashboardStatsProvider);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const FadeSlideIn(
                  index: 0,
                  child: WelcomeBanner(
                    title: 'Platform Control Center',
                    subtitle:
                        'Monitor user growth, moderate listings, and resolve community reports.',
                    badgeLabel: 'ADMIN',
                    badgeIcon: Icons.shield_outlined,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Platform Overview',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.35,
                  children: [
                    FadeSlideIn(
                      index: 1,
                      child: _AdminStatCard(
                        key: const Key('admin_stat_entrepreneurs'),
                        title: 'Entrepreneurs',
                        numericValue: stats.totalEntrepreneurs,
                        icon: Icons.rocket_launch_outlined,
                      ),
                    ),
                    FadeSlideIn(
                      index: 2,
                      child: _AdminStatCard(
                        key: const Key('admin_stat_investors'),
                        title: 'Investors',
                        numericValue: stats.totalInvestors,
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                    ),
                    FadeSlideIn(
                      index: 3,
                      child: _AdminStatCard(
                        key: const Key('admin_stat_proposals'),
                        title: 'Published Proposals',
                        numericValue: stats.totalPublishedProposals,
                        icon: Icons.description_outlined,
                      ),
                    ),
                    FadeSlideIn(
                      index: 4,
                      child: _AdminStatCard(
                        key: const Key('admin_stat_reports'),
                        title: 'Pending Reports',
                        numericValue: stats.unresolvedReports,
                        icon: Icons.flag_outlined,
                        highlight: stats.unresolvedReports > 0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Management Tools',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                FadeSlideIn(
                  index: 5,
                  child: Card(
                    child: ListTile(
                      key: const Key('admin_nav_users'),
                      leading: const Icon(Icons.people_outline),
                      title: const Text('User Management'),
                      subtitle: Text(
                        '${stats.totalUsers} registered users • Search, inspect, block/unblock',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _navigate(
                        context,
                        route: routeAdminUsers,
                        fallbackBuilder: (_) => const UserManagementScreen(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FadeSlideIn(
                  index: 6,
                  child: Card(
                    child: ListTile(
                      key: const Key('admin_nav_proposals'),
                      leading: const Icon(Icons.fact_check_outlined),
                      title: const Text('Proposal Moderation'),
                      subtitle: const Text(
                        'Review all proposals and remove violating listings',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _navigate(
                        context,
                        route: routeAdminProposals,
                        fallbackBuilder: (_) => const ProposalModerationScreen(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FadeSlideIn(
                  index: 7,
                  child: Card(
                    child: ListTile(
                      key: const Key('admin_nav_reports'),
                      leading: const Icon(Icons.report_gmailerrorred_outlined),
                      title: const Text('Report Management'),
                      subtitle: Text(
                        '${stats.unresolvedReports} unresolved reports awaiting review',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _navigate(
                        context,
                        route: routeAdminReports,
                        fallbackBuilder: (_) => const ReportManagementScreen(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const LogoutButton(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  final String title;
  final int numericValue;
  final IconData icon;
  final bool highlight;

  const _AdminStatCard({
    super.key,
    required this.title,
    required this.numericValue,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: highlight ? colorScheme.errorContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: highlight
                        ? colorScheme.error.withValues(alpha: 0.12)
                        : colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: highlight
                        ? colorScheme.onErrorContainer
                        : colorScheme.primary,
                  ),
                ),
                AnimatedCounter(
                  value: numericValue,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: highlight
                            ? colorScheme.onErrorContainer
                            : null,
                      ),
                ),
              ],
            ),
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: highlight ? colorScheme.onErrorContainer : null,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
