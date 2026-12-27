/// Référentiel central des groupes musculaires.
///
/// Port direct de `MuscleGroup.swift` : les identifiants sont identiques
/// à ceux de la version iOS, ce qui rend les fichiers de sauvegarde
/// interchangeables entre les deux applications.
library;

import 'package:flutter/material.dart';

import '../core/language.dart';

/// Face du corps sur laquelle un muscle est représenté.
enum BodySide {
  front('Face', 'Front'),
  back('Dos', 'Back');

  const BodySide(this._french, this._english);
  final String _french, _english;
  String get title => tr(_french, _english);
}

/// Famille de mouvement, utilisée par l'assistant.
enum MuscleRegion {
  push('Poussée', 'Push'),
  pull('Tirage', 'Pull'),
  legs('Jambes', 'Legs'),
  core('Gainage', 'Core');

  const MuscleRegion(this._french, this._english);
  final String _french, _english;
  String get title => tr(_french, _english);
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
  chest('chest', 'Pectoraux', 'Pectoraux', 'Chest', MuscleRegion.push, 1.0, 'Pectoraux',
      Icons.fitness_center, {BodySide.front}),
  shoulders('shoulders', 'Épaules', 'Épaules', 'Shoulders', MuscleRegion.push, 1.0, 'Épaules',
      Icons.accessibility_new, {BodySide.front}),
  biceps('biceps', 'Biceps', 'Biceps', 'Biceps', MuscleRegion.pull, 0.85, 'Bras',
      Icons.sports_martial_arts, {BodySide.front}),
  forearms('forearms', 'Avant-bras', 'Avant-bras', 'Forearms', MuscleRegion.pull, 0.65, 'Bras',
      Icons.back_hand, {BodySide.front, BodySide.back}),
  abs('abs', 'Abdominaux', 'Abdominaux', 'Abs', MuscleRegion.core, 0.65, 'Abdominaux',
      Icons.self_improvement, {BodySide.front}),
  quadriceps('quadriceps', 'Quadriceps', 'Quadris', 'Quads', MuscleRegion.legs, 1.15, 'Jambes',
      Icons.directions_walk, {BodySide.front}),
  calves('calves', 'Mollets', 'Mollets', 'Calves', MuscleRegion.legs, 0.65, 'Jambes',
      Icons.directions_run, {BodySide.front, BodySide.back}),
  // Dos
  traps('traps', 'Trapèzes', 'Trapèzes', 'Traps', MuscleRegion.pull, 0.85, 'Dos',
      Icons.expand, {BodySide.back}),
  rearDelts('rearDelts', 'Deltoïdes postérieurs', 'Delt. post.', 'Rear delts', MuscleRegion.pull, 0.85,
      'Épaules', Icons.accessibility_new, {BodySide.back}),
  lats('lats', 'Dorsaux', 'Dorsaux', 'Lats', MuscleRegion.pull, 1.0, 'Dos',
      Icons.airline_seat_flat, {BodySide.back}),
  lowerBack('lowerBack', 'Lombaires', 'Lombaires', 'Lower back', MuscleRegion.core, 0.85, 'Dos',
      Icons.airline_seat_recline_normal, {BodySide.back}),
  triceps('triceps', 'Triceps', 'Triceps', 'Triceps', MuscleRegion.push, 0.85, 'Bras',
      Icons.sports_martial_arts, {BodySide.back}),
  glutes('glutes', 'Fessiers', 'Fessiers', 'Glutes', MuscleRegion.legs, 1.0, 'Jambes',
      Icons.airline_seat_legroom_extra, {BodySide.back}),
  hamstrings('hamstrings', 'Ischio-jambiers', 'Ischios', 'Hamstrings', MuscleRegion.legs, 1.0, 'Jambes',
      Icons.directions_run, {BodySide.back});

  const MuscleGroup(
    this.id,
    this._french,
    this._frenchShort,
    this._english,
    this.region,
    this.recoveryFactor,
    this.defaultTemplateName,
    this.icon,
    this.visibleSides,
  );

  /// Identifiant stable, persisté en base et utilisé dans les exports.
  final String id;
  final String _french, _frenchShort, _english;

  String get displayName => tr(_french, _english);
  /// Nom court, pour les étiquettes et les listes serrées.
  String get shortName => tr(_frenchShort, _english);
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
