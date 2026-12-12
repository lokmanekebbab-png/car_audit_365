import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';

/// Identité « Nuit du Sahara » : bleu nuit profond, jaune du logo,
/// sable clair, motif d'étoile à 8 branches (khatam) et typographie
/// Readex Pro (arabe + latin).
class CaTheme {
  CaTheme._();

  static const Color yellow = kYellowColor;
  static const Color gold = Color(0xFFE8B04B);
  static const Color night = Color(0xFF0E1525);
  static const Color nightCard = Color(0xFF18213A);
  static const Color nightAlt = Color(0xFF222D4B);
  static const Color dusk = Color(0xFF1B2A52);
  static const Color sand = Color(0xFFF4F1EA);
  static const Color ink = night;
  static const Color warning = Color(0xFFF5A524);
  static const Color success = Color(0xFF1FA971);
  static const Color danger = Color(0xFFE5484D);

  static const double radius = 20;

  /// Dégradé des bandeaux (accueil, rapport, connexion).
  static const LinearGradient heroGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [dusk, night]);

  static ThemeData light() => _build(
        brightness: Brightness.light,
        scaffold: sand,
        surface: Colors.white,
        surfaceAlt: const Color(0xFFECE6D8),
        onSurface: night,
        muted: const Color(0xFF5E6A82),
        outline: const Color(0xFFE3DCCB),
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        scaffold: night,
        surface: nightCard,
        surfaceAlt: nightAlt,
        onSurface: sand,
        muted: const Color(0xFF9AA3B8),
        outline: const Color(0xFF2A3557),
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color scaffold,
    required Color surface,
    required Color surfaceAlt,
    required Color onSurface,
    required Color muted,
    required Color outline,
  }) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: yellow,
      onPrimary: ink,
      secondary: yellow,
      onSecondary: ink,
      error: danger,
      onError: Colors.white,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerHighest: surfaceAlt,
      surfaceContainerLow: surfaceAlt,
      onSurfaceVariant: muted,
      outline: outline,
      outlineVariant: outline,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'ReadexPro',
      scaffoldBackgroundColor: scaffold,
      canvasColor: surface,
      dividerColor: outline,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
            fontFamily: 'ReadexPro',
            color: onSurface,
            fontSize: 19,
            fontWeight: FontWeight.w600),
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardTheme(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: brightness == Brightness.dark
                ? BorderSide.none
                : BorderSide(color: outline)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: surface, surfaceTintColor: Colors.transparent),
      dialogTheme: DialogTheme(
          backgroundColor: surface, surfaceTintColor: Colors.transparent),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: yellow,
        iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(
            color: st.contains(WidgetState.selected) ? night : muted)),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
            fontFamily: 'ReadexPro',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: onSurface)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: outline)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: muted.withOpacity(.5))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: yellow, width: 2)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: yellow,
          foregroundColor: ink,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(
              fontFamily: 'ReadexPro', fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: onSurface.withOpacity(.35), width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(
              fontFamily: 'ReadexPro', fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brightness == Brightness.dark ? yellow : ink,
          textStyle: const TextStyle(
              fontFamily: 'ReadexPro',
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline),
        ),
      ),
    );
  }
}

extension CaThemeX on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get muted => Theme.of(this).colorScheme.onSurfaceVariant;
  Color get surfaceAlt => Theme.of(this).colorScheme.surfaceContainerHighest;
}
