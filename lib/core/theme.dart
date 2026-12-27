/// Jetons de design partagés : studio clair, cartes blanches, encre bleu nuit.
library;

import 'package:flutter/material.dart';

abstract final class Palette {
  /// Texte principal, boutons et éléments sélectionnés. L'interface reste
  /// neutre : la couleur vive est réservée à l'état des muscles.
  static const ink = Color(0xFF18222F);

  /// Texte secondaire : lisible sur blanc comme sur le fond.
  static const muted = Color(0xFF46556A);

  static const accent = ink;
  static const danger = Color(0xFFB42318);
  static const success = Color(0xFF138A5E);
  static const line = Color(0xFFDDE4ED);
  static const field = Color(0xFFEAEFF5);
  static const outline = Color(0xFF93A1B3);

  /// Volume de travail, dans l'écran Équilibre.
  static const volume = Color(0xFF1254B2);
  static const volumeNone = Color(0xFFE2E9F2);

  // Macronutriments
  static const protein = Color(0xFFE8536B);
  static const carbs = Color(0xFFF4AE3D);
  static const fat = Color(0xFF4B84E0);

  static const backgroundLight = Color(0xFFFCFDFE);
  static const background = Color(0xFFE3E9F1);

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
  static const double cardRadius = 26;
}

const _family = 'Onest';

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
    displayLarge: style(46, FontWeight.w800, height: 1, spacing: -1.6),
    headlineLarge: style(29, FontWeight.w700, height: 1.12, spacing: -0.7),
    headlineSmall: style(25, FontWeight.w700, height: 1.15, spacing: -0.5),
    titleLarge: style(24, FontWeight.w700, height: 1.15, spacing: -0.5),
    titleMedium: style(17, FontWeight.w700),
    titleSmall: style(18, FontWeight.w700, height: 1.25, spacing: -0.2),
    bodyLarge: style(16, FontWeight.w400),
    bodyMedium: style(15, FontWeight.w400),
    bodySmall: style(14, FontWeight.w400, color: Palette.muted),
    labelLarge: style(16, FontWeight.w700),
    labelMedium: style(15, FontWeight.w600),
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
    scaffoldBackgroundColor: Palette.background,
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
      actionTextColor: const Color(0xFF8FE3C0),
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
          gradient: RadialGradient(
            center: Alignment(0, -0.15),
            radius: 1.05,
            colors: [Palette.backgroundLight, Palette.background],
          ),
        ),
        child: child,
      );
}

/// Marges des pages qui défilent : le contenu passe sous la barre d'onglets
/// flottante, mais la dernière ligne reste lisible au-dessus d'elle.
EdgeInsets pagePadding(BuildContext context) => EdgeInsets.fromLTRB(
    18, Insets.md, 18, MediaQuery.paddingOf(context).bottom + Insets.lg);
