/// Assistant « Quelle séance faire aujourd'hui ? ».
/// Combine disponibilité, ancienneté et équilibre du programme.
library;

import 'muscle_group.dart';
import 'recovery.dart';

class WorkoutRecommendation {
  const WorkoutRecommendation({
    required this.title,
    required this.muscles,
    required this.rationale,
    required this.score,
    required this.isFromProgram,
  });

  final String title;
  final List<MuscleGroup> muscles;

  /// Explication en langage naturel, affichée sous le titre.
  final String rationale;

  /// Score normalisé 0...1, utilisé pour la barre de pertinence.
  final double score;

  /// Vrai si la séance provient du programme personnalisé.
  final bool isFromProgram;

  bool get isAdvisable => score >= 0.45;
}

/// Une journée de programme, telle que l'assistant la consomme.
typedef ProgramEntry = ({String name, List<MuscleGroup> muscles});

class WorkoutRecommender {
  const WorkoutRecommender();

  /// Découpages classiques, utilisés tant qu'aucun programme personnalisé
  /// n'est actif. Ils couvrent les 14 groupes musculaires.
  static const List<ProgramEntry> splits = [
    (name: 'Pectoraux + Triceps', muscles: [MuscleGroup.chest, MuscleGroup.triceps, MuscleGroup.shoulders]),
    (name: 'Dos + Biceps', muscles: [MuscleGroup.lats, MuscleGroup.traps, MuscleGroup.rearDelts, MuscleGroup.biceps]),
    (name: 'Jambes', muscles: [MuscleGroup.quadriceps, MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.calves]),
    (name: 'Épaules + Bras', muscles: [MuscleGroup.shoulders, MuscleGroup.rearDelts, MuscleGroup.biceps, MuscleGroup.triceps, MuscleGroup.forearms]),
    (name: 'Chaîne postérieure', muscles: [MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.lowerBack, MuscleGroup.calves]),
    (name: 'Gainage + Lombaires', muscles: [MuscleGroup.abs, MuscleGroup.lowerBack]),
    (name: 'Haut du corps', muscles: [MuscleGroup.chest, MuscleGroup.lats, MuscleGroup.shoulders, MuscleGroup.biceps, MuscleGroup.triceps]),
    (name: 'Full body', muscles: [MuscleGroup.chest, MuscleGroup.lats, MuscleGroup.quadriceps, MuscleGroup.shoulders, MuscleGroup.abs]),
  ];

  /// Note un muscle entre -1 et +1,6.
  /// Le bleu domine : le désentraînement prime sur tout le reste.
  double _score(MuscleStatus status) => switch (status.state) {
        RecoveryState.fatigued => -1.0,
        RecoveryState.recovering => -0.6 + 0.5 * status.progress,
        RecoveryState.ready => 1.0,
        RecoveryState.neglected => 1.2 + 0.4 * status.neglect,
      };

  /// Classe les séances possibles par pertinence.
  ///
  /// Si [program] est fourni et non vide, ses journées remplacent les
  /// découpages automatiques.
  List<WorkoutRecommendation> recommendations(
    Map<MuscleGroup, MuscleStatus> statuses, {
    List<ProgramEntry>? program,
  }) {
    final usesProgram = program != null && program.isNotEmpty;
    final candidates = usesProgram
        ? program.where((d) => d.muscles.isNotEmpty).toList()
        : splits;

    final result = candidates.map((candidate) {
      final scores = candidate.muscles
          .map((m) => statuses[m])
          .whereType<MuscleStatus>()
          .map(_score)
          .toList();

      final raw = scores.isEmpty ? 0.0 : scores.reduce((a, b) => a + b) / scores.length;
      // Ramène l'intervalle [-1 ; 1,6] vers [0 ; 1].
      final normalized = ((raw + 1) / 2.6).clamp(0.0, 1.0);

      return WorkoutRecommendation(
        title: candidate.name,
        muscles: candidate.muscles,
        rationale: _rationale(candidate.muscles, statuses),
        score: normalized.toDouble(),
        isFromProgram: usesProgram,
      );
    }).toList();

    result.sort((a, b) => b.score.compareTo(a.score));
    return result;
  }

  WorkoutRecommendation? best(
    Map<MuscleGroup, MuscleStatus> statuses, {
    List<ProgramEntry>? program,
  }) {
    final list = recommendations(statuses, program: program);
    return list.isEmpty ? null : list.first;
  }

  String _rationale(List<MuscleGroup> muscles, Map<MuscleGroup, MuscleStatus> statuses) {
    final resolved = muscles.map((m) => statuses[m]).whereType<MuscleStatus>().toList();

    final neglected = resolved.where((s) => s.state == RecoveryState.neglected).toList()
      ..sort((a, b) => b.neglect.compareTo(a.neglect));
    final fatigued = resolved.where((s) => s.state == RecoveryState.fatigued).toList();
    final ready = resolved.where((s) => s.state == RecoveryState.ready).toList();

    if (neglected.isNotEmpty) {
      final oldest = neglected.first;
      if (oldest.isNeverTrained) {
        return '${oldest.muscle.displayName} n\'a encore jamais été travaillé.';
      }
      final days = ((oldest.hoursSince ?? 0) / 24).round();
      return '${oldest.muscle.displayName} n\'a pas été sollicité depuis $days jours : '
          'le désentraînement commence.';
    }

    if (fatigued.isNotEmpty) {
      final names = fatigued.take(2).map((s) => s.muscle.shortName).join(', ');
      return 'À éviter aujourd\'hui : $names encore en repos.';
    }

    if (ready.length == resolved.length) {
      return 'Tous les muscles de cette séance sont totalement récupérés.';
    }

    final plural = ready.length > 1 ? 's' : '';
    return '${ready.length} muscle$plural sur ${resolved.length} sont prêts.';
  }

  /// Phrase résumant l'état général du corps, affichée sur le tableau de bord.
  String recoveryMessage(Map<MuscleGroup, MuscleStatus> statuses) {
    final all = statuses.values.toList();
    final ready = all.where((s) => s.state == RecoveryState.ready).length;
    final fatigued = all.where((s) => s.state == RecoveryState.fatigued).length;
    final neglected = all.where((s) => s.state == RecoveryState.neglected).toList();

    // Premier lancement : tout est « jamais entraîné ». Accueillir, pas
    // alerter — reprocher à quelqu'un d'avoir délaissé des muscles le jour
    // où il installe l'application n'aurait aucun sens.
    if (all.every((s) => s.isNeverTrained)) {
      return 'Bienvenue. Validez votre première séance : le corps se colorera '
          'au fil de vos entraînements.';
    }

    if (neglected.length >= 3) {
      return '${neglected.length} groupes délaissés depuis longtemps. '
          'Rééquilibrez votre programme.';
    }
    if (neglected.isNotEmpty) {
      return '${neglected.first.muscle.displayName} n\'a pas été travaillé depuis longtemps.';
    }
    if (ready == all.length) {
      return 'Corps entièrement récupéré. Tout est possible aujourd\'hui.';
    }
    if (fatigued >= all.length / 2) {
      return 'Récupération globale faible. Privilégiez une séance légère ou du repos actif.';
    }
    if (fatigued == 0) {
      return '$ready groupes disponibles, aucun muscle en repos forcé.';
    }
    return '$ready groupes disponibles, $fatigued au repos.';
  }
}
