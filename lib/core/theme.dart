/// Jetons de design partagés : fond pêche, cartes blanches, accent corail.
library;

import 'package:flutter/material.dart';

abstract final class Palette {
  /// Texte principal, et fond des éléments sélectionnés.
  static const ink = Color(0xFF2A1420);

  /// Texte secondaire : lisible sur blanc comme sur pêche.
  static const muted = Color(0xFF6B555C);

  static const accent = Color(0xFFE9482B);
  static const cardio = Color(0xFF7C5CDB);
  static const danger = Color(0xFFB42318);
  static const success = Color(0xFF0E9F6E);
  static const line = Color(0xFFF3E4DB);
  static const field = Color(0xFFFFF3EB);
  static const outline = Color(0xFFC9B4AC);

  // Macronutriments
  static const protein = accent;
  static const carbs = Color(0xFFFFB02E);
  static const fat = Color(0xFF7C5CDB);

  static const backgroundTop = Color(0xFFFFD7B8);
  static const backgroundMiddle = Color(0xFFFFE9DC);
  static const backgroundBottom = Color(0xFFFFF7F1);

  /// Assombrit une couleur d'état pour l'écrire en texte sur fond clair :
  /// le vert et l'ambre du corps y seraient illisibles tels quels.
  static Color readable(Color color) {
    var hsl = HSLColor.fromColor(color);
    while (hsl.lightness > 0.05 && hsl.toColor().computeLuminance() > 0.17) {
      hsl = hsl.withLightness(hsl.lightness - 0.02);
    }
    return hsl.toColor();
  }
}

abstract final class Insets {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double cardRadius = 28;
}

const _family = 'Bricolage';

ThemeData buildTheme() {
  const scheme = ColorScheme.light(
    primary: Palette.accent,
    onPrimary: Colors.white,
    secondary: Palette.ink,
    onSecondary: Colors.white,
    surface: Colors.white,
    onSurface: Palette.ink,
    onSurfaceVariant: Palette.muted,
    outline: Palette.outline,
    outlineVariant: Palette.line,
  );

  TextStyle style(double size, FontWeight weight,
          {Color color = Palette.ink, double height = 1.35, double spacing = 0}) =>
      TextStyle(
        fontFamily: _family,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: spacing,
      );

  final text = TextTheme(
    displayLarge: style(58, FontWeight.w800, height: 0.95, spacing: -2.4),
    headlineLarge: style(38, FontWeight.w800, height: 1.05, spacing: -1.3),
    headlineSmall: style(34, FontWeight.w800, height: 1.08, spacing: -1),
    titleLarge: style(26, FontWeight.w800, height: 1.15, spacing: -0.6),
    titleMedium: style(18, FontWeight.w700),
    titleSmall: style(20, FontWeight.w700, height: 1.2, spacing: -0.3),
    bodyLarge: style(16, FontWeight.w400),
    bodyMedium: style(15.5, FontWeight.w400),
    bodySmall: style(14, FontWeight.w400, color: Palette.muted),
    labelLarge: style(16, FontWeight.w700),
    labelMedium: style(15.5, FontWeight.w600),
    labelSmall: style(13, FontWeight.w400, color: Palette.muted),
  );

  OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: 1.5),
      );

  return ThemeData(
    useMaterial3: true,
    fontFamily: _family,
    colorScheme: scheme,
    textTheme: text,
    canvasColor: Colors.white,
    scaffoldBackgroundColor: Palette.backgroundBottom,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: Palette.ink,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Insets.cardRadius),
      ),
      margin: EdgeInsets.zero,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Palette.field,
      selectedColor: Palette.ink,
      checkmarkColor: Colors.white,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      labelStyle: text.labelMedium?.copyWith(
        fontSize: 14.5,
        color: WidgetStateColor.resolveWith((s) =>
            s.contains(WidgetState.selected) ? Colors.white : Palette.ink),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Palette.ink,
      height: 70,
      labelTextStyle: WidgetStatePropertyAll(
          text.labelSmall?.copyWith(color: Palette.ink, fontWeight: FontWeight.w600)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? Colors.white : Palette.muted)),
    ),
    dividerTheme: const DividerThemeData(color: Palette.line, thickness: 1),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: Palette.outline,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Palette.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
      actionTextColor: Palette.backgroundTop,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: const StadiumBorder(),
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.ink,
        backgroundColor: Palette.field,
        side: BorderSide.none,
        minimumSize: const Size(48, 46),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: const StadiumBorder(),
        textStyle: text.labelMedium,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(BorderSide.none),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
        textStyle: WidgetStatePropertyAll(text.labelMedium),
        backgroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? Palette.ink : Palette.field),
        foregroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? Colors.white : Palette.ink),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? Palette.accent : Palette.outline),
    ),
    sliderTheme: const SliderThemeData(
      trackHeight: 7,
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      inactiveTrackColor: Palette.line,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Palette.field,
      suffixStyle: text.labelSmall,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: border(Colors.transparent),
      enabledBorder: border(Colors.transparent),
      focusedBorder: border(Palette.accent),
    ),
  );
}

/// Dégradé de fond appliqué derrière les écrans principaux.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, 0.32, 0.72],
            colors: [
              Palette.backgroundTop,
              Palette.backgroundMiddle,
              Palette.backgroundBottom,
            ],
          ),
        ),
        child: child,
      );
}
