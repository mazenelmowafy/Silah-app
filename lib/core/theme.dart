import 'package:flutter/material.dart';

class AppColors {
  static const navy900 = Color(0xFF0A1630);
  static const navy700 = Color(0xFF14264D);
  static const steel = Color(0xFF5C7499);
  static const gold = Color(0xFFE3B55B);
  static const cream = Color(0xFFF4EAD0);
  static const mist = Color(0xFFE7ECF4);
  static const ok = Color(0xFF5FCB8A);
  static const bad = Color(0xFFFF8A80);
}

class AppTheme {
  static ThemeData dark() => _build(
        const ColorScheme.dark(
          primary: AppColors.gold,
          onPrimary: AppColors.navy900,
          secondary: AppColors.steel,
          onSecondary: Colors.white,
          surface: AppColors.navy700,
          onSurface: AppColors.cream,
          error: Color(0xFFFF8A80),
        ),
        AppColors.navy900,
      );

  static ThemeData light() => _build(
        const ColorScheme.light(
          primary: Color(0xFF9A6B12),
          onPrimary: Colors.white,
          secondary: AppColors.steel,
          onSecondary: Colors.white,
          surface: Colors.white,
          onSurface: AppColors.navy900,
          error: Color(0xFFB3261E),
        ),
        const Color(0xFFF7F1E1),
      );

  static ThemeData _build(ColorScheme cs, Color bg) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: bg,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: cs.onSurface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
            color: cs.onSurface, fontSize: 20, fontWeight: FontWeight.w700),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          minimumSize: const Size(64, 56),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cs.surface,
        indicatorColor: cs.primary.withOpacity(0.25),
      ),
    );
  }
}
