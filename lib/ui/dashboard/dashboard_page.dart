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
import '../history/session_sheet.dart';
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

    return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, Insets.sm, 18, 40),
            children: [
              _header(now),
              const SizedBox(height: Insets.md),
              _body(statuses, settings, ready),
              const SizedBox(height: Insets.md),
              const RecoveryLegend(),
              const SizedBox(height: Insets.xs),
              Text('Touchez un muscle pour voir sa fiche',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: Insets.lg),
              if (best != null) ...[
                _recommendationCard(best, statuses),
                const SizedBox(height: Insets.md),
              ],
              _messageCard(message, prominent: best == null),
              if (settings.tracksCardio) ...[
                const SizedBox(height: Insets.md),
                _cardioCard(settings),
              ],
              const SizedBox(height: Insets.md),
              const NutritionCard(),
              const SizedBox(height: Insets.md),
              const SupplementCard(),
            ],
          ),
    );
  }

  Widget _header(DateTime now) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Formatters.longDate(now),
                    style: Theme.of(context).textTheme.bodySmall),
                Text('Aujourd’hui',
                    style: Theme.of(context).textTheme.headlineLarge),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Réglages',
            style: IconButton.styleFrom(
              backgroundColor: Colors.white70,
              foregroundColor: Palette.ink,
              fixedSize: const Size(48, 48),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      );

  // -- Corps ----------------------------------------------------------------

  Widget _body(
    Map<MuscleGroup, MuscleStatus> statuses,
    Settings settings,
    int ready,
  ) {
    final best = ref.watch(recommendationsProvider);
    final highlighted = best.isEmpty ? <MuscleGroup>{} : best.first.muscles.toSet();
    final text = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: (constraints.maxWidth * 1.5).clamp(380.0, 560.0),
        child: Stack(
          children: [
            Center(
              child: BodyMap(
                statuses: statuses,
                side: _side,
                figure: settings.figure,
                highlighted: highlighted,
                onTapMuscle: _openMuscle,
              ),
            ),
            Positioned(
              left: 2,
              top: 14,
              child: IgnorePointer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$ready', style: text.displayLarge),
                    Text(ready > 1 ? 'muscles\nprêts' : 'muscle\nprêt',
                        style: text.labelMedium?.copyWith(height: 1.15)),
                  ],
                ),
              ),
            ),
            Positioned(right: 0, top: 14, child: _sideSwitch()),
          ],
        ),
      ),
    );
  }

  Widget _sideSwitch() {
    Widget option(BodySide side, String label) {
      final active = _side == side;
      return Semantics(
        button: true,
        selected: active,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _side = side);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            width: 54,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? Palette.ink : Palette.ink.withOpacity(0),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: active ? Colors.white : Palette.ink,
                    )),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white70,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [option(BodySide.front, 'Face'), option(BodySide.back, 'Dos')],
      ),
    );
  }

  /// Cases à cocher sous le corps : un appui sur une case vide enregistre une
  /// séance cardio, un appui sur une case pleine l'annule.
  Widget _cardioCard(Settings settings) {
    final now = ref.watch(nowProvider);
    final done = ref.read(cardioProvider.notifier).thisWeek(now);
    ref.watch(cardioProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.md, Insets.sm, Insets.md),
        child: Row(
      children: [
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
              size: 30,
              color: i < done.length ? Palette.accent : Palette.outline,
            ),
          ),
      ],
        ),
      ),
    );
  }

  // -- Cartes ---------------------------------------------------------------

  /// Sans séance suggérée, le bilan du jour prend la place vedette.
  Widget _messageCard(String message, {required bool prominent}) {
    final text = Theme.of(context).textTheme;
    return Card(
      color: prominent ? Palette.accent : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              message,
              style: prominent
                  ? text.titleSmall?.copyWith(color: Colors.white, height: 1.3)
                  : text.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: Insets.md),
            if (prominent)
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Palette.ink,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => showSessionSheet(context),
                child: const Text('Enregistrer une séance'),
              )
            else
              OutlinedButton(
                onPressed: () => showSessionSheet(context),
                child: const Text('Enregistrer une autre séance'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _recommendationCard(dynamic best, Map<MuscleGroup, MuscleStatus> statuses) {
    final text = Theme.of(context).textTheme;
    final onAccent = text.labelMedium?.copyWith(color: Colors.white);

    return Card(
      color: Palette.accent,
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Séance recommandée', style: onAccent),
            const SizedBox(height: 2),
            Text(best.title as String,
                style: text.headlineSmall?.copyWith(color: Colors.white)),
            const SizedBox(height: Insets.xs),
            Text(best.rationale as String, style: onAccent),
            const SizedBox(height: Insets.md),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final MuscleGroup muscle in best.muscles as List<MuscleGroup>)
                  Container(
                    padding: const EdgeInsets.fromLTRB(9, 6, 13, 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: statuses[muscle]?.color ??
                                RecoveryState.ready.color,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(muscle.shortName,
                            style: text.labelMedium?.copyWith(fontSize: 14)),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Insets.lg),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Palette.ink,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _validateSession(best.muscles as List<MuscleGroup>),
              child: const Text('Valider cette séance'),
            ),
          ],
        ),
      ),
    );
  }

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

  /// Enregistrement direct, sans confirmation : le message affiché ensuite
  /// permet d'annuler. La feuille ne s'ouvre que si l'utilisateur a demandé
  /// à préciser la nature de l'entraînement.
  void _validateSession(List<MuscleGroup> muscles) {
    if (ref.read(settingsProvider).tracksTrainingType) {
      showSessionSheet(context, muscles: muscles);
      return;
    }
    final now = DateTime.now();
    recordSession(
      context,
      ref,
      WorkoutSession(
        id: now.microsecondsSinceEpoch.toString(),
        date: now,
        muscles: muscles,
      ),
    );
  }
}
