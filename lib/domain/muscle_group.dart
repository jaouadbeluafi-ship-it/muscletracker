/// Référentiel central des groupes musculaires.
///
/// Port direct de `MuscleGroup.swift` : les identifiants sont identiques
/// à ceux de la version iOS, ce qui rend les fichiers de sauvegarde
/// interchangeables entre les deux applications.
library;

import 'package:flutter/material.dart';

/// Face du corps sur laquelle un muscle est représenté.
enum BodySide {
  front('Face'),
  back('Dos');

  const BodySide(this.title);
  final String title;
}

/// Famille de mouvement, utilisée par l'assistant.
enum MuscleRegion {
  push('Poussée'),
  pull('Tirage'),
  legs('Jambes'),
  core('Gainage');

  const MuscleRegion(this.title);
  final String title;
}

/// Morphologie affichée sur le corps interactif.
enum BodyFigure {
  male('male', 'Masculine'),
  female('female', 'Féminine');

  const BodyFigure(this.id, this.title);
  final String id;
  final String title;

  static BodyFigure fromId(String? id) =>
      values.firstWhere((f) => f.id == id, orElse: () => BodyFigure.male);
}

enum MuscleGroup {
  // Face
  chest('chest', 'Pectoraux', 'Pectoraux', MuscleRegion.push, 1.0, 'Pectoraux',
      Icons.fitness_center, {BodySide.front}),
  shoulders('shoulders', 'Épaules', 'Épaules', MuscleRegion.push, 1.0, 'Épaules',
      Icons.accessibility_new, {BodySide.front}),
  biceps('biceps', 'Biceps', 'Biceps', MuscleRegion.pull, 0.85, 'Bras',
      Icons.sports_martial_arts, {BodySide.front}),
  forearms('forearms', 'Avant-bras', 'Avant-bras', MuscleRegion.pull, 0.65, 'Bras',
      Icons.back_hand, {BodySide.front, BodySide.back}),
  abs('abs', 'Abdominaux', 'Abdominaux', MuscleRegion.core, 0.65, 'Abdominaux',
      Icons.self_improvement, {BodySide.front}),
  quadriceps('quadriceps', 'Quadriceps', 'Quadris', MuscleRegion.legs, 1.15, 'Jambes',
      Icons.directions_walk, {BodySide.front}),
  calves('calves', 'Mollets', 'Mollets', MuscleRegion.legs, 0.65, 'Jambes',
      Icons.directions_run, {BodySide.front, BodySide.back}),
  // Dos
  traps('traps', 'Trapèzes', 'Trapèzes', MuscleRegion.pull, 0.85, 'Dos',
      Icons.expand, {BodySide.back}),
  rearDelts('rearDelts', 'Deltoïdes postérieurs', 'Delt. post.', MuscleRegion.pull, 0.85,
      'Épaules', Icons.accessibility_new, {BodySide.back}),
  lats('lats', 'Dorsaux', 'Dorsaux', MuscleRegion.pull, 1.0, 'Dos',
      Icons.airline_seat_flat, {BodySide.back}),
  lowerBack('lowerBack', 'Lombaires', 'Lombaires', MuscleRegion.core, 0.85, 'Dos',
      Icons.airline_seat_recline_normal, {BodySide.back}),
  triceps('triceps', 'Triceps', 'Triceps', MuscleRegion.push, 0.85, 'Bras',
      Icons.sports_martial_arts, {BodySide.back}),
  glutes('glutes', 'Fessiers', 'Fessiers', MuscleRegion.legs, 1.0, 'Jambes',
      Icons.airline_seat_legroom_extra, {BodySide.back}),
  hamstrings('hamstrings', 'Ischio-jambiers', 'Ischios', MuscleRegion.legs, 1.0, 'Jambes',
      Icons.directions_run, {BodySide.back});

  const MuscleGroup(
    this.id,
    this.displayName,
    this.shortName,
    this.region,
    this.recoveryFactor,
    this.defaultTemplateName,
    this.icon,
    this.visibleSides,
  );

  /// Identifiant stable, persisté en base et utilisé dans les exports.
  final String id;
  final String displayName;
  final String shortName;
  final MuscleRegion region;

  /// Coefficient appliqué aux seuils globaux : les petits muscles
  /// récupèrent plus vite que les grosses masses.
  final double recoveryFactor;

  final String defaultTemplateName;
  final IconData icon;
  final Set<BodySide> visibleSides;

  static MuscleGroup? fromId(String id) {
    for (final muscle in values) {
      if (muscle.id == id) return muscle;
    }
    return null;
  }

  static List<MuscleGroup> onSide(BodySide side) =>
      values.where((m) => m.visibleSides.contains(side)).toList();

  /// Trie une collection selon l'ordre canonique de l'énumération.
  static List<MuscleGroup> sorted(Iterable<MuscleGroup> muscles) {
    final set = muscles.toSet();
    return values.where(set.contains).toList();
  }
}
