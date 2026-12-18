/// Nature de l'entraînement réalisé.
///
/// ───────────────────────────────────────────────────────────────────────────
/// FONDEMENT ET LIMITES
///
/// Les trois régimes ci-dessous imposent des contraintes mécaniques et
/// métaboliques différentes, ce qui décale la durée de récupération. Les
/// coefficients traduisent des tendances documentées, pas des mesures :
///
///   • Puissance / force — charges lourdes, peu de répétitions. Fatigue
///     surtout nerveuse. Peu de volume total, donc peu de dommage
///     structurel : la récupération musculaire est plutôt rapide, mais le
///     système nerveux demande du repos entre les séances lourdes.
///   • Hypertrophie — charges modérées, volume élevé, séries proches de
///     l'échec. C'est le régime qui génère le plus de dommage musculaire et
///     de courbatures : récupération la plus longue. Sert de référence (1,0).
///   • Endurance de force — charges légères, séries longues. Fatigue
///     surtout métabolique, dommage structurel limité : récupération rapide.
///
/// Le travail excentrique accentué (descentes lentes, freinage) allonge
/// nettement la récupération, quel que soit le régime : d'où l'option
/// dédiée plutôt qu'un quatrième régime.
///
/// Ces valeurs restent des estimations. La sensation — douleur, force
/// disponible — prime sur tout calcul.
/// ───────────────────────────────────────────────────────────────────────────
library;

enum TrainingType {
  power(
    'power',
    'Puissance / Force',
    '1 à 5 répétitions, charges lourdes (85 % et plus du maximum), '
        '3 à 5 minutes de repos. Objectif : soulever plus lourd.',
    0.85,
    1.0,
  ),
  hypertrophy(
    'hypertrophy',
    'Hypertrophie',
    '6 à 12 répétitions, charges modérées (65 à 85 %), 1 à 3 minutes de '
        'repos, séries menées près de l\'échec. Objectif : prendre du volume.',
    1.0,
    1.0,
  ),
  endurance(
    'endurance',
    'Endurance de force',
    '15 répétitions et plus, charges légères (moins de 60 %), repos court. '
        'Objectif : tenir l\'effort dans la durée.',
    0.75,
    0.95,
  );

  const TrainingType(
    this.id,
    this.title,
    this.description,
    this.recoveryFactor,
    this.proteinFactor,
  );

  final String id;
  final String title;

  /// Explication affichée sous chaque choix : l'utilisateur ne doit pas avoir
  /// à deviner ce que recouvrent ces termes.
  final String description;

  /// Coefficient appliqué à la durée de récupération du muscle sollicité.
  final double recoveryFactor;

  /// Ajustement du besoin en protéines. L'écart entre régimes est faible :
  /// c'est le volume total et l'apport énergétique qui dominent.
  final double proteinFactor;

  static TrainingType fromId(String? id) =>
      values.firstWhere((t) => t.id == id, orElse: () => TrainingType.hypertrophy);

  /// Majoration liée au travail excentrique accentué : le freinage sous
  /// charge est la principale cause de dommage musculaire et de courbatures.
  static const double eccentricRecoveryBonus = 1.25;
}
