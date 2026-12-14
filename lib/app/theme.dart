import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Semantic fintech brand colors exposed via [ThemeData.extensions].
@immutable
class AppBrandColors extends ThemeExtension<AppBrandColors> {
  final Color goldAccent;
  final Color goldSoft;
  final Color emeraldSuccess;
  final Color emeraldSoft;
  final Color tealAccent;
  final Color navyDeep;
  final Color cardBorder;
  final List<Color> bannerGradient;

  const AppBrandColors({
    required this.goldAccent,
    required this.goldSoft,
    required this.emeraldSuccess,
    required this.emeraldSoft,
    required this.tealAccent,
    required this.navyDeep,
    required this.cardBorder,
    required this.bannerGradient,
  });

  static const light = AppBrandColors(
    goldAccent: Color(0xFFD97706),
    goldSoft: Color(0xFFFEF3C7),
    emeraldSuccess: Color(0xFF059669),
    emeraldSoft: Color(0xFFD1FAE5),
    tealAccent: Color(0xFF0E7490),
    navyDeep: Color(0xFF071626),
    cardBorder: Color(0xFFDDE6F0),
    bannerGradient: [
      Color(0xFF071626),
      Color(0xFF0B2B48),
      Color(0xFF0C4A6E),
    ],
  );

  static const dark = AppBrandColors(
    goldAccent: Color(0xFFFBBF24),
    goldSoft: Color(0xFF3B2806),
    emeraldSuccess: Color(0xFF34D399),
    emeraldSoft: Color(0xFF064E3B),
    tealAccent: Color(0xFF22D3EE),
    navyDeep: Color(0xFF071626),
    cardBorder: Color(0xFF243447),
    bannerGradient: [
      Color(0xFF071626),
      Color(0xFF0D2F4F),
      Color(0xFF0F4C6E),
    ],
  );

  @override
  AppBrandColors copyWith({
    Color? goldAccent,
    Color? goldSoft,
    Color? emeraldSuccess,
    Color? emeraldSoft,
    Color? tealAccent,
    Color? navyDeep,
    Color? cardBorder,
    List<Color>? bannerGradient,
  }) {
    return AppBrandColors(
      goldAccent: goldAccent ?? this.goldAccent,
      goldSoft: goldSoft ?? this.goldSoft,
      emeraldSuccess: emeraldSuccess ?? this.emeraldSuccess,
      emeraldSoft: emeraldSoft ?? this.emeraldSoft,
      tealAccent: tealAccent ?? this.tealAccent,
      navyDeep: navyDeep ?? this.navyDeep,
      cardBorder: cardBorder ?? this.cardBorder,
      bannerGradient: bannerGradient ?? this.bannerGradient,
    );
  }

  @override
  AppBrandColors lerp(ThemeExtension<AppBrandColors>? other, double t) {
    if (other is! AppBrandColors) return this;
    return AppBrandColors(
      goldAccent: Color.lerp(goldAccent, other.goldAccent, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      emeraldSuccess: Color.lerp(emeraldSuccess, other.emeraldSuccess, t)!,
      emeraldSoft: Color.lerp(emeraldSoft, other.emeraldSoft, t)!,
      tealAccent: Color.lerp(tealAccent, other.tealAccent, t)!,
      navyDeep: Color.lerp(navyDeep, other.navyDeep, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      bannerGradient: [
        for (var i = 0; i < bannerGradient.length; i++)
          Color.lerp(bannerGradient[i], other.bannerGradient[i], t)!,
      ],
    );
  }
}

/// Convenience getter for [AppBrandColors] from any [BuildContext].
extension AppBrandColorsX on BuildContext {
  AppBrandColors get brandColors =>
      Theme.of(this).extension<AppBrandColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppBrandColors.dark
          : AppBrandColors.light);
}

/// Material Design 3 theme configuration for the InvestBridge app.
///
/// Provides light and dark theme configurations with a refined fintech color
/// palette, custom brand color extensions, typography scales, and motion
/// constants for consistent UI across all screens.
class AppTheme {
  AppTheme._();

  // Animation durations following Material Design motion guidelines (200-400ms range)
  static const Duration normalAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 300);
  static const Duration slowAnimation = Duration(milliseconds: 400);

  // Animation curves using Material motion principles
  static const Curve standardCurve = Curves.easeInOutCubicEmphasized;
  static const Curve accelerateCurve = Curves.easeInCubic;
  static const Curve decelerateCurve = Curves.easeOutCubic;
  static const Curve emphasizedCurve = Curves.easeOutQuart;

  // Core palette definitions
  static const Color _primaryLight = Color(0xFF006494);
  static const Color _secondaryLight = Color(0xFF4A5F71);
  static const Color _tertiaryLight = Color(0xFF5D5B7D);
  static const Color _errorLight = Color(0xFFBA1A1A);
  static const Color _surfaceLight = Color(0xFFFFFFFF);
  static const Color _onSurfaceLight = Color(0xFF0F172A);

