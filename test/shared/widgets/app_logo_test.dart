import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/shared/widgets/app_logo.dart';

void main() {
  group('AppLogo Widget Tests', () {
    testWidgets('renders semantics label and requested square size',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: AppLogo(size: 84),
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('InvestBridge logo'), findsOneWidget);
      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(AppLogo),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(paint.size, const Size.square(84));
    });

    testWidgets('supports animate mode and custom progress without badge',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppLogo(size: 64, animate: true),
                AppLogo(size: 48, showBadge: false, progress: 0.5),
              ],
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(find.byType(AppLogo), findsNWidgets(2));
    });
  });
}
