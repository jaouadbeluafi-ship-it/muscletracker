/// Statistiques : régularité, cardio, équilibre entre les muscles.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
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

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, Insets.lg, 18, 40),
        children: [
          Text('Statistiques', style: text.headlineLarge),
          const SizedBox(height: Insets.md),
          _WeeklyCard(
            title: 'Musculation',
            weeks: TrainingStats.weekly(sessions.map((s) => s.date), now),
            goal: settings.weeklyGoal,
            color: Palette.accent,
          ),
          if (settings.tracksCardio) ...[
            const SizedBox(height: Insets.md),
            _WeeklyCard(
              title: 'Cardio',
              weeks: TrainingStats.weekly(cardio.map((c) => c.date), now),
              goal: settings.cardioWeeklyGoal,
              color: Palette.cardio,
            ),
          ],
          const SizedBox(height: Insets.md),
          _balanceCard(
            TrainingStats.balance(
              sessions.map((s) => (date: s.date, muscles: s.muscles)),
              now,
              days: _days == 0 ? null : _days,
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceCard(List<({MuscleGroup muscle, int count})> rows) {
    final text = Theme.of(context).textTheme;
    final top = math.max(1, rows.first.count);
    final missing = [
      for (final r in rows)
        if (r.count == 0) r.muscle.displayName
    ];
    final empty = rows.first.count == 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Équilibre entre les muscles', style: text.titleSmall),
            Text('Nombre de séances par muscle', style: text.bodySmall),
            const SizedBox(height: Insets.md),
            SegmentedButton<int>(
              expandedInsets: EdgeInsets.zero,
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 30, label: Text('30 jours')),
                ButtonSegment(value: 90, label: Text('90 jours')),
                ButtonSegment(value: 0, label: Text('Tout')),
              ],
              selected: {_days},
              onSelectionChanged: (v) => setState(() => _days = v.first),
            ),
            const SizedBox(height: Insets.md),
            if (empty)
              Text('Aucune séance sur cette période.', style: text.bodyMedium)
            else ...[
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text(row.muscle.shortName,
                            style: text.bodyMedium),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: row.count / top,
                            child: Container(
                              height: 14,
                              decoration: const BoxDecoration(
                                color: Palette.accent,
                                borderRadius:
                                    BorderRadius.horizontal(right: Radius.circular(4)),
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
              if (missing.isNotEmpty) ...[
                const SizedBox(height: Insets.sm),
                Text('Pas travaillé sur la période : ${missing.join(', ')}.',
                    style: text.bodySmall),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Huit dernières semaines, avec l'objectif en repère.
class _WeeklyCard extends StatelessWidget {
  const _WeeklyCard({
    required this.title,
    required this.weeks,
    required this.goal,
    required this.color,
  });

  final String title;
  final List<({DateTime monday, int count})> weeks;
  final int goal;
  final Color color;

  static const double _plot = 96;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final current = weeks.last.count;
    final top = weeks.fold(goal, (m, w) => math.max(m, w.count));
    final unit = _plot / top;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: text.titleSmall),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('$current', style: text.displayLarge),
                const SizedBox(width: Insets.sm),
                Expanded(
                  child: Text(
                    current >= goal
                        ? 'cette semaine · objectif de $goal atteint'
                        : 'cette semaine · objectif $goal',
                    style: text.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Insets.md),
            SizedBox(
              height: _plot + 20,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: goal * unit,
                    child: Container(height: 1, color: Palette.outline),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final week in weeks)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (week.count > 0)
                                Text('${week.count}',
                                    style: text.labelSmall?.copyWith(
                                      height: 1.3,
                                      color: Palette.ink,
                                      fontWeight: FontWeight.w600,
                                      backgroundColor: Colors.white,
                                    )),
                              Container(
                                width: 22,
                                height: week.count == 0 ? 2 : week.count * unit,
                                decoration: BoxDecoration(
                                  color: week.count == 0 ? Palette.line : color,
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4)),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final (i, week) in weeks.indexed)
                  Expanded(
                    child: Text(
                      i.isOdd ? Formatters.dayMonthShort(week.monday) : '',
                      textAlign: TextAlign.center,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: text.labelSmall?.copyWith(fontSize: 12),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Séances par semaine, à partir du lundi. Le trait marque l\'objectif.',
                style: text.labelSmall),
          ],
        ),
      ),
    );
  }
}
