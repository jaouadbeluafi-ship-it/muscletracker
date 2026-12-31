/// États, palette continue, seuils et statut d'un muscle.
/// Port de `RecoveryModels.swift`.
library;

import 'dart:ui' show Color;

import '../core/language.dart';
import 'muscle_group.dart';

// ---------------------------------------------------------------------------
// État
// ---------------------------------------------------------------------------

/// Quatre états jalonnent le cycle d'un muscle. Ils servent aux libellés et aux
/// filtres ; la couleur affichée, elle, est continue (voir [RecoveryPalette]).
enum RecoveryState {
  fatigued(
    'Repos',
    'Muscle sollicité récemment. Laissez-le récupérer.',
    'Rest',
    'You worked this muscle recently. Give it time to recover.',
  ),
  recovering(
    'En récupération',
    'Récupération en cours. Entraînement possible, mais déconseillé.',
    'Recovering',
    'Still recovering. You can train it, but it’s better to wait.',
  ),
  ready(
    'Récupéré',
    'Muscle totalement récupéré. Vous pouvez l\'entraîner.',
    'Recovered',
    'Fully recovered and ready to train.',
  ),
  neglected(
    'Délaissé',
    'Aucune sollicitation depuis longtemps. Le désentraînement s\'amorce : à reprogrammer en priorité.',
    'Overdue',
    'It’s been a while. You’re starting to lose progress here, so train it soon.',
  );

  const RecoveryState(
      this._french, this._frenchAdvice, this._english, this._englishAdvice);
  final String _french, _frenchAdvice, _english, _englishAdvice;
  String get title => tr(_french, _english);
  String get advice => tr(_frenchAdvice, _englishAdvice);

  /// Couleur représentative, pour les légendes et les pastilles.
  Color get color => switch (this) {
        RecoveryState.fatigued => RecoveryPalette.color(progress: 0.05, neglect: 0),
        RecoveryState.recovering => RecoveryPalette.color(progress: 0.55, neglect: 0),
        RecoveryState.ready => RecoveryPalette.color(progress: 1, neglect: 0),
        RecoveryState.neglected => RecoveryPalette.color(progress: 1, neglect: 1),
      };
}

// ---------------------------------------------------------------------------
// Palette continue
// ---------------------------------------------------------------------------

class _Stop {
  const _Stop(this.at, this.r, this.g, this.b);
  final double at;
  final int r, g, b;
}

/// Rampe de couleur continue traduisant l'avancement de la récupération,
/// puis le désentraînement.
///
///     0 %  ────────── 100 %  ──────────  délaissé
///     rouge → orange → vert  → turquoise → bleu
///
/// Deux nuances proches se distinguent mal à l'œil : la couleur donne l'ordre
/// de grandeur, le pourcentage exact reste affiché dans la fiche du muscle.
abstract final class RecoveryPalette {
  static const List<_Stop> _recovery = [
    _Stop(0.00, 240, 38, 88), // rouge framboise
    _Stop(0.18, 255, 66, 98), // rouge
    _Stop(0.38, 255, 128, 60), // orange
    _Stop(0.58, 255, 178, 56), // ambre
    _Stop(0.76, 236, 212, 72), // jaune
    _Stop(0.90, 110, 208, 110), // vert clair
    _Stop(1.00, 25, 201, 139), // vert
  ];

  static const List<_Stop> _neglect = [
    _Stop(0.00, 25, 201, 139), // vert
    _Stop(0.35, 24, 192, 178), // turquoise
    _Stop(0.70, 42, 160, 235), // bleu clair
    _Stop(1.00, 61, 123, 255), // bleu franc
  ];

  /// Variante pour daltoniens, activée dans les réglages. La clarté y change
  /// autant que la teinte : rouge sombre, orange, bleu clair, bleu nuit.
  ///
  /// Pas de vert ni de turquoise : ils paraissent gris à un daltonien, et un
  /// muscle prêt se confondait alors avec le corps non coloré.
  static bool colorBlindSafe = false;

  static const List<_Stop> _safeRecovery = [
    _Stop(0.00, 140, 12, 60), // rouge sombre
    _Stop(0.18, 158, 22, 56),
    _Stop(0.50, 232, 120, 20), // orange
    _Stop(0.80, 246, 176, 60), // ambre
    // Passage net : entre l'ambre et le bleu, un dégradé passerait par le gris.
    _Stop(0.985, 250, 198, 84),
    _Stop(1.00, 75, 185, 250), // bleu clair
  ];

  static const List<_Stop> _safeNeglect = [
    _Stop(0.00, 75, 185, 250),
    _Stop(1.00, 30, 50, 170), // bleu nuit
  ];

  static Color _interpolate(List<_Stop> stops, double value) {
    final v = value.clamp(0.0, 1.0);

    var upper = stops.indexWhere((s) => s.at >= v);
    if (upper < 0) upper = stops.length - 1;
    if (upper == 0) {
      final s = stops.first;
      return Color.fromARGB(255, s.r, s.g, s.b);
    }

    final lower = stops[upper - 1];
    final high = stops[upper];
    final span = high.at - lower.at;
    final t = span > 0 ? (v - lower.at) / span : 0.0;

    int mix(int a, int b) => (a + (b - a) * t).round();
    return Color.fromARGB(255, mix(lower.r, high.r), mix(lower.g, high.g), mix(lower.b, high.b));
  }

