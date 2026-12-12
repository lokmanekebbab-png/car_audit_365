import 'package:caraudit/ui/widgets/carousel_transition.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';

/// Thèmes clair et sombre de CarAudit365, design « Radar » :
/// noir profond (ou blanc cassé), grille de points, jaune du logo lumineux,
/// titres en Space Grotesk et chiffres en JetBrains Mono.
class CaTheme {
  CaTheme._();

  static const Color yellow = kYellowColor;
  static const Color ink = Color(0xFF0A0A0A);
  static const Color warning = Color(0xFFFFB020);
  static const Color success = Color(0xFF22C55E);
  static const Color danger = kRedColor;

  static const String font = 'SpaceGrotesk';
  static const String monoFont = 'JetBrainsMono';
  static const List<String> fallback = ['NotoNaskhArabic'];

  /// Repli pour la police mono : arabe et chinois (polices de test incluses).
  static const List<String> monoFallback = [
    font,
    'NotoNaskhArabic',
    'ArFallback',
    'ZhFallback',
  ];

  /// Texte « instrument de mesure » (chiffres, VIN, étiquettes).
  static TextStyle mono({
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double letterSpacing = 0,
  }) => TextStyle(
    fontFamily: monoFont,
    fontFamilyFallback: monoFallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
  );

  static ThemeData light() => _build(
    brightness: Brightness.light,
    scaffold: const Color(0xFFF5F5F2),
    surface: Colors.white,
    surfaceAlt: const Color(0xFFF0F0EB),
    onSurface: ink,
    muted: const Color(0xFF6E6E69),
    outline: const Color(0xFFE3E3DD),
  );

  static ThemeData dark() => _build(
    brightness: Brightness.dark,
    scaffold: const Color(0xFF0A0A0A),
    surface: const Color(0xFF121212),
    surfaceAlt: const Color(0xFF1A1A1A),
    onSurface: const Color(0xFFEDEDED),
    muted: const Color(0xFF8C8C8C),
    outline: const Color(0xFF262626),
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
      pageTransitionsTheme: carouselPageTransitionsTheme,
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: font,
      fontFamilyFallback: fallback,
      scaffoldBackgroundColor: scaffold,
      canvasColor: surface,
      dividerColor: outline,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: font,
          fontFamilyFallback: fallback,
          color: onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        systemOverlayStyle:
            brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardTheme(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: outline),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: yellow,
        side: BorderSide(color: outline),
        labelStyle: TextStyle(
          fontFamily: font,
          fontFamilyFallback: fallback,
          color: onSurface,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.selected)
                    ? (brightness == Brightness.dark
                        ? yellow.withOpacity(.14)
                        : yellow)
                    : surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.selected)
                    ? (brightness == Brightness.dark ? yellow : ink)
                    : muted,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: outline)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: monoFont,
              fontFamilyFallback: monoFallback,
              fontWeight: FontWeight.w700,
              letterSpacing: .6,
            ),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? ink : muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? yellow : surfaceAlt,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? yellow : outline,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: yellow,
        linearTrackColor: outline,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scaffold,
        surfaceTintColor: Colors.transparent,
        indicatorColor: yellow.withOpacity(
          brightness == Brightness.dark ? .14 : 1,
        ),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color:
                s.contains(WidgetState.selected)
                    ? (brightness == Brightness.dark ? yellow : ink)
                    : muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: font,
            fontFamilyFallback: fallback,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color:
                s.contains(WidgetState.selected)
                    ? (brightness == Brightness.dark ? yellow : ink)
                    : muted,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted, letterSpacing: 0),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: muted.withOpacity(.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: yellow, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: yellow,
          foregroundColor: ink,
          elevation: 0,
          disabledBackgroundColor: yellow.withOpacity(.4),
          disabledForegroundColor: ink.withOpacity(.6),
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: font,
            fontFamilyFallback: fallback,
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(
            color:
                brightness == Brightness.dark
                    ? outline
                    : onSurface.withOpacity(.25),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: font,
            fontFamilyFallback: fallback,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      tabBarTheme: TabBarTheme(
        labelColor: brightness == Brightness.dark ? yellow : ink,
        unselectedLabelColor: muted,
        indicatorColor: yellow,
        dividerColor: outline,
        labelStyle: const TextStyle(
          fontFamily: font,
          fontFamilyFallback: fallback,
          fontWeight: FontWeight.w700,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: yellow,
        foregroundColor: ink,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: yellow,
          foregroundColor: ink,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: font,
            fontFamilyFallback: fallback,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brightness == Brightness.dark ? yellow : ink,
          textStyle: const TextStyle(
            fontFamily: font,
            fontFamilyFallback: fallback,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
          ),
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
