import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app/providers.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/error_display.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/theme_toggle_button.dart';
import '../../../shared/widgets/welcome_banner.dart';
import '../../auth/presentation/logout_handler.dart';
import '../../auth/providers/auth_providers.dart';
import '../../messaging/presentation/chat_screen.dart';
import '../../messaging/presentation/conversation_list_screen.dart';
import '../../notifications/presentation/notification_list_screen.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../proposals/presentation/proposal_detail_screen.dart';
import '../../proposals/presentation/widgets/proposal_card.dart';
import '../providers/investor_providers.dart';
import 'discovery_feed_screen.dart';
import 'profile_view_screen.dart';
import 'sent_requests_screen.dart';

/// Dashboard screen for Investor users.
///
/// Displays:
/// - Up to 10 recommended proposals (most recently published)
/// - Count of sent interest requests grouped by status (Pending, Accepted, Rejected)
/// - Active conversations list updated in real time
/// - Navigation to Discovery feed, Sent Requests, Conversations, Notifications,
///   Profile, and Logout.
///
/// **Validates: Requirements 13.1, 13.2, 13.3, 13.4, 13.5, 13.6, 4.1**
class InvestorDashboard extends ConsumerWidget {
  const InvestorDashboard({super.key});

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
    final dashboardAsync = ref.watch(investorDashboardProvider);
    final sentRequestsAsync = ref.watch(sentRequestsStreamProvider);
    final conversationsAsync = ref.watch(activeConversationsStreamProvider);
    final currentUserAsync = ref.watch(currentUserProvider);
    final userId = ref.watch(currentUserIdProvider);
    final unreadNotifications = ref.watch(unreadNotificationCountProvider);

    final displayName = currentUserAsync.valueOrNull?.fullName ?? 'Investor';
    final savedIds = ref.watch(savedProposalsProvider(userId));

    final liveCounts = sentRequestsAsync.whenOrNull(
      data: (requests) {
        int pending = 0;
        int accepted = 0;
        int rejected = 0;
        for (final r in requests) {
          if (r.status == 'pending') pending++;
          if (r.status == 'accepted') accepted++;
          if (r.status == 'rejected') rejected++;
        }
        return (pending: pending, accepted: accepted, rejected: rejected);
      },
    );

