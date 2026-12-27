/// Assistant « Quelle séance faire aujourd'hui ? ».
/// Combine disponibilité, ancienneté et équilibre du programme.
library;

import '../core/language.dart';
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
  static List<ProgramEntry> get splits => [
    (name: tr('Pectoraux + Triceps', 'Chest + Triceps'), muscles: [MuscleGroup.chest, MuscleGroup.triceps, MuscleGroup.shoulders]),
    (name: tr('Dos + Biceps', 'Back + Biceps'), muscles: [MuscleGroup.lats, MuscleGroup.traps, MuscleGroup.rearDelts, MuscleGroup.biceps]),
    (name: tr('Jambes', 'Legs'), muscles: [MuscleGroup.quadriceps, MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.calves]),
    (name: tr('Épaules + Bras', 'Shoulders + Arms'), muscles: [MuscleGroup.shoulders, MuscleGroup.rearDelts, MuscleGroup.biceps, MuscleGroup.triceps, MuscleGroup.forearms]),
    (name: tr('Chaîne postérieure', 'Posterior chain'), muscles: [MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.lowerBack, MuscleGroup.calves]),
    (name: tr('Gainage + Lombaires', 'Core + Lower back'), muscles: [MuscleGroup.abs, MuscleGroup.lowerBack]),
    (name: tr('Haut du corps', 'Upper body'), muscles: [MuscleGroup.chest, MuscleGroup.lats, MuscleGroup.shoulders, MuscleGroup.biceps, MuscleGroup.triceps]),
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
        return tr('${oldest.muscle.displayName} : encore aucune séance.', '${oldest.muscle.displayName}: not trained yet.');
      }
      final days = ((oldest.hoursSince ?? 0) / 24).round();
      return tr('${oldest.muscle.displayName} : aucune séance depuis $days jours. '
          'Le désentraînement commence.', '${oldest.muscle.displayName}: $days days since the last workout. '
              'You’re starting to lose progress.');
    }

    if (fatigued.isNotEmpty) {
      final names = fatigued.take(2).map((s) => s.muscle.shortName).join(', ');
      return tr('À éviter aujourd\'hui : $names encore en repos.', 'Not today: $names still resting.');
    }

    if (ready.length == resolved.length) {
      return tr('Tous les muscles de cette séance sont totalement récupérés.', 'Every muscle in this workout is fully recovered.');
    }

    final plural = ready.length > 1 ? 's' : '';
    return tr('${ready.length} muscle$plural sur ${resolved.length} sont prêts.',
        '${ready.length} of ${resolved.length} muscles are ready.');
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
      return tr('Bienvenue. Validez votre première séance : le corps se colorera '
          'au fil de vos entraînements.', 'Welcome. Log your first workout and watch the body fill with color.');
    }

    if (neglected.length >= 3) {
      return tr('${neglected.length} groupes musculaires attendent une séance. '
          'Rééquilibrez votre programme.', '${neglected.length} muscle groups are due for a workout. Time to rebalance.');
    }
    if (neglected.isNotEmpty) {
      return tr('${neglected.first.muscle.displayName} : une séance serait la bienvenue.', '${neglected.first.muscle.displayName}: due for a workout.');
    }
    if (ready == all.length) {
      return tr('Corps entièrement récupéré. Tout est possible aujourd\'hui.', 'Fully recovered. Train whatever you like today.');
    }
    if (fatigued >= all.length / 2) {
      return tr('Récupération globale faible. Privilégiez une séance légère ou du repos actif.', 'Low overall recovery. Keep it light or take an active rest day.');
    }
    if (fatigued == 0) {
      return tr('$ready groupes disponibles, aucun muscle en repos forcé.', '$ready muscle groups ready, none that need rest.');
    }
    return tr('$ready groupes disponibles, $fatigued au repos.', '$ready muscle groups ready, $fatigued resting.');
  }
}
