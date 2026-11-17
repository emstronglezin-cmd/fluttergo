import 'package:flutter/material.dart';

/// Flutter Go brand palette (aligned with the public site + docs).
class Brand {
  Brand._();

  /// Version affichée dans « À propos » — synchronisée avec pubspec.yaml (CI).
  static const appVersion = '0.10.0';

  static const navy = Color(0xFF102040);
  static const navyDeep = Color(0xFF0A1428);
  static const navySoft = Color(0xFF1A2C52);
  static const amber = Color(0xFFFFB020);
  static const amberDeep = Color(0xFFE09A00);
  static const ok = Color(0xFF3DDC84);
  static const warn = Color(0xFFFFC94D);
  static const bad = Color(0xFFFF6B6B);
  static const paper = Color(0xFFF5F7FC);
  static const ink = Color(0xFF16203A);

  static ThemeData light() {
    final base = ColorScheme.fromSeed(
      seedColor: navy,
      brightness: Brightness.light,
      primary: navy,
      secondary: amber,
      surface: const Color(0xFFFFFFFF),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: base,
      scaffoldBackgroundColor: paper,
      fontFamily: 'Segoe UI',
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE2E7F2)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF0F2F8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        isDense: true,
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: navy,
        selectedIconTheme: IconThemeData(color: amber, size: 24),
        unselectedIconTheme: IconThemeData(color: Color(0xFFA8B4D0), size: 22),
        selectedLabelTextStyle: TextStyle(color: amber, fontWeight: FontWeight.w700, fontSize: 12),
        unselectedLabelTextStyle: TextStyle(color: Color(0xFFA8B4D0), fontSize: 12),
        useIndicator: true,
        indicatorColor: Color(0x33FFB020),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  static ThemeData dark() => ThemeData(useMaterial3: true, brightness: Brightness.dark);
}
