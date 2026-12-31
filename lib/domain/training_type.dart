/// Nature de l'entraînement réalisé.
///
/// ───────────────────────────────────────────────────────────────────────────
/// FONDEMENT ET LIMITES
///
/// Les trois régimes ci-dessous imposent des contraintes mécaniques et
/// métaboliques différentes, ce qui décale la durée de récupération. Les
/// coefficients traduisent des tendances documentées, pas des mesures :
///
///   • À l'échec, les séries courtes et lourdes fatiguent moins longtemps que
///     les séries longues (Pareja-Blanco, 2020) : coefficient réduit pour la
///     force, aucun rabais pour l'endurance.
///   • S'arrêter avant l'échec accélère la récupération, surtout entre 24 et
///     48 h (Morán-Navarro, 2017) : option « répétitions en réserve ».
///   • Le travail excentrique accentué l'allonge : option dédiée.
///
/// Le sens de chaque effet est établi, son ampleur exacte est estimée.
/// ───────────────────────────────────────────────────────────────────────────
library;

import '../core/language.dart';

enum TrainingType {
  power(
    'power',
    'Puissance / Force',
    '1 à 5 répétitions, charges lourdes (85 % et plus du maximum), '
        '3 à 5 minutes de repos. Objectif : soulever plus lourd.',
    'Strength / Power',
    '1 to 5 reps with heavy weights (85% of your max or more), 3 to 5 minutes '
        'of rest. Goal: lift heavier.',
    0.85,
  ),
  hypertrophy(
    'hypertrophy',
    'Hypertrophie',
    '6 à 12 répétitions, charges modérées (65 à 85 %), 1 à 3 minutes de '
        'repos, séries menées près de l\'échec. Objectif : prendre du volume.',
    'Hypertrophy',
    '6 to 12 reps with moderate weights (65 to 85%), 1 to 3 minutes of rest, '
        'sets taken close to failure. Goal: build size.',
    1.0,
  ),
  endurance(
    'endurance',
    'Endurance de force',
    '15 répétitions et plus, charges légères (moins de 60 %), repos court. '
        'Objectif : tenir l\'effort dans la durée.',
    'Muscular endurance',
    '15 reps or more with light weights (under 60%), short rest. '
        'Goal: keep going longer.',
    1.0,
  );

  const TrainingType(
    this.id,
    this._french,
    this._frenchDescription,
    this._english,
    this._englishDescription,
    this.recoveryFactor,
  );

  final String id;
  final String _french, _frenchDescription, _english, _englishDescription;

  String get title => tr(_french, _english);

  /// Explication affichée sous chaque choix : l'utilisateur ne doit pas avoir
  /// à deviner ce que recouvrent ces termes.
  String get description => tr(_frenchDescription, _englishDescription);

  /// Coefficient appliqué à la durée de récupération du muscle sollicité.
  final double recoveryFactor;

  static TrainingType fromId(String? id) =>
      values.firstWhere((t) => t.id == id, orElse: () => TrainingType.hypertrophy);

  /// Majoration liée au travail excentrique accentué : le freinage sous
  /// charge est la principale cause de dommage musculaire et de courbatures.
  static const double eccentricRecoveryBonus = 1.25;

  /// Séries arrêtées avant l'échec : 48 h au lieu de 72 h.
  static const double reserveRecoveryFactor = 0.67;
}
