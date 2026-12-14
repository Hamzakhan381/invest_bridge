import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/app/router.dart';
import 'package:invest_bridge/features/auth/presentation/login_screen.dart';
import 'package:invest_bridge/features/auth/providers/auth_providers.dart';
import 'package:invest_bridge/main.dart';

void main() {
  testWidgets('MyApp boots to SplashScreen and routes unauthenticated user to LoginScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((_) => Stream.value(null)),
          currentUserProvider.overrideWith((_) => Future.value(null)),
          onboardingCompleteProvider.overrideWith((_) => Future.value(true)),
        ],
        child: const MyApp(),
      ),
    );

    expect(find.text('InvestBridge'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
