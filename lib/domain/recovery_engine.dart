/// Cœur métier : convertit un historique de séances en états de récupération.
/// Fonctions pures, sans effet de bord, entièrement testables.
library;

import 'muscle_group.dart';
import 'recovery.dart';

/// Séance minimale attendue par le moteur : le moteur ne connaît pas la base
/// de données, seulement une date et une liste de muscles.
abstract interface class TrainedSession {
  DateTime get date;
  List<MuscleGroup> get muscles;

  /// Coefficient propre à la séance (régime d'entraînement, travail
  /// excentrique). Vaut 1 quand l'option n'est pas activée.
  double get recoveryWeight;
}

class RecoveryEngine {
  const RecoveryEngine({
    this.thresholds = RecoveryThresholds.initial,
    this.usesPerMuscleFactors = true,
  });

  final RecoveryThresholds thresholds;

  /// Si vrai, les seuils sont pondérés par [MuscleGroup.recoveryFactor].
  final bool usesPerMuscleFactors;

  double _factor(MuscleGroup muscle) => usesPerMuscleFactors ? muscle.recoveryFactor : 1.0;

  double readyHoursFor(MuscleGroup muscle) => thresholds.normalized.readyHours * _factor(muscle);

  double fatiguedHoursFor(MuscleGroup muscle) =>
      thresholds.normalized.fatiguedHours * _factor(muscle);

  /// Calcule l'état complet d'un muscle à partir de sa dernière sollicitation.
  MuscleStatus status(
    MuscleGroup muscle,
    DateTime? lastTrained, {
    DateTime? now,
    double sessionWeight = 1.0,
  }) {
    final reference = now ?? DateTime.now();
    final t = thresholds.normalized;

    if (lastTrained == null) {
      // Jamais entraîné : récupéré par définition, et signalé comme délaissé
      // pour que l'assistant le remonte en tête de liste.
      return MuscleStatus(
        muscle: muscle,
        state: RecoveryState.neglected,
        lastTrained: null,
        hoursSince: null,
        progress: 1,
        neglect: 1,
        readyDate: null,
      );
    }

    final hours = reference.difference(lastTrained).inMinutes / 60.0;
    final elapsed = hours < 0 ? 0.0 : hours;
    final red = t.fatiguedHours * _factor(muscle) * sessionWeight;
    final green = t.readyHours * _factor(muscle) * sessionWeight;

    final span = t.fullNeglectHours - t.neglectHours;
    final neglect = span > 0 ? ((elapsed - t.neglectHours) / span).clamp(0.0, 1.0) : 0.0;

    final state = neglect > 0
        ? RecoveryState.neglected
        : elapsed < red
            ? RecoveryState.fatigued
            : elapsed < green
                ? RecoveryState.recovering
                : RecoveryState.ready;

    final progress = (elapsed / green).clamp(0.0, 1.0);

    return MuscleStatus(
      muscle: muscle,
      state: state,
      lastTrained: lastTrained,
      hoursSince: elapsed,
      progress: progress,
      neglect: neglect.toDouble(),
      readyDate: progress >= 1
          ? null
          : lastTrained.add(Duration(minutes: (green * 60).round())),
    );
  }

  /// Dernière date d'entraînement de chaque muscle.
  ///
  /// L'application ne stocke jamais d'état « courant » redondant : tout est
  /// recalculé depuis l'historique, ce qui rend impossible toute
  /// désynchronisation entre l'historique et le corps interactif.
  Map<MuscleGroup, DateTime> lastTrainedDates(List<TrainedSession> sessions) =>
      {for (final e in _lastSessions(sessions).entries) e.key: e.value.date};

  Map<MuscleGroup, TrainedSession> _lastSessions(List<TrainedSession> sessions) {
    final result = <MuscleGroup, TrainedSession>{};
    for (final session in sessions) {
      for (final muscle in session.muscles) {
        final existing = result[muscle];
        if (existing != null && !existing.date.isBefore(session.date)) continue;
        result[muscle] = session;
      }
    }
    return result;
  }

  /// Statut des 14 groupes musculaires.
  ///
  /// Le régime de la **dernière** séance module la durée : une séance de force
  /// laisse moins de dommage structurel qu'un travail d'hypertrophie.
  Map<MuscleGroup, MuscleStatus> statuses(List<TrainedSession> sessions, {DateTime? now}) {
    final last = _lastSessions(sessions);
    return {
      for (final muscle in MuscleGroup.values)
        muscle: status(
          muscle,
          last[muscle]?.date,
          now: now,
          sessionWeight: last[muscle]?.recoveryWeight ?? 1.0,
        ),
    };
  }
}
