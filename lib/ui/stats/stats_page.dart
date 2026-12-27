/// Équilibre : ce qui travaille, ce qui ne travaille pas, et la régularité.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language.dart';
import '../../anatomy/body_map.dart';
import '../../core/theme.dart';
import '../../domain/muscle_group.dart';
import '../../domain/training_stats.dart';
import '../../state/app_state.dart';

class StatsPage extends ConsumerStatefulWidget {
  const StatsPage({super.key});

  @override
  ConsumerState<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends ConsumerState<StatsPage> {
  /// 0 : tout l'historique.
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(settingsProvider);
    final now = ref.watch(nowProvider);
    final sessions = ref.watch(sessionsProvider);
    final cardio = ref.watch(cardioProvider);

    final rows = TrainingStats.balance(
      sessions.map((s) => (date: s.date, muscles: s.muscles)),
      now,
      days: _days == 0 ? null : _days,
    );
    final top = rows.first.count;
    final colors = {
      for (final r in rows)
        r.muscle: top == 0 || r.count == 0
            ? Palette.volumeNone
            : Color.lerp(const Color(0xFFA9C6EC), Palette.volume,
                top == 1 ? 1 : (r.count - 1) / (top - 1))!,
    };

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: pagePadding(context),
        children: [
          Text(_headline(rows), style: text.headlineSmall),
          const SizedBox(height: 4),
          Text(tr('Plus un muscle est foncé, plus il a travaillé.', 'The darker the muscle, the more you’ve trained it.'),
              style: text.bodySmall),
          const SizedBox(height: Insets.md),
          SegmentedButton<int>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: 30, label: Text(tr('30 jours', '30 days'))),
              ButtonSegment(value: 90, label: Text(tr('90 jours', '90 days'))),
              ButtonSegment(value: 0, label: Text(tr('Tout', 'All time'))),
            ],
            selected: {_days},
            onSelectionChanged: (v) => setState(() => _days = v.first),
          ),
          const SizedBox(height: Insets.md),
          Row(
            children: [
              for (final side in BodySide.values)
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 380),
                    child: Semantics(
                      image: true,
                      label: tr(
                          'Volume de travail, ${side.title.toLowerCase()}. '
                              'Le détail est dans la liste.',
                          'Training volume, ${side.title.toLowerCase()}. '
                              'Details are in the list.'),
                      child: BodyMap(
                          colors: colors, side: side, figure: settings.figure),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Insets.lg),
          _weeks(context, [
            (
              tr('Musculation', 'Strength'),
              TrainingStats.weekly(sessions.map((s) => s.date), now),
              settings.weeklyGoal
            ),
            if (settings.tracksCardio)
              (
                'Cardio',
                TrainingStats.weekly(cardio.map((c) => c.date), now),
                settings.cardioWeeklyGoal
              ),
          ]),
          const SizedBox(height: Insets.md),
          _list(context, rows),
        ],
      ),
    );
  }

  /// Le constat le plus utile, en une phrase.
  String _headline(List<({MuscleGroup muscle, int count})> rows) {
    if (rows.first.count == 0) return tr('Aucune séance sur cette période', 'No workouts in this period');
    final idle = [for (final r in rows) if (r.count == 0) r.muscle.displayName];
    if (idle.isEmpty) return tr('Tous vos muscles ont travaillé', 'You’ve trained every muscle');
    if (idle.length > 3) return tr('${idle.length} muscles n’ont pas travaillé', '${idle.length} muscles not trained');
    final names = idle.length == 1
        ? idle.first
        : '${idle.sublist(0, idle.length - 1).join(', ')} ${tr('et', 'and')} ${idle.last}';
    return tr('Pas travaillés : ${names.toLowerCase()}', 'Not trained: ${names.toLowerCase()}');
  }

  Widget _weeks(
    BuildContext context,
    List<(String, List<({DateTime monday, int count})>, int)> series,
  ) {
    final text = Theme.of(context).textTheme;
    // Même hauteur pour les deux séries : une pastille vaut une séance partout.
    var height = 1;
    for (final (_, weeks, goal) in series) {
      height = weeks.fold(math.max(height, goal), (m, w) => math.max(m, w.count));
    }
    height = math.min(height, 8);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, (title, weeks, goal)) in series.indexed) ...[
                  if (i > 0) const SizedBox(width: Insets.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.labelMedium),
                        Text(tr('${weeks.last.count} sur $goal cette semaine', '${weeks.last.count} of $goal this week'),
                            style: text.labelSmall),
                        const SizedBox(height: Insets.md),
                        _dots(title, weeks, goal, height),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: Insets.md),
            Text(tr('Huit dernières semaines, la semaine en cours à droite. '
                'Une pastille pleine : une séance.', 'Last eight weeks, with this week on the right. '
                    'Each filled dot is one workout.'),
                style: text.labelSmall),
          ],
        ),
      ),
    );
  }

  Widget _dots(String title, List<({DateTime monday, int count})> weeks,
      int goal, int height) {
    return Semantics(
      label: '$title, ${tr('séances par semaine :', 'workouts per week:')} '
          '${weeks.map((w) => w.count).join(', ')}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final week in weeks)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  children: [
                    for (var i = height - 1; i >= 0; i--)
                      Container(
                        height: 10,
                        margin: const EdgeInsets.only(top: 3),
                        decoration: BoxDecoration(
                          color: i < week.count
                              ? Palette.volume
                              : i < goal
                                  ? Palette.line
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, List<({MuscleGroup muscle, int count})> rows) {
    final text = Theme.of(context).textTheme;
    final top = math.max(1, rows.first.count);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Séances par muscle', 'Workouts per muscle'), style: text.titleSmall),
            const SizedBox(height: Insets.sm),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(row.muscle.shortName, style: text.bodyMedium),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: row.count / top,
                          child: Container(
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Palette.volume,
                              borderRadius: BorderRadius.horizontal(
                                  right: Radius.circular(4)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 34,
                      child: Text('${row.count}',
                          textAlign: TextAlign.right, style: text.labelMedium),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
