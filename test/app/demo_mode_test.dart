import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/app/demo_mode.dart';
import 'package:invest_bridge/features/admin/presentation/admin_dashboard.dart';
import 'package:invest_bridge/features/auth/presentation/login_screen.dart';
import 'package:invest_bridge/features/entrepreneur/presentation/entrepreneur_dashboard.dart';
import 'package:invest_bridge/features/investor/presentation/investor_dashboard.dart';
import 'package:invest_bridge/main.dart';

void main() {
  group('Offline Demo Mode End-to-End UI Tests', () {
    testWidgets('boots from splash to LoginScreen and enters Entrepreneur, Investor, and Admin dashboards',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: createDemoOverrides(),
          child: const MyApp(),
        ),
      );

      // Splash screen renders first
      expect(find.text('InvestBridge'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Routes to LoginScreen with offline demo quick-login buttons
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.text('Offline Demo Mode (No Firebase Needed)'),
        findsOneWidget,
      );

      // Enter Entrepreneur dashboard
      await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Entrepreneur'));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Entrepreneur'));
      await tester.pumpAndSettle();
      expect(find.byType(EntrepreneurDashboard), findsOneWidget);
      expect(find.text('Welcome back, Alice Founder'), findsOneWidget);
    });

    testWidgets('DemoStore quick login works for Investor and Admin roles',
        (tester) async {
      // Investor
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('investor_demo'),
          overrides: createDemoOverrides(),
          child: const MyApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Investor'));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Investor'));
      await tester.pumpAndSettle();
      expect(find.byType(InvestorDashboard), findsOneWidget);
      expect(find.text('Welcome back, Bob Investor'), findsOneWidget);

      // Admin
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('admin_demo'),
          overrides: createDemoOverrides(),
          child: const MyApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Admin'));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Admin'));
      await tester.pumpAndSettle();
      expect(find.byType(AdminDashboard), findsOneWidget);
      expect(find.text('Platform Overview'), findsOneWidget);
    });
  });
}
