import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../shared/utils/constants.dart';
import '../features/admin/presentation/admin_dashboard.dart';
import '../features/admin/presentation/proposal_moderation_screen.dart';
import '../features/admin/presentation/report_management_screen.dart';
import '../features/admin/presentation/user_management_screen.dart';
import '../features/auth/domain/user_model.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/registration_screen.dart';
import '../features/auth/presentation/splash_screen.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/entrepreneur/presentation/entrepreneur_dashboard.dart';
import '../features/entrepreneur/presentation/interest_request_list_screen.dart';
import '../features/entrepreneur/presentation/profile_form_screen.dart';
import '../features/entrepreneur/presentation/profile_view_screen.dart';
import '../features/investor/presentation/discovery_feed_screen.dart';
import '../features/investor/presentation/investor_dashboard.dart';
import '../features/investor/presentation/profile_form_screen.dart';
import '../features/investor/presentation/profile_view_screen.dart';
import '../features/investor/presentation/sent_requests_screen.dart';
import '../features/messaging/domain/conversation_model.dart';
import '../features/messaging/presentation/chat_screen.dart';
import '../features/messaging/presentation/conversation_list_screen.dart';
import '../features/notifications/presentation/notification_list_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/proposals/presentation/proposal_detail_screen.dart';
import '../features/proposals/presentation/proposal_form_screen.dart';
import '../features/proposals/presentation/proposal_list_screen.dart';

/// Tracks whether the user has already completed onboarding.
final onboardingCompleteProvider = FutureProvider<bool>((ref) async {
  return OnboardingScreen.hasCompletedOnboarding();
});

