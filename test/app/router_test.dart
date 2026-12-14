import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/app/router.dart';
import 'package:invest_bridge/features/auth/domain/user_model.dart';
import 'package:invest_bridge/features/auth/presentation/login_screen.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/shared/utils/constants.dart';

void main() {
  User makeUser({
    String uid = 'u1',
    required String role,
    String status = 'active',
    bool profileComplete = true,
  }) =>
      User(
        uid: uid,
        email: '$uid@example.com',
        role: role,
        fullName: 'Test $role',
        accountStatus: status,
        profileComplete: profileComplete,
        createdAt: DateTime(2024, 1, 1),
      );

  group('resolveAuthRedirect unit tests', () {
    test('redirects unauthenticated users from protected routes to /login', () {
      expect(
        resolveAuthRedirect(
          matchedLocation: routeEntrepreneurDashboard,
          isAuthLoading: false,
          isAuthenticated: false,
          user: null,
        ),
        routeLogin,
      );
      expect(
        resolveAuthRedirect(
          matchedLocation: routeAdminUsers,
          isAuthLoading: false,
          isAuthenticated: false,
          user: null,
        ),
        routeLogin,
      );
    });

    test('allows unauthenticated users on public routes', () {
      expect(
        resolveAuthRedirect(
          matchedLocation: routeLogin,
          isAuthLoading: false,
          isAuthenticated: false,
          user: null,
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          matchedLocation: routeRegister,
          isAuthLoading: false,
          isAuthenticated: false,
          user: null,
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          matchedLocation: routeForgotPassword,
          isAuthLoading: false,
          isAuthenticated: false,
          user: null,
        ),
        isNull,
      );
    });

    test('redirects blocked user to /login', () {
      final blocked = makeUser(role: 'investor', status: 'blocked');
      expect(
        resolveAuthRedirect(
          matchedLocation: routeInvestorDashboard,
          isAuthLoading: false,
          isAuthenticated: true,
          user: blocked,
        ),
        routeLogin,
      );
    });

    test('redirects incomplete entrepreneur profile to /entrepreneur/profile',
        () {
      final incomplete = makeUser(role: 'entrepreneur', profileComplete: false);
      expect(
        resolveAuthRedirect(
          matchedLocation: routeEntrepreneurDashboard,
          isAuthLoading: false,
          isAuthenticated: true,
          user: incomplete,
        ),
        routeEntrepreneurProfile,
      );
    });

    test('redirects incomplete investor without onboarding to /onboarding', () {
      final incomplete = makeUser(role: 'investor', profileComplete: false);
      expect(
        resolveAuthRedirect(
          matchedLocation: routeInvestorDashboard,
          isAuthLoading: false,
          isAuthenticated: true,
          user: incomplete,
          onboardingCompleted: false,
        ),
        routeOnboarding,
      );
    });

    test('enforces role-based access control across entrepreneur/investor/admin',
        () {
      final entrepreneur = makeUser(role: 'entrepreneur');
      final investor = makeUser(role: 'investor');
      final admin = makeUser(role: 'admin');

      expect(
        resolveAuthRedirect(
          matchedLocation: routeInvestorDiscover,
          isAuthLoading: false,
          isAuthenticated: true,
          user: entrepreneur,
        ),
        routeEntrepreneurDashboard,
      );
      expect(
        resolveAuthRedirect(
          matchedLocation: routeAdminDashboard,
          isAuthLoading: false,
          isAuthenticated: true,
          user: investor,
        ),
        routeInvestorDashboard,
      );
      expect(
        resolveAuthRedirect(
          matchedLocation: routeEntrepreneurProposals,
          isAuthLoading: false,
          isAuthenticated: true,
          user: admin,
        ),
        routeAdminDashboard,
      );
      expect(
        resolveAuthRedirect(
          matchedLocation: routeAdminReports,
          isAuthLoading: false,
          isAuthenticated: true,
          user: admin,
        ),
        isNull,
      );
    });
  });

  group('routerProvider widget tests', () {
    testWidgets('unauthenticated navigation from splash goes to LoginScreen',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((_) => Stream.value(null)),
            currentUserProvider.overrideWith((_) => Future.value(null)),
            onboardingCompleteProvider.overrideWith((_) => Future.value(true)),
          ],
          child: Consumer(
            builder: (context, ref, _) => MaterialApp.router(
              routerConfig: ref.watch(routerProvider),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
