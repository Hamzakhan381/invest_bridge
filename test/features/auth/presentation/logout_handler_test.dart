import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:invest_bridge/features/auth/data/auth_service.dart';
import 'package:invest_bridge/features/auth/presentation/logout_handler.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

/// **Validates: Requirements 4.1, 4.2, 4.3, 4.4**
///
/// - Requirement 4.1: Logout option accessible from main navigation menus
/// - Requirement 4.2: Displays confirmation dialog before proceeding
/// - Requirement 4.3: Signs out user and navigates to Login screen on confirm
/// - Requirement 4.4: Displays error SnackBar if sign-out call fails
@GenerateMocks([AuthService])
import 'logout_handler_test.mocks.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Wraps the widget-under-test in a [ProviderScope] with the mock [AuthService]
/// and a minimal [GoRouter] so that `context.go('/login')` does not throw.
Widget buildTestApp({
  required MockAuthService mockAuthService,
  required Widget child,
  GoRouter? router,
}) {
  final effectiveRouter =
      router ??
      GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, __) => Scaffold(body: child)),
          GoRoute(
            path: '/login',
            builder: (_, __) => const Scaffold(body: Text('Login Screen')),
          ),
        ],
      );

  return ProviderScope(
    overrides: [
      authServiceProvider.overrideWithValue(mockAuthService),
    ],
    child: MaterialApp.router(routerConfig: effectiveRouter),
  );
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  late MockAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockAuthService();
  });

  // ---- LogoutButton -------------------------------------------------------

  group('LogoutButton', () {
    testWidgets('renders with default label and icon', (tester) async {
      // Requirement 4.1: Logout option must be present in the UI.
      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: const LogoutButton(),
        ),
      );

      expect(find.text('Logout'), findsOneWidget);
      expect(find.byIcon(Icons.logout), findsOneWidget);
    });

    testWidgets('renders with custom label and icon when provided',
        (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: const LogoutButton(
            label: 'Sign Out',
            icon: Icons.exit_to_app,
          ),
        ),
      );

      expect(find.text('Sign Out'), findsOneWidget);
      expect(find.byIcon(Icons.exit_to_app), findsOneWidget);
    });

    testWidgets('shows confirmation dialog when tapped', (tester) async {
      // Requirement 4.2: Must display confirmation dialog before proceeding.
      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: const LogoutButton(),
        ),
      );

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      // The LogoutConfirmationDialog should be visible.
      expect(find.text('Are you sure you want to logout?'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('dialog contains Cancel and Logout confirm buttons',
        (tester) async {
      // Requirement 4.2: Dialog must allow the user to cancel.
      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: const LogoutButton(),
        ),
      );

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel'), findsOneWidget);
      // "Logout" appears in both the button that opened the dialog and the
      // dialog's confirm button – at least two occurrences are expected.
      expect(find.text('Logout'), findsAtLeastNWidgets(2));
    });

    testWidgets('does not call signOut when Cancel is tapped', (tester) async {
      // Requirement 4.2: User must be able to dismiss the dialog without
      // triggering sign-out.
      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: const LogoutButton(),
        ),
      );

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      // Dismiss via Cancel.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      verifyNever(mockAuthService.signOut());
    });

    testWidgets('calls signOut and navigates to /login on confirm',
        (tester) async {
      // Requirement 4.3: Must sign out and navigate to the Login screen.
      when(mockAuthService.signOut()).thenAnswer((_) async {});

      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: const LogoutButton(),
        ),
      );

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      // Confirm the dialog – the confirm button is a FilledButton inside the
      // AlertDialog. The title also says "Logout" so we disambiguate by type.
      final confirmButton = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      );
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      verify(mockAuthService.signOut()).called(1);

      // After successful sign-out the router should have navigated to /login.
      expect(find.text('Login Screen'), findsOneWidget);
    });

    testWidgets('shows error SnackBar when signOut throws AuthException',
        (tester) async {
      // Requirement 4.4: Must display error message if sign-out fails.
      when(mockAuthService.signOut()).thenThrow(
        AuthException('Logout failed. Please try again.', 'logout-failed'),
      );

      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: Scaffold(body: const LogoutButton()),
        ),
      );

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      final confirmButton = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      );
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      expect(find.text('Logout failed. Please try again.'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets(
        'shows generic error SnackBar when signOut throws unexpected exception',
        (tester) async {
      // Requirement 4.4: Fallback error message for unexpected failures.
      when(mockAuthService.signOut()).thenThrow(Exception('Network error'));

      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: Scaffold(body: const LogoutButton()),
        ),
      );

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      final confirmButton = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      );
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      expect(find.text('Logout failed. Please try again.'), findsOneWidget);
    });

    testWidgets('does not navigate when signOut fails', (tester) async {
      // Requirement 4.4: On failure the user should stay on the current screen.
      when(mockAuthService.signOut()).thenThrow(
        AuthException('Logout failed. Please try again.', 'logout-failed'),
      );

      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: Scaffold(body: const LogoutButton()),
        ),
      );

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      final confirmButton = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      );
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      // Login screen must NOT be visible.
      expect(find.text('Login Screen'), findsNothing);
    });
  });

  // ---- LogoutIconButton ---------------------------------------------------

  group('LogoutIconButton', () {
    testWidgets('renders logout icon with tooltip', (tester) async {
      // Requirement 4.1: Icon-only variant must still be accessible.
      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: const LogoutIconButton(),
        ),
      );

      expect(find.byIcon(Icons.logout), findsOneWidget);
      expect(
        find.byTooltip('Logout'),
        findsOneWidget,
      );
    });

    testWidgets('shows confirmation dialog when icon is tapped',
        (tester) async {
      // Requirement 4.2: Same confirmation requirement applies to icon button.
      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: const LogoutIconButton(),
        ),
      );

      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();

      expect(find.text('Are you sure you want to logout?'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('calls signOut and navigates to /login on confirm',
        (tester) async {
      // Requirement 4.3: Icon variant must behave identically to text button.
      when(mockAuthService.signOut()).thenAnswer((_) async {});

      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: const LogoutIconButton(),
        ),
      );

      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();

      final confirmButton = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      );
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      verify(mockAuthService.signOut()).called(1);
      expect(find.text('Login Screen'), findsOneWidget);
    });

    testWidgets('shows error SnackBar when signOut throws', (tester) async {
      // Requirement 4.4: Error handling applies to icon variant too.
      when(mockAuthService.signOut()).thenThrow(
        AuthException('Logout failed. Please try again.', 'logout-failed'),
      );

      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: Scaffold(body: const LogoutIconButton()),
        ),
      );

      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();

      final confirmButton2 = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      );
      await tester.tap(confirmButton2);
      await tester.pumpAndSettle();

      expect(find.text('Logout failed. Please try again.'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('does not call signOut when Cancel is tapped', (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          mockAuthService: mockAuthService,
          child: const LogoutIconButton(),
        ),
      );

      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      verifyNever(mockAuthService.signOut());
    });
  });
}
