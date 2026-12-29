import 'package:flutter/material.dart';

/// Identité visuelle Flutter Go — palette, typographie, thème.
///
/// La palette est la source unique de l'interface : elle reprend exactement
/// celle du dossier `brand/` (voir brand/GUIDELINES.md). Toute couleur
/// utilisée dans l'application doit venir d'ici.
class Brand {
  Brand._();

  /// Version affichée dans « À propos ». Synchronisée avec pubspec.yaml
  /// (vérifié par scripts/build_gui_windows.ps1 et la CI).
  static const appVersion = '0.11.0';

  // --- Palette de marque ---
  static const navy = Color(0xFF102040);
  static const navyDeep = Color(0xFF0A1428);
  static const navySoft = Color(0xFF1B2E58);
  static const amber = Color(0xFFFFB020);
  static const amberDeep = Color(0xFFE09A00);
  static const amberSoft = Color(0xFFFFF3DC);

  // --- Couleurs d'état (jamais décoratives) ---
  static const ok = Color(0xFF1E9E57);
  static const okSoft = Color(0xFFE4F6EC);
  static const warn = Color(0xFFC98A00);
  static const warnSoft = Color(0xFFFFF4DE);
  static const bad = Color(0xFFD64545);
  static const badSoft = Color(0xFFFDEBEB);

  // --- Surfaces et texte ---
  /// Police d'interface. Déclarée explicitement dans chaque style du thème :
  /// un style fourni par un thème de bouton n'hérite pas du `fontFamily`
  /// global, ce qui ferait retomber le rendu sur une police de substitution.
  static const fontFamily = 'Segoe UI';
  static const monoFamily = 'Consolas';

  static const paper = Color(0xFFF4F6FB);
  static const surface = Color(0xFFFFFFFF);
  static const line = Color(0xFFE1E6F1);
  static const ink = Color(0xFF16203A);
  static const inkSoft = Color(0xFF5A6480);
  static const inkFaint = Color(0xFF8B93A8);
  static const rail = Color(0xFF0B1730);
  static const railText = Color(0xFFA8B4D0);

  /// Palette du thème Material.
  static const ColorScheme scheme = ColorScheme.light(
    primary: navy,
    onPrimary: Colors.white,
    secondary: amber,
    onSecondary: navy,
    surface: surface,
    onSurface: ink,
    error: bad,
    outline: line,
  );

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: paper,
      // Segoe UI est fournie par Windows ; les autres plateformes retombent
      // proprement sur leur police système.
      fontFamily: fontFamily,
      visualDensity: VisualDensity.standard,
    );

    const label = TextStyle(
        fontFamily: fontFamily, fontSize: 13, fontWeight: FontWeight.w600);
    const body = TextStyle(
        fontFamily: fontFamily, fontSize: 13.5, height: 1.45, color: ink);

    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: navy),
      dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 24),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF2F4FA),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: navy, width: 1.6),
        ),
        labelStyle: const TextStyle(fontFamily: fontFamily, color: inkSoft, fontSize: 13),
        hintStyle: const TextStyle(fontFamily: fontFamily, color: inkFaint, fontSize: 13),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: rail,
        selectedIconTheme: IconThemeData(color: amber, size: 23),
        unselectedIconTheme: IconThemeData(color: railText, size: 21),
        selectedLabelTextStyle: TextStyle(
            fontFamily: fontFamily,
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 12.5),
        unselectedLabelTextStyle:
            TextStyle(fontFamily: fontFamily, color: railText, fontSize: 12.5),
        useIndicator: true,
        indicatorColor: Color(0x26FFB020),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(9)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFD9DEEB),
          disabledForegroundColor: const Color(0xFF8B93A8),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: label,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: navy,
          side: const BorderSide(color: Color(0xFFC9D1E3)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          textStyle: label,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: navy,
          textStyle: label,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? navy : const Color(0xFFCBD3E4),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: const Color(0xFFF2F4FA),
        selectedColor: amberSoft,
        side: const BorderSide(color: line),
        labelStyle: body,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: navyDeep,
        contentTextStyle: TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
      ),
      tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 400)),
    );
  }
}

/// Couleurs associées au niveau d'un message de console.
class LogStyle {
  LogStyle._();

  static Color of(LogLevelLike level) => switch (level) {
        LogLevelLike.command => Brand.amber,
        LogLevelLike.success => const Color(0xFF57D999),
        LogLevelLike.warn => const Color(0xFFFFC94D),
        LogLevelLike.error => const Color(0xFFFF8A8A),
        LogLevelLike.info => const Color(0xFFC6CEE6),
      };

  static String prefixOf(LogLevelLike level) => switch (level) {
        LogLevelLike.command => '\$',
        LogLevelLike.success => '✓',
        LogLevelLike.warn => '!',
        LogLevelLike.error => '×',
        LogLevelLike.info => '·',
      };
}

/// Sous-ensemble de niveaux exposé à la couche thème (évite un import croisé).
enum LogLevelLike { info, warn, error, success, command }
