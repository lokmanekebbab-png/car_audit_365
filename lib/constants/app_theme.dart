import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';

/// Thèmes clair et sombre de CarAudit365 (jaune du logo + noir).
class CaTheme {
  CaTheme._();

  static const Color yellow = kYellowColor;
  static const Color ink = Color(0xFF111111);
  static const Color warning = Color(0xFFF5B400);
  static const Color success = Color(0xFF16A34A);
  static const Color danger = kRedColor;

  static ThemeData light() => _build(
        brightness: Brightness.light,
        scaffold: const Color(0xFFF3F4F6),
        surface: Colors.white,
        surfaceAlt: const Color(0xFFF7F8FA),
        onSurface: ink,
        muted: const Color(0xFF6B7280),
        outline: const Color(0xFFE2E4EA),
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        scaffold: const Color(0xFF0F1014),
        surface: const Color(0xFF1A1C23),
        surfaceAlt: const Color(0xFF23262F),
        onSurface: const Color(0xFFF2F3F5),
        muted: const Color(0xFF9CA3AF),
        outline: const Color(0xFF30333D),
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
      fontFamily: 'Roboto',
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
            fontFamily: 'Roboto',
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
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: outline)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: surface, surfaceTintColor: Colors.transparent),
      dialogTheme: DialogTheme(
          backgroundColor: surface, surfaceTintColor: Colors.transparent),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: yellow.withOpacity(.35),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
            fontFamily: 'Roboto',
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
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: outline)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: muted.withOpacity(.5))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: yellow, width: 2)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: yellow,
          foregroundColor: ink,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
              fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: onSurface.withOpacity(.8)),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
              fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brightness == Brightness.dark ? yellow : ink,
          textStyle: const TextStyle(
              fontFamily: 'Roboto',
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
