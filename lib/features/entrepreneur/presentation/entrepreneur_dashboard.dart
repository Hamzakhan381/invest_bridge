import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/error_display.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/theme_toggle_button.dart';
import '../../../shared/widgets/welcome_banner.dart';
import '../../auth/presentation/logout_handler.dart';
import '../../auth/providers/auth_providers.dart';
import '../../messaging/presentation/conversation_list_screen.dart';
import '../../notifications/presentation/notification_list_screen.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../proposals/presentation/proposal_list_screen.dart';
import '../providers/entrepreneur_providers.dart';
import 'interest_request_list_screen.dart';
import 'profile_view_screen.dart';

/// Dashboard screen for Entrepreneur users.
///
/// Displays:
/// - Total proposals grouped by status (Draft, Published, Closed)
/// - Real-time pending interest requests count via [interestRequestsStreamProvider]
/// - Up to 20 recent activity events ordered by descending timestamp
/// - Navigation to Proposals, Interest Requests, Conversations, Notifications,
///   Profile, and Logout.
///
/// **Validates: Requirements 11.1, 11.2, 11.3, 11.4, 11.5, 4.1**
class EntrepreneurDashboard extends ConsumerWidget {
  const EntrepreneurDashboard({super.key});

  void _navigate(
    BuildContext context, {
    required String route,
    WidgetBuilder? fallbackBuilder,
  }) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(route);
    } else if (fallbackBuilder != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: fallbackBuilder),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(entrepreneurDashboardProvider);
    final requestsStreamAsync = ref.watch(interestRequestsStreamProvider);
    final currentUserAsync = ref.watch(currentUserProvider);
    final userId = ref.watch(currentUserIdProvider);
    final unreadNotifications = ref.watch(unreadNotificationCountProvider);

    final displayName = currentUserAsync.valueOrNull?.fullName ?? 'Entrepreneur';
    final livePendingCount = requestsStreamAsync.whenOrNull(
      data: (requests) =>
          requests.where((request) => request.status == 'pending').length,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          const ThemeModeToggleButton(),
          IconButton(
            key: const Key('notifications_button'),
            tooltip: 'Notifications',
            onPressed: () => _navigate(
              context,
              route: routeEntrepreneurNotifications,
            ),
            icon: Badge(
              isLabelVisible: unreadNotifications > 0,
              label: Text('$unreadNotifications'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            key: const Key('profile_button'),
            tooltip: 'Profile',
            onPressed: () => _navigate(
              context,
              route: routeEntrepreneurProfile,
              fallbackBuilder: userId != null
                  ? (_) => EntrepreneurProfileViewScreen(userId: userId)
                  : null,
            ),
            icon: const Icon(Icons.person_outline),
          ),
          const LogoutIconButton(),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF071626),
                    Color(0xFF0B2B48),
                    Color(0xFF0C4A6E),
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const AppLogo(size: 44),
                  const SizedBox(height: 10),
                  Text(
                    displayName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    'Entrepreneur',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('My Proposals'),
              onTap: () {
                Navigator.pop(context);
                _navigate(
                  context,
                  route: routeEntrepreneurProposals,
                  fallbackBuilder: (_) => const ProposalListScreen(),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.inbox_outlined),
              title: const Text('Interest Requests'),
              onTap: () {
                Navigator.pop(context);
                _navigate(
                  context,
                  route: routeEntrepreneurInterestRequests,
                  fallbackBuilder: (_) => const InterestRequestListScreen(),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat_outlined),
              title: const Text('Conversations'),
              onTap: () {
                Navigator.pop(context);
                _navigate(
                  context,
                  route: routeEntrepreneurConversations,
                  fallbackBuilder: (_) => const ConversationListScreen(),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('Notifications'),
              onTap: () {
                Navigator.pop(context);
                _navigate(
                  context,
                  route: routeEntrepreneurNotifications,
                  fallbackBuilder: (_) => const NotificationListScreen(),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Profile'),
              onTap: () {
                Navigator.pop(context);
                _navigate(
                  context,
                  route: routeEntrepreneurProfile,
                  fallbackBuilder: userId != null
                      ? (_) => EntrepreneurProfileViewScreen(userId: userId)
                      : null,
                );
              },
            ),
            const Divider(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.0),
              child: LogoutButton(),
            ),
          ],
        ),
      ),
      body: dashboardAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading dashboard...'),
        error: (error, _) => ErrorDisplay(
          message: 'Failed to load dashboard data. Please try again.',
          onRetry: () {
            ref.invalidate(entrepreneurDashboardProvider);
            ref.invalidate(interestRequestsStreamProvider);
          },
        ),
        data: (summary) {
          final pendingCount = livePendingCount ?? summary.pendingRequestCount;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(entrepreneurDashboardProvider);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                FadeSlideIn(
                  index: 0,
                  child: WelcomeBanner(
                    title: 'Welcome back, $displayName',
                    subtitle:
                        'Monitor your proposals and incoming investor interest.',
                    badgeLabel: 'ENTREPRENEUR',
                    badgeIcon: Icons.rocket_launch_outlined,
                  ),
                ),
                const SizedBox(height: 16),

                // Summary Cards
                Row(
                  children: [
                    Expanded(
                      child: FadeSlideIn(
                        index: 1,
                        child: _SummaryCard(
                          key: const Key('proposals_summary_card'),
                          title: 'Proposals',
                          numericValue: summary.totalProposals,
                          subtitle:
                              'Draft: ${summary.draftCount} • Published: ${summary.publishedCount} • Closed: ${summary.closedCount}',
                          icon: Icons.description_outlined,
                          onTap: () => _navigate(
                            context,
                            route: routeEntrepreneurProposals,
                            fallbackBuilder: (_) => const ProposalListScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FadeSlideIn(
                        index: 2,
                        child: _SummaryCard(
                          key: const Key('pending_requests_summary_card'),
                          title: 'Pending Requests',
                          numericValue: pendingCount,
                          subtitle: 'Tap to review requests',
                          icon: Icons.inbox_outlined,
                          highlight: pendingCount > 0,
                          onTap: () => _navigate(
                            context,
                            route: routeEntrepreneurInterestRequests,
                            fallbackBuilder: (_) =>
                                const InterestRequestListScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Status breakdown chips
                FadeSlideIn(
                  index: 3,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        avatar: const Icon(Icons.edit_note, size: 18),
                        label: Text('Draft: ${summary.draftCount}'),
                      ),
                      Chip(
                        avatar: const Icon(Icons.public, size: 18),
                        label: Text('Published: ${summary.publishedCount}'),
                      ),
                      Chip(
                        avatar: const Icon(Icons.lock_outline, size: 18),
                        label: Text('Closed: ${summary.closedCount}'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Quick Navigation Actions
                Text(
                  'Quick Actions',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                FadeSlideIn(
                  index: 4,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => _navigate(
                          context,
                          route: routeEntrepreneurProposalCreate,
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text('New Proposal'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => _navigate(
                          context,
                          route: routeEntrepreneurProposals,
                          fallbackBuilder: (_) => const ProposalListScreen(),
                        ),
                        icon: const Icon(Icons.description),
                        label: const Text('Proposals'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => _navigate(
                          context,
                          route: routeEntrepreneurInterestRequests,
                          fallbackBuilder: (_) =>
                              const InterestRequestListScreen(),
                        ),
                        icon: const Icon(Icons.inbox),
                        label: const Text('Interest Requests'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => _navigate(
                          context,
                          route: routeEntrepreneurConversations,
                          fallbackBuilder: (_) =>
                              const ConversationListScreen(),
                        ),
                        icon: const Icon(Icons.chat),
                        label: const Text('Conversations'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Recent Activity (up to 20 events)
                Text(
                  'Recent Activity',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (summary.recentActivities.isEmpty)
                  const FadeSlideIn(
                    index: 5,
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('No recent activity yet.'),
                        ),
                      ),
                    ),
                  )
                else
                  ...summary.recentActivities.asMap().entries.map(
                    (entry) {
                      final index = entry.key;
                      final activity = entry.value;
                      return FadeSlideIn(
                        index: index + 5,
                        child: Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Icon(
                                activity.type == 'conversation'
                                    ? Icons.chat_bubble_outline
                                    : Icons.handshake_outlined,
                              ),
                            ),
                            title: Text(activity.title),
                            subtitle: Text(activity.subtitle),
                            trailing: Text(
                              DateFormat.MMMd().add_jm().format(activity.timestamp),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          switch (index) {
            case 0:
              break;
            case 1:
              _navigate(
                context,
                route: routeEntrepreneurProposals,
                fallbackBuilder: (_) => const ProposalListScreen(),
              );
              break;
            case 2:
              _navigate(
                context,
                route: routeEntrepreneurInterestRequests,
                fallbackBuilder: (_) => const InterestRequestListScreen(),
              );
              break;
            case 3:
              _navigate(
                context,
                route: routeEntrepreneurConversations,
                fallbackBuilder: (_) => const ConversationListScreen(),
              );
              break;
            case 4:
              _navigate(
                context,
                route: routeEntrepreneurNotifications,
                fallbackBuilder: (_) => const NotificationListScreen(),
              );
              break;
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          const NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description),
            label: 'Proposals',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: (livePendingCount ?? 0) > 0,
              label: Text('${livePendingCount ?? 0}'),
              child: const Icon(Icons.inbox_outlined),
            ),
            selectedIcon: const Icon(Icons.inbox),
            label: 'Requests',
          ),
          const NavigationDestination(
            icon: Icon(Icons.chat_outlined),
            selectedIcon: Icon(Icons.chat),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unreadNotifications > 0,
              label: Text('$unreadNotifications'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: const Icon(Icons.notifications),
            label: 'Alerts',
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatefulWidget {
  final String title;
  final int numericValue;
  final String subtitle;
  final IconData icon;
  final bool highlight;
  final VoidCallback onTap;

  const _SummaryCard({
    super.key,
    required this.title,
    required this.numericValue,
    required this.subtitle,
    required this.icon,
    this.highlight = false,
    required this.onTap,
  });

  @override
  State<_SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends State<_SummaryCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Card(
        color: widget.highlight ? colorScheme.primaryContainer : null,
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => _controller.forward(),
          onTapUp: (_) => _controller.reverse(),
          onTapCancel: () => _controller.reverse(),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: widget.highlight
                            ? colorScheme.primary.withValues(alpha: 0.16)
                            : colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        widget.icon,
                        size: 20,
                        color: widget.highlight
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.primary,
                      ),
                    ),
                    AnimatedCounter(
                      value: widget.numericValue,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: widget.highlight
                                ? colorScheme.onPrimaryContainer
                                : null,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.title,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