/// Computes redirect path for a given auth/profile/role state, or null if allowed.
String? resolveAuthRedirect({
  required String matchedLocation,
  required bool isAuthLoading,
  required bool isAuthenticated,
  required User? user,
  bool onboardingCompleted = true,
}) {
  if (matchedLocation == routeRoot || matchedLocation == routeSplash) {
    return null;
  }

  if (isAuthLoading) {
    return null;
  }

  const publicRoutes = {
    routeLogin,
    routeRegister,
    routeForgotPassword,
  };

  if (!isAuthenticated) {
    return publicRoutes.contains(matchedLocation) ? null : routeLogin;
  }

  if (user == null) {
    return null;
  }

  if (user.accountStatus == 'blocked') {
    return matchedLocation == routeLogin ? null : routeLogin;
  }

  if (!user.profileComplete) {
    if (user.role == 'investor' && !onboardingCompleted) {
      if (matchedLocation == routeOnboarding ||
          matchedLocation == routeInvestorProfile) {
        return null;
      }
      return routeOnboarding;
    }

    final profileRoute = user.role == 'entrepreneur'
        ? routeEntrepreneurProfile
        : user.role == 'investor'
            ? routeInvestorProfile
            : routeAdminDashboard;
    return matchedLocation == profileRoute ? null : profileRoute;
  }

  final dashboardRoute = '/${user.role}/dashboard';

  if (publicRoutes.contains(matchedLocation) ||
      matchedLocation == routeOnboarding) {
    return dashboardRoute;
  }

  // Role-based access control guards
  if (matchedLocation.startsWith('/entrepreneur') &&
      user.role != 'entrepreneur') {
    return dashboardRoute;
  }
  if (matchedLocation.startsWith('/investor') && user.role != 'investor') {
    return dashboardRoute;
  }
  if (matchedLocation.startsWith('/admin') && user.role != 'admin') {
    return dashboardRoute;
  }

  return null;
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

CustomTransitionPage<void> _smoothPage(
  GoRouterState state,
  Widget child, {
  Offset beginOffset = const Offset(0.04, 0),
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: beginOffset,
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Application [GoRouter] provider with auth, profile, and RBAC redirect logic.
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();

  ref.listen(authStateProvider, (_, _) => refreshNotifier.refresh());
  ref.listen(currentUserProvider, (_, _) => refreshNotifier.refresh());
  ref.listen(onboardingCompleteProvider, (_, _) => refreshNotifier.refresh());

  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: routeSplash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final userAsync = ref.read(currentUserProvider);
      final onboardingAsync = ref.read(onboardingCompleteProvider);

      return resolveAuthRedirect(
        matchedLocation: state.matchedLocation,
        isAuthLoading: authState.isLoading,
        isAuthenticated: authState.valueOrNull != null,
        user: userAsync.valueOrNull,
        onboardingCompleted: onboardingAsync.valueOrNull ?? true,
      );
    },
    routes: [
      GoRoute(
        path: routeRoot,
        pageBuilder: (context, state) =>
            _smoothPage(state, const SplashScreen(), beginOffset: Offset.zero),
      ),
      GoRoute(
        path: routeSplash,
        pageBuilder: (context, state) =>
            _smoothPage(state, const SplashScreen(), beginOffset: Offset.zero),
      ),
      GoRoute(
        path: routeLogin,
        pageBuilder: (context, state) => _smoothPage(
          state,
          const LoginScreen(),
          beginOffset: const Offset(0, 0.03),
        ),
      ),
      GoRoute(
        path: routeRegister,
        pageBuilder: (context, state) =>
            _smoothPage(state, const RegistrationScreen()),
      ),
      GoRoute(
        path: routeForgotPassword,
        pageBuilder: (context, state) =>
            _smoothPage(state, const ForgotPasswordScreen()),
      ),
      GoRoute(
        path: routeOnboarding,
        pageBuilder: (context, state) => _smoothPage(
          state,
          const OnboardingScreen(),
          beginOffset: const Offset(0, 0.03),
        ),
      ),

      // Entrepreneur routes
      GoRoute(
        path: routeEntrepreneurDashboard,
        pageBuilder: (context, state) => _smoothPage(
          state,
          const EntrepreneurDashboard(),
          beginOffset: Offset.zero,
        ),
      ),
      GoRoute(
        path: routeEntrepreneurProfile,
        pageBuilder: (context, state) {
          final user = ref.read(currentUserProvider).valueOrNull;
          final child = (user != null && user.profileComplete)
              ? EntrepreneurProfileViewScreen(userId: user.uid)
              : const EntrepreneurProfileFormScreen();
          return _smoothPage(state, child);
        },
      ),
      GoRoute(
        path: routeEntrepreneurProposals,
        pageBuilder: (context, state) =>
            _smoothPage(state, const ProposalListScreen()),
      ),
      GoRoute(
        path: routeEntrepreneurProposalCreate,
        pageBuilder: (context, state) => _smoothPage(
          state,
          const ProposalFormScreen(),
          beginOffset: const Offset(0, 0.06),
        ),
      ),
      GoRoute(
        path: routeEntrepreneurProposalEdit,
        pageBuilder: (context, state) => _smoothPage(
          state,
          ProposalFormScreen(proposalId: state.pathParameters['id']),
          beginOffset: const Offset(0, 0.06),
        ),
      ),
      GoRoute(
        path: routeEntrepreneurInterestRequests,
        pageBuilder: (context, state) =>
            _smoothPage(state, const InterestRequestListScreen()),
      ),
      GoRoute(
        path: routeEntrepreneurConversations,
        pageBuilder: (context, state) =>
            _smoothPage(state, const ConversationListScreen()),
      ),
      GoRoute(
        path: routeEntrepreneurConversationDetail,
        pageBuilder: (context, state) => _smoothPage(
          state,
          ChatScreen(
            conversationId: state.pathParameters['id']!,
            initialConversation: state.extra as Conversation?,
          ),
        ),
      ),
      GoRoute(
        path: routeEntrepreneurNotifications,
        pageBuilder: (context, state) =>
            _smoothPage(state, const NotificationListScreen()),
      ),

      // Investor routes
      GoRoute(
        path: routeInvestorDashboard,
        pageBuilder: (context, state) => _smoothPage(
          state,
          const InvestorDashboard(),
          beginOffset: Offset.zero,
        ),
      ),
      GoRoute(
        path: routeInvestorProfile,
        pageBuilder: (context, state) {
          final user = ref.read(currentUserProvider).valueOrNull;
          final child = (user != null && user.profileComplete)
              ? InvestorProfileViewScreen(userId: user.uid)
              : const InvestorProfileFormScreen();
          return _smoothPage(state, child);
        },
      ),
      GoRoute(
        path: routeInvestorDiscover,
        pageBuilder: (context, state) =>
            _smoothPage(state, const DiscoveryFeedScreen()),
      ),
      GoRoute(
        path: routeInvestorProposalDetail,
        pageBuilder: (context, state) => _smoothPage(
          state,
          ProposalDetailScreen(proposalId: state.pathParameters['id']!),
          beginOffset: const Offset(0, 0.05),
        ),
      ),
      GoRoute(
        path: routeInvestorSentRequests,
        pageBuilder: (context, state) =>
            _smoothPage(state, const SentRequestsScreen()),
      ),
      GoRoute(
        path: routeInvestorConversations,
        pageBuilder: (context, state) =>
            _smoothPage(state, const ConversationListScreen()),
      ),
      GoRoute(
        path: routeInvestorConversationDetail,
        pageBuilder: (context, state) => _smoothPage(
          state,
          ChatScreen(
            conversationId: state.pathParameters['id']!,
            initialConversation: state.extra as Conversation?,
          ),
        ),
      ),
      GoRoute(
        path: routeInvestorNotifications,
        pageBuilder: (context, state) =>
            _smoothPage(state, const NotificationListScreen()),
      ),

      // Admin routes
      GoRoute(
        path: routeAdminDashboard,
        pageBuilder: (context, state) => _smoothPage(
          state,
          const AdminDashboard(),
          beginOffset: Offset.zero,
        ),
      ),
      GoRoute(
        path: routeAdminUsers,
        pageBuilder: (context, state) =>
            _smoothPage(state, const UserManagementScreen()),
      ),
      GoRoute(
        path: routeAdminProposals,
        pageBuilder: (context, state) =>
            _smoothPage(state, const ProposalModerationScreen()),
      ),
      GoRoute(
        path: routeAdminReports,
        pageBuilder: (context, state) =>
            _smoothPage(state, const ReportManagementScreen()),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                'Route not found: ${state.uri}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go(routeSplash),
                child: const Text('Go Home'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
});
