import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Core dark theme with glassmorphism aesthetics for VidyaSetu.
///
/// Design language: deep space darks, neon accents, frosted-glass surfaces.
class AppTheme {
  AppTheme._();

  // ─── Background Palette ──────────────────────────────────────────────
  static const Color backgroundPrimary = Color(0xFF0A0E21);
  static const Color backgroundSecondary = Color(0xFF1A1A2E);
  static const Color backgroundTertiary = Color(0xFF16213E);
  static const Color surfaceDark = Color(0xFF0F1328);
  static const Color surfaceLight = Color(0xFF1E2746);

  // ─── Neon Accent Palette ─────────────────────────────────────────────
  static const Color accentCyan = Color(0xFF00F5FF);
  static const Color accentPurple = Color(0xFFB429F9);
  static const Color accentMagenta = Color(0xFFFF2E63);
  static const Color accentGreen = Color(0xFF00FF88);
  static const Color accentGold = Color(0xFFFFD700);
  static const Color accentOrange = Color(0xFFFF6B35);

  // ─── Semantic Colors ─────────────────────────────────────────────────
  static const Color success = accentGreen;
  static const Color error = accentMagenta;
  static const Color warning = accentOrange;
  static const Color info = accentCyan;

  // ─── Glass Surface Colors ────────────────────────────────────────────
  static const Color glassFill = Color(0x1AFFFFFF); // 10 %
  static const Color glassBorder = Color(0x33FFFFFF); // 20 %
  static const Color glassHighlight = Color(0x0DFFFFFF); // 5 %

  // ─── Text Colors ─────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFF0F0F0);
  static const Color textSecondary = Color(0xFFB0B0C8);
  static const Color textTertiary = Color(0xFF6B6B8A);
  static const Color textDisabled = Color(0xFF404060);

  // ─── Gradients ───────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [accentCyan, accentPurple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient secondaryGradient = LinearGradient(
    colors: [accentPurple, accentMagenta],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [accentGreen, accentCyan],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [backgroundPrimary, backgroundSecondary, backgroundTertiary],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.5, 1.0],
  );

  static const RadialGradient glowCyan = RadialGradient(
    colors: [Color(0x3300F5FF), Color(0x0000F5FF)],
    radius: 0.8,
  );

  static const RadialGradient glowPurple = RadialGradient(
    colors: [Color(0x33B429F9), Color(0x00B429F9)],
    radius: 0.8,
  );

  // ─── Text Themes ─────────────────────────────────────────────────────

  /// Orbitron – futuristic headers.
  static TextStyle headerStyle({
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w700,
    Color color = textPrimary,
    double letterSpacing = 1.2,
  }) {
    return GoogleFonts.orbitron(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  /// Space Grotesk – clean body text.
  static TextStyle bodyStyle({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color color = textPrimary,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height ?? 1.5,
      letterSpacing: letterSpacing,
    );
  }

  static TextTheme get _textTheme {
    return TextTheme(
      displayLarge: headerStyle(fontSize: 32, fontWeight: FontWeight.w900),
      displayMedium: headerStyle(fontSize: 28, fontWeight: FontWeight.w800),
      displaySmall: headerStyle(fontSize: 24),
      headlineLarge: headerStyle(fontSize: 22, fontWeight: FontWeight.w600),
      headlineMedium: headerStyle(fontSize: 20, fontWeight: FontWeight.w600),
      headlineSmall: headerStyle(fontSize: 18, fontWeight: FontWeight.w600),
      titleLarge: bodyStyle(fontSize: 18, fontWeight: FontWeight.w600),
      titleMedium: bodyStyle(fontSize: 16, fontWeight: FontWeight.w600),
      titleSmall: bodyStyle(fontSize: 14, fontWeight: FontWeight.w600),
      bodyLarge: bodyStyle(fontSize: 16),
      bodyMedium: bodyStyle(fontSize: 14),
      bodySmall: bodyStyle(fontSize: 12, color: textSecondary),
      labelLarge: bodyStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
      ),
      labelMedium: bodyStyle(fontSize: 12, fontWeight: FontWeight.w500),
      labelSmall: bodyStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: textTertiary,
      ),
    );
  }

  // ─── ThemeData ───────────────────────────────────────────────────────

  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: backgroundPrimary,
      colorScheme: const ColorScheme.dark(
        primary: accentCyan,
        onPrimary: backgroundPrimary,
        secondary: accentPurple,
        onSecondary: textPrimary,
        tertiary: accentMagenta,
        surface: backgroundSecondary,
        onSurface: textPrimary,
        error: error,
        onError: textPrimary,
        outline: glassBorder,
      ),
      textTheme: _textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: headerStyle(fontSize: 18),
        iconTheme: const IconThemeData(color: accentCyan, size: 22),
      ),
      cardTheme: CardThemeData(
        color: glassFill,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: glassBorder, width: 0.5),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentCyan,
          foregroundColor: backgroundPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: bodyStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accentCyan,
          side: const BorderSide(color: accentCyan, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: bodyStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentCyan,
          textStyle: bodyStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glassFill,
        hintStyle: bodyStyle(color: textTertiary),
        labelStyle: bodyStyle(color: textSecondary),
        prefixIconColor: textTertiary,
        suffixIconColor: textTertiary,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: glassBorder, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accentCyan, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accentMagenta, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accentMagenta, width: 1.5),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: accentCyan,
        unselectedItemColor: textTertiary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: glassFill,
        side: const BorderSide(color: glassBorder, width: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        labelStyle: bodyStyle(fontSize: 12),
      ),
      dividerTheme: const DividerThemeData(
        color: glassBorder,
        thickness: 0.5,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: accentCyan,
        linearTrackColor: surfaceLight,
        circularTrackColor: surfaceLight,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceLight,
        contentTextStyle: bodyStyle(fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: backgroundSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: glassBorder, width: 0.5),
        ),
        titleTextStyle: headerStyle(fontSize: 20),
        contentTextStyle: bodyStyle(fontSize: 14, color: textSecondary),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: glassBorder, width: 0.5),
        ),
        textStyle: bodyStyle(fontSize: 12),
      ),
    );
  }

  // ─── Decoration Helpers ──────────────────────────────────────────────

  /// Background decoration for scaffold bodies.
  static BoxDecoration get scaffoldDecoration => const BoxDecoration(
        gradient: backgroundGradient,
      );

  /// Neon-glow box shadow for highlighted cards.
  static List<BoxShadow> neonGlow(Color color, {double blur = 20}) {
    return [
      BoxShadow(
        color: color.withAlpha(60),
        blurRadius: blur,
        spreadRadius: 2,
      ),
      BoxShadow(
        color: color.withAlpha(30),
        blurRadius: blur * 2,
        spreadRadius: 4,
      ),
    ];
  }

  /// Glass-style box decoration with optional border color.
  static BoxDecoration glassDecoration({
    double borderRadius = 16,
    Color borderColor = glassBorder,
    double borderWidth = 0.8,
    List<Color>? gradientColors,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: borderColor, width: borderWidth),
      gradient: LinearGradient(
        colors: gradientColors ??
            [
              Colors.white.withAlpha(18), // ~7 %
              Colors.white.withAlpha(8), // ~3 %
            ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
  }

  /// Gradient text shader for rich heading effects.
  static Shader textGradientShader(Rect bounds, {Gradient? gradient}) {
    return (gradient ?? primaryGradient).createShader(bounds);
  }
}

/// Extension that provides quick access to theme colors from [BuildContext].
extension ThemeContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => theme.colorScheme;
  TextTheme get textTheme => theme.textTheme;
}