  static const Color _primaryDark = Color(0xFF8FCEFF);
  static const Color _secondaryDark = Color(0xFFB7C9DA);
  static const Color _tertiaryDark = Color(0xFFD1BEE0);
  static const Color _errorDark = Color(0xFFFFB4AB);
  static const Color _surfaceDark = Color(0xFF111B27);
  static const Color _onSurfaceDark = Color(0xFFE6EDF5);

  static const TextTheme _textTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 57,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.25,
      height: 64 / 57,
    ),
    displayMedium: TextStyle(
      fontSize: 45,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      height: 52 / 45,
    ),
    displaySmall: TextStyle(
      fontSize: 36,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      height: 44 / 36,
    ),
    headlineLarge: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      height: 40 / 32,
    ),
    headlineMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.25,
      height: 36 / 28,
    ),
    headlineSmall: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.15,
      height: 32 / 24,
    ),
    titleLarge: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 28 / 22,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      height: 24 / 16,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      height: 20 / 14,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.25,
      height: 24 / 16,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.2,
      height: 20 / 14,
    ),
    bodySmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.3,
      height: 16 / 12,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      height: 20 / 14,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.4,
      height: 16 / 12,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.4,
      height: 16 / 11,
    ),
  );

  /// Light theme configuration
  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: _primaryLight,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFFD2EAFF),
        onPrimaryContainer: Color(0xFF001E30),
        secondary: _secondaryLight,
        onSecondary: Colors.white,
        secondaryContainer: Color(0xFFDCEAF7),
        onSecondaryContainer: Color(0xFF061E2B),
        tertiary: _tertiaryLight,
        onTertiary: Colors.white,
        tertiaryContainer: Color(0xFFE9DDFF),
        onTertiaryContainer: Color(0xFF1A1736),
        error: _errorLight,
        onError: Colors.white,
        errorContainer: Color(0xFFFFDAD6),
        onErrorContainer: Color(0xFF410002),
        surface: _surfaceLight,
        onSurface: _onSurfaceLight,
        surfaceContainerHighest: Color(0xFFEAF0F6),
        onSurfaceVariant: Color(0xFF475569),
        outline: Color(0xFF94A3B8),
        outlineVariant: Color(0xFFCBD5E1),
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: Color(0xFF1E293B),
        onInverseSurface: Color(0xFFF1F5F9),
        inversePrimary: Color(0xFF8FCEFF),
      ),
      textTheme: _textTheme,
    );
    return _polish(base, isDark: false);
  }

  /// Dark theme configuration
  static ThemeData get darkTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: _primaryDark,
        onPrimary: Color(0xFF003351),
        primaryContainer: Color(0xFF00466D),
        onPrimaryContainer: Color(0xFFD2EAFF),
        secondary: _secondaryDark,
        onSecondary: Color(0xFF1E3240),
        secondaryContainer: Color(0xFF22394B),
        onSecondaryContainer: Color(0xFFDCEAF7),
        tertiary: _tertiaryDark,
        onTertiary: Color(0xFF302D4D),
        tertiaryContainer: Color(0xFF464364),
        onTertiaryContainer: Color(0xFFE9DDFF),
        error: _errorDark,
        onError: Color(0xFF690005),
        errorContainer: Color(0xFF93000A),
        onErrorContainer: Color(0xFFFFDAD6),
        surface: _surfaceDark,
        onSurface: _onSurfaceDark,
        surfaceContainerHighest: Color(0xFF1A2836),
        onSurfaceVariant: Color(0xFFA9B9CA),
        outline: Color(0xFF64748B),
        outlineVariant: Color(0xFF28384A),
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: Color(0xFFE6EDF5),
        onInverseSurface: Color(0xFF0F172A),
        inversePrimary: Color(0xFF006494),
      ),
      textTheme: _textTheme,
    );
    return _polish(base, isDark: true);
  }

  static ThemeData _polish(ThemeData base, {required bool isDark}) {
    final scheme = base.colorScheme;
    final brand = isDark ? AppBrandColors.dark : AppBrandColors.light;
    final border = brand.cardBorder;
    final canvas = isDark ? const Color(0xFF0A111A) : const Color(0xFFF4F7FB);
    final radius = BorderRadius.circular(14);

    OutlineInputBorder outline(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return base.copyWith(
      scaffoldBackgroundColor: canvas,
      extensions: [brand],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: border),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, 40),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: outline(border),
        enabledBorder: outline(border),
        focusedBorder: outline(scheme.primary, 1.8),
        errorBorder: outline(scheme.error, 1.2),
        focusedErrorBorder: outline(scheme.error, 1.8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 74,
        elevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(size: 24, color: scheme.onPrimaryContainer);
          }
          return IconThemeData(size: 24, color: scheme.onSurfaceVariant);
        }),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: scheme.surface,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: border.withValues(alpha: 0.7)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primaryContainer.withValues(alpha: 0.35),
      ),
      dividerTheme: DividerThemeData(color: border, space: 1, thickness: 1),
    );
  }
}
