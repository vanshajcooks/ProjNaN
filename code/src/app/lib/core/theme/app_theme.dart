import 'package:flutter/material.dart';

class AppTheme {
  // Sleek Apple / Linear-grade Surface Hierarchy
  static const Color darkHero = Color(0xFF06070B);
  static const Color background = Color(0xFF08090E);
  static const Color surface = Color(0xFF11131C);
  static const Color surfaceSubtle = Color(0xFF171A26);
  static const Color surfaceElevated = Color(0xFF1E2233);
  static const Color surfaceHover = Color(0xFF252A3F);
  static const Color glassFill = Color(0x14FFFFFF);
  static const Color glassBorder = Color(0x16FFFFFF);

  // Subtle Hairline Dividers (avoid loud boxed outlines)
  static const Color borderSubtle = Color(0xFF1B1F30);
  static const Color border = Color(0xFF252B42);
  static const Color borderStrong = Color(0xFF394264);

  // Ink / Typography
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFA1ACBE);
  static const Color textMuted = Color(0xFF687387);
  static const Color textInverse = Color(0xFF07080C);

  // The 4 Telemetry Pillars
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberDark = Color(0xFFD97706);
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldDark = Color(0xFF059669);
  static const Color cobalt = Color(0xFF3B82F6);
  static const Color cobaltDark = Color(0xFF2563EB);
  static const Color pink = Color(0xFFF43F5E);
  static const Color pinkDark = Color(0xFFE11D48);
  static const Color violet = Color(0xFFA78BFA);

  // Compatibility Aliases used across existing feature screens
  static const Color primary = cobalt;
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color accent = pink;
  static const Color success = emerald;
  static const Color warning = amber;
  static const Color error = pink;

  // Award-grade Squircle & Pill Radii
  static const double radiusSm = 10.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 18.0;
  static const double radiusXl = 24.0;

  static const String displayFont = 'PlusJakartaSans';
  static const String monoFont = 'JetBrainsMono';

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: cobalt,
        secondary: pink,
        surface: surface,
        error: pink,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimary,
        onError: Colors.white,
      ),
      fontFamily: displayFont,
      splashFactory: InkSparkle.splashFactory,
      scrollbarTheme: ScrollbarThemeData(
        thickness: WidgetStateProperty.all(5),
        radius: const Radius.circular(99),
        thumbColor: WidgetStateProperty.all(Colors.white.withAlpha(42)),
        trackColor: WidgetStateProperty.all(Colors.transparent),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xCC090B11),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.45,
        ),
        iconTheme: IconThemeData(color: textPrimary, size: 20),
        shape: Border(bottom: BorderSide(color: Color(0x14FFFFFF), width: 0.7)),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: Color(0x14FFFFFF), width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF131622),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0x16FFFFFF), width: 0.9),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0x16FFFFFF), width: 0.9),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: cobalt, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: pink, width: 1),
        ),
        labelStyle: const TextStyle(color: textSecondary, fontSize: 13),
        hintStyle: const TextStyle(color: textMuted, fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: textPrimary,
          foregroundColor: textInverse,
          disabledBackgroundColor: surfaceElevated,
          disabledForegroundColor: textMuted,
          elevation: 0,
          minimumSize: const Size(84, 42),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: displayFont,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: Color(0x1CFFFFFF), width: 0.9),
          backgroundColor: const Color(0x0BFFFFFF),
          minimumSize: const Size(80, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: displayFont,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cobalt,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: displayFont,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0x12FFFFFF),
        thickness: 0.8,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: const Color(0x1AFFFFFF),
        elevation: 0,
        height: 62,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: displayFont,
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? textPrimary : textMuted,
            letterSpacing: -0.1,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? Colors.white : textMuted,
            size: 19,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0x0DFFFFFF),
        selectedColor: Colors.white,
        side: const BorderSide(color: Color(0x14FFFFFF), width: 0.8),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        labelStyle: const TextStyle(
          fontFamily: displayFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textSecondary,
        ),
      ),
    );
  }
}
