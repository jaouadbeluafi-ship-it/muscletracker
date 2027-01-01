/// Séance type : un nom et ses muscles, pour tout cocher d'un seul appui.
library;

import 'package:flutter/foundation.dart';

import '../core/language.dart';
import 'muscle_group.dart';

@immutable
class SessionTemplate {
  const SessionTemplate({required this.id, required this.name, required this.muscles});

  /// Au-delà, les boutons rempliraient le côté du corps.
  static const int maxCount = 4;
  static const int maxNameLength = 14;

  final String id;
  final String name;
  final List<MuscleGroup> muscles;

  bool covers(Iterable<MuscleGroup> picked) =>
      setEquals(muscles.toSet(), picked.toSet());

  bool isNamed(String other) =>
      name.toLowerCase() == other.trim().toLowerCase();

  /// Nom proposé d'après les muscles ; vide s'il n'y a pas d'évidence.
  static String suggestedName(Iterable<MuscleGroup> picked) {
    final regions = {for (final m in picked) m.region};
    final name = picked.length == 1
        ? picked.first.shortName
        : regions.length == 1
            ? switch (regions.first) {
                // Les mots de la salle, les mêmes dans les deux langues.
                MuscleRegion.push => 'Push',
                MuscleRegion.pull => 'Pull',
                MuscleRegion.legs => tr('Jambes', 'Legs'),
                MuscleRegion.core => tr('Gainage', 'Core'),
              }
            : '';
    return name.length > maxNameLength ? '' : name;
  }
}
