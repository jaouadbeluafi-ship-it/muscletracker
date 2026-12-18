/// Jetons de design partagés. Les valeurs sont celles de `DesignSystem.swift`,
/// pour que les deux applications se ressemblent au pixel près.
library;

import 'package:flutter/material.dart';

abstract final class Palette {
  static const accent = Color(0xFF4F99FF);
  static const backgroundTop = Color(0xFF0D0F17);
  static const backgroundBottom = Color(0xFF05050A);
  static const cardLight = Color(0x14FFFFFF);
  static const cardBorder = Color(0x14FFFFFF);
}

abstract final class Insets {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double cardRadius = 20;
}

ThemeData buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.accent,
    brightness: brightness,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: isDark ? Palette.backgroundTop : const Color(0xFFF4F6FA),
    appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
    cardTheme: CardThemeData(
      elevation: 0,
      color: isDark ? Palette.cardLight : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Insets.cardRadius),
        side: BorderSide(color: scheme.onSurface.withOpacity(isDark ? 0.08 : 0.05)),
      ),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
  );
}

/// Dégradé de fond appliqué derrière les écrans principaux.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Palette.backgroundTop, Palette.backgroundBottom]
              : const [Color(0xFFF5F7FB), Color(0xFFE6EAF2)],
        ),
      ),
      child: child,
    );
  }
}
