/// Comptages affichés par l'écran Statistiques.
library;

import 'muscle_group.dart';

abstract final class TrainingStats {
  /// Lundi 0 h de la semaine de [date]. Passe par le calendrier, pas par des
  /// durées de 24 h : les changements d'heure ne décalent rien.
  static DateTime weekStart(DateTime date) =>
      DateTime(date.year, date.month, date.day - date.weekday + 1);

  /// Nombre de séances par semaine, de la plus ancienne à la semaine en cours.
  static List<({DateTime monday, int count})> weekly(
    Iterable<DateTime> dates,
    DateTime now, {
    int weeks = 8,
  }) {
    final current = weekStart(now);
    final counts = <DateTime, int>{};
    for (final date in dates) {
      final monday = weekStart(date);
      counts[monday] = (counts[monday] ?? 0) + 1;
    }
    return [
      for (var i = weeks - 1; i >= 0; i--)
        () {
          final monday = DateTime(current.year, current.month, current.day - 7 * i);
          return (monday: monday, count: counts[monday] ?? 0);
        }(),
    ];
  }

  /// Nombre de séances ayant sollicité chaque muscle, du plus au moins
  /// travaillé. [days] nul : tout l'historique.
  static List<({MuscleGroup muscle, int count})> balance(
    Iterable<({DateTime date, List<MuscleGroup> muscles})> sessions,
    DateTime now, {
    int? days,
  }) {
    final since = days == null ? null : now.subtract(Duration(days: days));
    final counts = {for (final m in MuscleGroup.values) m: 0};
    for (final session in sessions) {
      if (since != null && session.date.isBefore(since)) continue;
      for (final muscle in session.muscles.toSet()) {
        counts[muscle] = counts[muscle]! + 1;
      }
    }
    return [
      for (final m in MuscleGroup.values) (muscle: m, count: counts[m]!),
    ]..sort((a, b) => b.count != a.count
        ? b.count.compareTo(a.count)
        : a.muscle.index.compareTo(b.muscle.index));
  }
}
