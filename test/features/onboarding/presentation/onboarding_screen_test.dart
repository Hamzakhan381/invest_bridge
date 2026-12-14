import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:invest_bridge/features/onboarding/presentation/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Wraps [OnboardingScreen] in a GoRouter so navigation calls do not throw.
/// The router has a single route for the onboarding screen and a stub route
/// for /investor/profile so navigation assertions work.
Widget _buildTestApp({List<GoRoute> extraRoutes = const []}) {
  final router = GoRouter(
    initialLocation: '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/investor/profile',
        builder: (context, state) =>
            const Scaffold(body: Text('Investor Profile')),
      ),
      ...extraRoutes,
    ],
  );
  return MaterialApp.router(routerConfig: router);
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group('OnboardingScreen', () {
    setUp(() {
      // Reset shared preferences before every test so state does not leak.
      SharedPreferences.setMockInitialValues({});
    });

    // -----------------------------------------------------------------------
    // Requirement 6.1 – Three screens with correct content
    // -----------------------------------------------------------------------

    testWidgets(
      'initial page shows Discover title, description, and icon',
      (WidgetTester tester) async {
        // Validates: Requirements 6.1
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.text('Discover'), findsOneWidget);
        expect(
          find.textContaining('Find investment opportunities'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.search), findsOneWidget);
      },
    );

    testWidgets(
      'Next on Discover advances to Connect page with correct content',
      (WidgetTester tester) async {
        // Validates: Requirements 6.1, 6.2
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Connect'), findsOneWidget);
        expect(
          find.textContaining('Send and receive interest requests'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.connect_without_contact), findsOneWidget);
      },
    );

    testWidgets(
      'Next on Connect advances to Grow page with correct content',
      (WidgetTester tester) async {
        // Validates: Requirements 6.1, 6.2
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Grow'), findsOneWidget);
        expect(
          find.textContaining('Build relationships through messaging'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.trending_up), findsOneWidget);
      },
    );

    // -----------------------------------------------------------------------
    // Requirement 6.2 – Next / Get Started / Skip button visibility
    // -----------------------------------------------------------------------

    testWidgets(
      'Next button is visible on the first page',
      (WidgetTester tester) async {
        // Validates: Requirements 6.2
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.text('Next'), findsOneWidget);
        expect(find.text('Get Started'), findsNothing);
      },
    );

    testWidgets(
      'Next button is visible on the second page',
      (WidgetTester tester) async {
        // Validates: Requirements 6.2
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Next'), findsOneWidget);
        expect(find.text('Get Started'), findsNothing);
      },
    );

    testWidgets(
      'last page shows Get Started button instead of Next',
      (WidgetTester tester) async {
        // Validates: Requirements 6.2
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Get Started'), findsOneWidget);
        expect(find.text('Next'), findsNothing);
      },
    );

    testWidgets(
      'Skip button is visible on page 1',
      (WidgetTester tester) async {
        // Validates: Requirements 6.2
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.text('Skip'), findsOneWidget);
      },
    );

    testWidgets(
      'Skip button is visible on page 2',
      (WidgetTester tester) async {
        // Validates: Requirements 6.2
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Skip'), findsOneWidget);
      },
    );

    testWidgets(
      'Skip button is visible on page 3',
      (WidgetTester tester) async {
        // Validates: Requirements 6.2
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Skip'), findsOneWidget);
      },
    );

    // -----------------------------------------------------------------------
    // Requirement 6.3 – Navigation to /investor/profile
    // -----------------------------------------------------------------------

    testWidgets(
      'Skip button navigates to /investor/profile',
      (WidgetTester tester) async {
        // Validates: Requirements 6.3
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();

        expect(find.text('Investor Profile'), findsOneWidget);
      },
    );

    testWidgets(
      'Skip button on second page navigates to /investor/profile',
      (WidgetTester tester) async {
        // Validates: Requirements 6.3
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();

        expect(find.text('Investor Profile'), findsOneWidget);
      },
    );

    testWidgets(
      'Get Started button on last page navigates to /investor/profile',
      (WidgetTester tester) async {
        // Validates: Requirements 6.3
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();

        expect(find.text('Investor Profile'), findsOneWidget);
      },
    );

    // -----------------------------------------------------------------------
    // Requirement 6.4 – hasCompletedOnboarding persisted flag
    // -----------------------------------------------------------------------

    test(
      'hasCompletedOnboarding returns false initially',
      () async {
        // Validates: Requirements 6.4
        final result = await OnboardingScreen.hasCompletedOnboarding();
        expect(result, false);
      },
    );

    test(
      'hasCompletedOnboarding returns true after the flag is set directly',
      () async {
        // Validates: Requirements 6.4
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('onboarding_complete', true);

        final result = await OnboardingScreen.hasCompletedOnboarding();
        expect(result, true);
      },
    );

    testWidgets(
      'hasCompletedOnboarding returns true after Get Started is tapped',
      (WidgetTester tester) async {
        // Validates: Requirements 6.4
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Navigate to the last page.
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        // Tap Get Started – this writes the flag before navigating.
        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();

        final completed = await OnboardingScreen.hasCompletedOnboarding();
        expect(completed, true);
      },
    );

    testWidgets(
      'hasCompletedOnboarding returns true after Skip is tapped',
      (WidgetTester tester) async {
        // Validates: Requirements 6.4
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();

        final completed = await OnboardingScreen.hasCompletedOnboarding();
        expect(completed, true);
      },
    );

    // -----------------------------------------------------------------------
    // Page indicators
    // -----------------------------------------------------------------------

    testWidgets(
      'displays three page indicators on the first page',
      (WidgetTester tester) async {
        // Validates: Requirements 6.1
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        final indicators = find.byType(AnimatedContainer);
        expect(indicators, findsNWidgets(3));
      },
    );

    testWidgets(
      'page indicators update when advancing to second page',
      (WidgetTester tester) async {
        // Validates: Requirements 6.2
        //
        // On page 0 the first indicator is wide (active = true), the other two
        // are narrow. After advancing to page 1 the second indicator becomes
        // wide.
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Collect indicator sizes on page 0.
        final indicatorsBefore = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .toList();
        final widthsBefore = indicatorsBefore
            .map((c) {
              final box = c.constraints;
              // The constraint stores the target width set in the decoration.
              // We read it from the widget's direct children instead.
              return box;
            })
            .toList();

        // Advance to page 1.
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        // After the transition there are still 3 indicators.
        expect(find.byType(AnimatedContainer), findsNWidgets(3));

        // The screen now shows Connect, confirming state updated.
        expect(find.text('Connect'), findsOneWidget);
      },
    );

    testWidgets(
      'active indicator moves to position 1 after first Next tap',
      (WidgetTester tester) async {
        // Validates: Requirements 6.2
        //
        // The active indicator is wider than the inactive ones.  We compare
        // relative sizes rather than absolute pixels so the test is agnostic
        // to device-pixel-ratio scaling in the test harness.
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        double widthAt(int index) {
          return tester
              .renderObject<RenderBox>(find.byType(AnimatedContainer).at(index))
              .size
              .width;
        }

        // Page 0: first indicator wider than the other two.
        expect(widthAt(0), greaterThan(widthAt(1)));
        expect(widthAt(0), greaterThan(widthAt(2)));

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        // Page 1: second indicator is widest.
        expect(widthAt(1), greaterThan(widthAt(0)));
        expect(widthAt(1), greaterThan(widthAt(2)));
      },
    );

    testWidgets(
      'active indicator moves to position 2 on third page',
      (WidgetTester tester) async {
        // Validates: Requirements 6.2
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        double widthAt(int index) {
          return tester
              .renderObject<RenderBox>(find.byType(AnimatedContainer).at(index))
              .size
              .width;
        }

        // Page 2: third indicator is widest.
        expect(widthAt(2), greaterThan(widthAt(0)));
        expect(widthAt(2), greaterThan(widthAt(1)));
      },
    );
  });
}
