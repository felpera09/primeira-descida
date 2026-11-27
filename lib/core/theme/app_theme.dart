import 'package:flutter/material.dart';

abstract final class TaticsColors {
  static const night = Color(0xFF09090B);
  static const panel = Color(0xFF18181B);
  static const panelLift = Color(0xFF27272A);
  static const turf = Color(0xFF127A3A);
  static const gold = Color(0xFFFACC15);
  static const goldSoft = Color(0xFFFDE047);
  static const cream = Color(0xFFFAFAFA);
  static const mist = Color(0xFFA1A1AA);
  static const line = Color(0xFF3F3F46);
  static const route = Color(0xFFFFE14A);
  static const pass = Color(0xFFE11D48);
  static const manCoverage = Color(0xFF7DD3FC);
}

abstract final class AppTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: Colors.white,
      onPrimary: Color(0xFF09090B),
      secondary: TaticsColors.gold,
      onSecondary: Color(0xFF09090B),
      surface: TaticsColors.panel,
      onSurface: TaticsColors.cream,
      onSurfaceVariant: TaticsColors.mist,
      outline: TaticsColors.line,
      error: Color(0xFFF87171),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: TaticsColors.night,
      fontFamily: 'Segoe UI',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: TaticsColors.cream,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: TaticsColors.cream,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: TaticsColors.panel,
        indicatorColor: TaticsColors.panelLift,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? TaticsColors.cream : TaticsColors.mist,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? TaticsColors.cream : TaticsColors.mist,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: TaticsColors.panelLift,
        selectedColor: TaticsColors.gold.withValues(alpha: 0.16),
        labelStyle: const TextStyle(color: TaticsColors.cream),
        secondaryLabelStyle: const TextStyle(
          color: TaticsColors.gold,
          fontWeight: FontWeight.w700,
        ),
        side: WidgetStateBorderSide.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const BorderSide(color: TaticsColors.gold, width: 1.8);
          }
          return const BorderSide(color: TaticsColors.line);
        }),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      cardTheme: CardThemeData(
        color: TaticsColors.panel,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: TaticsColors.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF09090B),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: TaticsColors.cream,
          side: const BorderSide(color: TaticsColors.line),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: TaticsColors.cream),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: TaticsColors.panel,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: const TextStyle(
          color: TaticsColors.cream,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      dividerTheme: const DividerThemeData(color: TaticsColors.line),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TaticsColors.night,
        hintStyle: const TextStyle(color: TaticsColors.mist),
        labelStyle: const TextStyle(color: TaticsColors.mist),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: TaticsColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: TaticsColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white, width: 1.4),
        ),
      ),
    );
  }
}