  /// Couleur d'un muscle. [neglect] prend le pas dès qu'il dépasse zéro,
  /// puisqu'un muscle délaissé est par construction déjà récupéré.
  static Color color({required double progress, required double neglect}) =>
      neglect > 0
          ? _interpolate(colorBlindSafe ? _safeNeglect : _neglect, neglect)
          : _interpolate(colorBlindSafe ? _safeRecovery : _recovery, progress);

  static Color forStatus(MuscleStatus status) =>
      color(progress: status.progress, neglect: status.neglect);

  /// Couleurs de la légende affichée sous le corps.
  ///
  /// La phase de récupération occupe les 70 premiers pour cent de la barre,
  /// le désentraînement les 30 derniers : le vert tombe donc à 0,70 et non au
  /// milieu. Les arrêts sont explicites pour que l'étiquette « Récupéré »
  /// puisse être placée exactement à cet endroit.
  static const double greenLocation = 0.70;

  static List<Color> get legendColors => [
        for (var i = 0; i <= 10; i++) color(progress: i / 10, neglect: 0),
        for (var i = 1; i <= 4; i++) color(progress: 1, neglect: i / 4),
      ];

  static List<double> get legendStops => [
        for (var i = 0; i <= 10; i++) i / 10 * greenLocation,
        for (var i = 1; i <= 4; i++) greenLocation + i / 4 * (1 - greenLocation),
      ];
}

// ---------------------------------------------------------------------------
// Seuils
// ---------------------------------------------------------------------------

class RecoveryThresholds {
  const RecoveryThresholds({
    required this.fatiguedHours,
    required this.readyHours,
    required this.neglectHours,
    required this.fullNeglectHours,
  });

  /// Durée sous laquelle le muscle est rouge.
  final double fatiguedHours;

  /// Durée au-delà de laquelle le muscle est vert.
  final double readyHours;

  /// Durée au-delà de laquelle le désentraînement s'amorce (bleu).
  final double neglectHours;

  /// Durée au-delà de laquelle le bleu est saturé.
  final double fullNeglectHours;

  /// Repères issus de la littérature sur le désentraînement : la force est
  /// globalement préservée deux à trois semaines sans stimulus, puis décline
  /// nettement au-delà de trois à quatre semaines.
  static const RecoveryThresholds initial = RecoveryThresholds(
    fatiguedHours: 24,
    readyHours: 72,
    neglectHours: 14 * 24,
    fullNeglectHours: 28 * 24,
  );

  /// Garantit un ordre strictement croissant quelles que soient les saisies.
  RecoveryThresholds get normalized {
    final ready = readyHours < fatiguedHours + 1 ? fatiguedHours + 1 : readyHours;
    final neglect = neglectHours < ready + 24 ? ready + 24 : neglectHours;
    return RecoveryThresholds(
      fatiguedHours: fatiguedHours > ready - 1 ? ready - 1 : fatiguedHours,
      readyHours: ready,
      neglectHours: neglect,
      fullNeglectHours: fullNeglectHours < neglect + 24 ? neglect + 24 : fullNeglectHours,
    );
  }

  /// Applique un coefficient global (profil, poste de travail) aux seuils de
  /// récupération. Les seuils de désentraînement relèvent de la physiologie de
  /// l'adaptation et non de la fatigue : ils ne sont volontairement pas pondérés.
  RecoveryThresholds scaledBy(double factor) => RecoveryThresholds(
        fatiguedHours: fatiguedHours * factor,
        readyHours: readyHours * factor,
        neglectHours: neglectHours,
        fullNeglectHours: fullNeglectHours,
      );
}

// ---------------------------------------------------------------------------
// Statut
// ---------------------------------------------------------------------------

/// Photographie de l'état d'un muscle à un instant donné.
class MuscleStatus {
  const MuscleStatus({
    required this.muscle,
    required this.state,
    required this.lastTrained,
    required this.hoursSince,
    required this.progress,
    required this.neglect,
    required this.readyDate,
  });

  final MuscleGroup muscle;
  final RecoveryState state;

  /// Dernière séance ayant sollicité ce muscle. `null` si jamais entraîné.
  final DateTime? lastTrained;

  /// Heures écoulées depuis la dernière séance. `null` si jamais entraîné.
  final double? hoursSince;

  /// Avancement de la récupération, borné à 0...1.
  final double progress;

  /// Avancement du désentraînement, borné à 0...1.
  final double neglect;

  /// Date estimée de retour au vert. `null` si déjà vert.
  final DateTime? readyDate;

  bool get isNeverTrained => lastTrained == null;

  int get availabilityPercent => (progress * 100).round();

  Color get color => RecoveryPalette.forStatus(this);
}
