/// Écran d'accueil : corps humain interactif en ouverture, puis tableau de bord.
/// Objectif d'ergonomie : comprendre son état en moins de cinq secondes.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../anatomy/body_map.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/muscle_group.dart';
import '../../domain/recovery.dart';
import '../../state/app_state.dart';
import '../muscle/muscle_detail_sheet.dart';
import '../settings/settings_page.dart';
import 'nutrition_card.dart';
import 'supplement_card.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  BodySide _side = BodySide.front;

  @override
  Widget build(BuildContext context) {
    final statuses = ref.watch(statusesProvider);
    final settings = ref.watch(settingsProvider);
    final now = ref.watch(nowProvider);
    final message = ref.watch(recoveryMessageProvider);
    final recommendations = ref.watch(recommendationsProvider);
    final best = recommendations.isEmpty ? null : recommendations.first;

    final ready = statuses.values
        .where((s) => s.state == RecoveryState.ready || s.state == RecoveryState.neglected)
        .length;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Aujourd\'hui'),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Réglages',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, Insets.xl),
          children: [
            _bodyCard(statuses, settings, now, ready),
            const SizedBox(height: Insets.lg),
            _messageCard(message),
            if (best != null) ...[
              const SizedBox(height: Insets.lg),
              _recommendationCard(best, statuses),
            ],
            const SizedBox(height: Insets.lg),
            const NutritionCard(),
            const SizedBox(height: Insets.lg),
            const SupplementCard(),
          ],
        ),
      ),
    );
  }

  // -- Corps ----------------------------------------------------------------

  Widget _bodyCard(
    Map<MuscleGroup, MuscleStatus> statuses,
    Settings settings,
    DateTime now,
    int ready,
  ) {
    final best = ref.watch(recommendationsProvider);
    final highlighted = best.isEmpty ? <MuscleGroup>{} : best.first.muscles.toSet();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(Formatters.longDate(now),
                    style: Theme.of(context).textTheme.bodySmall),
                Text('$ready muscles prêts',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: RecoveryState.ready.color,
                          fontWeight: FontWeight.w600,
                        )),
              ],
            ),
            const SizedBox(height: Insets.md),
            SegmentedButton<BodySide>(
              segments: const [
                ButtonSegment(value: BodySide.front, label: Text('Face')),
                ButtonSegment(value: BodySide.back, label: Text('Dos')),
              ],
              selected: {_side},
              showSelectedIcon: false,
              onSelectionChanged: (value) {
                HapticFeedback.selectionClick();
                setState(() => _side = value.first);
              },
            ),
            const SizedBox(height: Insets.md),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: BodyMap(
                statuses: statuses,
                side: _side,
                figure: settings.figure,
                highlighted: highlighted,
                onTapMuscle: _openMuscle,
              ),
            ),
            const SizedBox(height: Insets.md),
            const RecoveryLegend(),
            if (settings.tracksCardio) ...[
              const Divider(height: Insets.xl),
              _cardioRow(settings),
            ],
            const SizedBox(height: Insets.sm),
            Text('Touchez un muscle pour voir sa fiche',
                style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }

  /// Cases à cocher sous le corps : un appui sur une case vide enregistre une
  /// séance cardio, un appui sur une case pleine l'annule.
  Widget _cardioRow(Settings settings) {
    final now = ref.watch(nowProvider);
    final done = ref.read(cardioProvider.notifier).thisWeek(now);
    ref.watch(cardioProvider);

    return Row(
      children: [
        const Icon(Icons.favorite, size: 16, color: Color(0xFFF06292)),
        const SizedBox(width: Insets.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cardio cette semaine',
                  style: Theme.of(context).textTheme.labelMedium),
              Text('${done.length} / ${settings.cardioWeeklyGoal}',
                  style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
        for (var i = 0; i < settings.cardioWeeklyGoal; i++)
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () {
              HapticFeedback.selectionClick();
              if (i < done.length) {
                ref.read(cardioProvider.notifier).remove(done[i].id);
              } else {
                ref.read(cardioProvider.notifier).add();
              }
            },
            icon: Icon(
              i < done.length ? Icons.check_circle : Icons.circle_outlined,
              color: i < done.length ? const Color(0xFFF06292) : Colors.grey,
            ),
          ),
      ],
    );
  }

  // -- Cartes ---------------------------------------------------------------

  Widget _messageCard(String message) => Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.monitor_heart, color: RecoveryState.ready.color),
              const SizedBox(width: Insets.md),
              Expanded(
                child: Text(message,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        )),
              ),
            ],
          ),
        ),
      );

  Widget _recommendationCard(dynamic best, Map<MuscleGroup, MuscleStatus> statuses) => Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Séance recommandée',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(best.rationale as String,
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: Insets.md),
              Text(best.title as String,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      )),
              const SizedBox(height: Insets.md),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final MuscleGroup muscle in best.muscles as List<MuscleGroup>)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: CircleAvatar(
                        backgroundColor:
                            statuses[muscle]?.color ?? RecoveryState.ready.color,
                        radius: 5,
                      ),
                      label: Text(muscle.shortName),
                    ),
                ],
              ),
              const SizedBox(height: Insets.md),
              FilledButton.icon(
                onPressed: () => _validateSession(best.muscles as List<MuscleGroup>),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Valider cette séance'),
              ),
            ],
          ),
        ),
      );

  // -- Actions --------------------------------------------------------------

  void _openMuscle(MuscleGroup muscle) {
    HapticFeedback.selectionClick();
    final status = ref.read(statusesProvider)[muscle];
    if (status == null) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => MuscleDetailSheet(
        status: status,
        showsSuggestion: ref.read(settingsProvider).showsWorkoutSuggestions,
        onStart: () {
          Navigator.of(context).pop();
          _validateSession([muscle]);
        },
      ),
    );
  }

  /// Enregistrement direct, sans confirmation : une séance saisie par erreur
  /// s'annule d'un geste depuis l'historique.
  void _validateSession(List<MuscleGroup> muscles) {
    HapticFeedback.mediumImpact();
    ref.read(sessionsProvider.notifier).add(
          WorkoutSession(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            date: ref.read(nowProvider),
            muscles: muscles,
          ),
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${muscles.map((m) => m.shortName).join(' + ')} enregistrée'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
