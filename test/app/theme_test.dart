import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/app/theme.dart';

void main() {
  group('AppTheme', () {
    test('lightTheme should have Material Design 3 enabled', () {
      final theme = AppTheme.lightTheme;

      expect(theme.useMaterial3, true);
      expect(theme.brightness, Brightness.light);
    });

    test('darkTheme should have Material Design 3 enabled', () {
      final theme = AppTheme.darkTheme;

      expect(theme.useMaterial3, true);
      expect(theme.brightness, Brightness.dark);
    });

    test('lightTheme should have proper color scheme', () {
      final theme = AppTheme.lightTheme;
      final colorScheme = theme.colorScheme;

      expect(colorScheme.brightness, Brightness.light);
      expect(colorScheme.primary, const Color(0xFF006494));
      expect(colorScheme.secondary, const Color(0xFF4A5F71));
      expect(colorScheme.tertiary, const Color(0xFF5D5B7D));
      expect(colorScheme.error, const Color(0xFFBA1A1A));
      expect(theme.extension<AppBrandColors>(), isNotNull);
    });

    test('darkTheme should have proper color scheme', () {
      final theme = AppTheme.darkTheme;
      final colorScheme = theme.colorScheme;

      expect(colorScheme.brightness, Brightness.dark);
      expect(colorScheme.primary, const Color(0xFF8FCEFF));
      expect(colorScheme.secondary, const Color(0xFFB7C9DA));
      expect(colorScheme.tertiary, const Color(0xFFD1BEE0));
      expect(colorScheme.error, const Color(0xFFFFB4AB));
      expect(theme.extension<AppBrandColors>(), isNotNull);
    });

    test('lightTheme should have correct typography scales', () {
      final theme = AppTheme.lightTheme;
      final textTheme = theme.textTheme;

      // Display styles
      expect(textTheme.displayLarge?.fontSize, 57);
      expect(textTheme.displayMedium?.fontSize, 45);
      expect(textTheme.displaySmall?.fontSize, 36);

      // Headline styles
      expect(textTheme.headlineLarge?.fontSize, 32);
      expect(textTheme.headlineMedium?.fontSize, 28);
      expect(textTheme.headlineSmall?.fontSize, 24);

      // Title styles
      expect(textTheme.titleLarge?.fontSize, 22);
      expect(textTheme.titleMedium?.fontSize, 16);
      expect(textTheme.titleSmall?.fontSize, 14);

      // Body styles
      expect(textTheme.bodyLarge?.fontSize, 16);
      expect(textTheme.bodyMedium?.fontSize, 14);
      expect(textTheme.bodySmall?.fontSize, 12);

      // Label styles
      expect(textTheme.labelLarge?.fontSize, 14);
      expect(textTheme.labelMedium?.fontSize, 12);
      expect(textTheme.labelSmall?.fontSize, 11);
    });

    test('lightTheme should have proper component theming', () {
      final theme = AppTheme.lightTheme;

      // AppBar
      expect(theme.appBarTheme.centerTitle, false);
      expect(theme.appBarTheme.elevation, 0);
      expect(theme.appBarTheme.scrolledUnderElevation, 1);

      // Card
      expect(theme.cardTheme.elevation, 0);
      expect(theme.cardTheme.clipBehavior, Clip.antiAlias);

      // SnackBar
      expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
    });

    test('button themes should have accessible minimum heights', () {
      final theme = AppTheme.lightTheme;

      final elevatedButtonStyle = theme.elevatedButtonTheme.style;
      expect(
        elevatedButtonStyle?.minimumSize?.resolve({}),
        const Size.fromHeight(50),
      );

      final filledButtonStyle = theme.filledButtonTheme.style;
      expect(
        filledButtonStyle?.minimumSize?.resolve({}),
        const Size.fromHeight(50),
      );

      final outlinedButtonStyle = theme.outlinedButtonTheme.style;
      expect(
        outlinedButtonStyle?.minimumSize?.resolve({}),
        const Size.fromHeight(48),
      );
    });

    test('input decoration should have proper styling', () {
      final theme = AppTheme.lightTheme;
      final inputDecoration = theme.inputDecorationTheme;

      expect(inputDecoration.filled, true);
      expect(
        inputDecoration.contentPadding,
        const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      );
    });
  });
}