    final liveConversations = conversationsAsync.valueOrNull;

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
              route: routeInvestorNotifications,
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
              route: routeInvestorProfile,
              fallbackBuilder: userId != null
                  ? (_) => InvestorProfileViewScreen(userId: userId)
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
                    'Investor',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.explore_outlined),
              title: const Text('Discover Proposals'),
              onTap: () {
                Navigator.pop(context);
                _navigate(
                  context,
                  route: routeInvestorDiscover,
                  fallbackBuilder: (_) => const DiscoveryFeedScreen(),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.send_outlined),
              title: const Text('Sent Requests'),
              onTap: () {
                Navigator.pop(context);
                _navigate(
                  context,
                  route: routeInvestorSentRequests,
                  fallbackBuilder: (_) => const SentRequestsScreen(),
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
                  route: routeInvestorConversations,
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
                  route: routeInvestorNotifications,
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
                  route: routeInvestorProfile,
                  fallbackBuilder: userId != null
                      ? (_) => InvestorProfileViewScreen(userId: userId)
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
            ref.invalidate(investorDashboardProvider);
            ref.invalidate(sentRequestsStreamProvider);
            ref.invalidate(activeConversationsStreamProvider);
          },
        ),
        data: (summary) {
          final pending = liveCounts?.pending ?? summary.pendingCount;
          final accepted = liveCounts?.accepted ?? summary.acceptedCount;
          final rejected = liveCounts?.rejected ?? summary.rejectedCount;
          final conversations = liveConversations ?? summary.activeConversations;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(investorDashboardProvider);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                FadeSlideIn(
                  index: 0,
                  child: WelcomeBanner(
                    title: 'Welcome back, $displayName',
                    subtitle:
                        'Explore investment opportunities and manage your connections.',
                    badgeLabel: 'INVESTOR',
                    badgeIcon: Icons.trending_up,
                  ),
                ),
                const SizedBox(height: 16),

                // Sent Interest Requests Summary
                FadeSlideIn(
                  index: 1,
                  child: Card(
                    key: const Key('sent_requests_summary_card'),
                    child: InkWell(
                      onTap: () => _navigate(
                        context,
                        route: routeInvestorSentRequests,
                        fallbackBuilder: (_) => const SentRequestsScreen(),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Sent Interest Requests',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _CountColumn(
                                  key: const Key('pending_count_stat'),
                                  label: 'Pending',
                                  count: pending,
                                  color: Colors.orange,
                                ),
                                _CountColumn(
                                  key: const Key('accepted_count_stat'),
                                  label: 'Accepted',
                                  count: accepted,
                                  color: Colors.green,
                                ),
                                _CountColumn(
                                  key: const Key('rejected_count_stat'),
                                  label: 'Rejected',
                                  count: rejected,
                                  color: Colors.red,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Active Conversations Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Active Conversations (${conversations.length})',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    TextButton(
                      onPressed: () => _navigate(
                        context,
                        route: routeInvestorConversations,
                        fallbackBuilder: (_) => const ConversationListScreen(),
                      ),
                      child: const Text('View All'),
                    ),
                  ],
                ),
                if (conversations.isEmpty)
                  const FadeSlideIn(
                    index: 2,
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No active conversations yet.'),
                      ),
                    ),
                  )
                else
                  ...conversations.take(5).toList().asMap().entries.map((entry) {
                    final index = entry.key;
                    final conv = entry.value;
                    return FadeSlideIn(
                      index: index + 2,
                      child: Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.chat_bubble_outline),
                          ),
                          title: Text(
                            conv.lastMessageText.isEmpty
                                ? 'New connection'
                                : conv.lastMessageText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            DateFormat.MMMd()
                                .add_jm()
                                .format(conv.lastMessageTimestamp),
                          ),
                          onTap: () {
                            if (conv.id != null) {
                              _navigate(
                                context,
                                route: '/investor/conversations/${conv.id}',
                                fallbackBuilder: (_) => ChatScreen(
                                  conversationId: conv.id!,
                                  initialConversation: conv,
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 16),

                // Recommended Proposals (up to 10)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recommended Proposals',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    TextButton(
                      key: const Key('discover_all_button'),
                      onPressed: () => _navigate(
                        context,
                        route: routeInvestorDiscover,
                        fallbackBuilder: (_) => const DiscoveryFeedScreen(),
                      ),
                      child: const Text('Discover All'),
                    ),
                  ],
                ),
                if (summary.recommendedProposals.isEmpty)
                  FadeSlideIn(
                    index: conversations.length + 2,
                    child: const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No published proposals available yet.'),
                      ),
                    ),
                  )
                else
                  ...summary.recommendedProposals.asMap().entries.map((entry) {
                    final index = entry.key;
                    final proposal = entry.value;
                    final isBookmarked =
                        proposal.id != null && savedIds.contains(proposal.id);
                    return FadeSlideIn(
                      index: conversations.length + index + 2,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ProposalCard(
                          proposal: proposal,
                          isBookmarked: isBookmarked,
                          onBookmarkToggle: proposal.id == null
                              ? null
                              : () => ref
                                  .read(savedProposalsProvider(userId).notifier)
                                  .toggle(proposal.id!),
                          onTap: () {
                            if (proposal.id != null) {
                              _navigate(
                                context,
                                route: '/investor/proposals/${proposal.id}',
                                fallbackBuilder: (_) => ProposalDetailScreen(
                                  proposalId: proposal.id!,
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    );
                  }),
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
                route: routeInvestorDiscover,
                fallbackBuilder: (_) => const DiscoveryFeedScreen(),
              );
              break;
            case 2:
              _navigate(
                context,
                route: routeInvestorSentRequests,
                fallbackBuilder: (_) => const SentRequestsScreen(),
              );
              break;
            case 3:
              _navigate(
                context,
                route: routeInvestorConversations,
                fallbackBuilder: (_) => const ConversationListScreen(),
              );
              break;
            case 4:
              _navigate(
                context,
                route: routeInvestorNotifications,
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
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Discover',
          ),
          const NavigationDestination(
            icon: Icon(Icons.send_outlined),
            selectedIcon: Icon(Icons.send),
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

class _CountColumn extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _CountColumn({
    super.key,
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedCounter(
          value: count,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        const SizedBox(height: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
