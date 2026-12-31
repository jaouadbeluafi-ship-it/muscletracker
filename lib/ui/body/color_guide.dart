/// Ce que disent les couleurs : le guide complet, et sa version courte
/// affichée tant qu'aucune séance n'est enregistrée.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language.dart';
import '../../core/theme.dart';
import '../../domain/recovery.dart';
import '../../state/app_state.dart';

Future<void> showColorGuide(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _ColorGuide(),
    );

String _shortName(RecoveryState state) => switch (state) {
      RecoveryState.fatigued => tr('Repos', 'Rest'),
      RecoveryState.recovering => tr('Récupère', 'Recovering'),
      RecoveryState.ready => tr('Prêt', 'Ready'),
      RecoveryState.neglected => tr('Délaissé', 'Overdue'),
    };

class _ColorGuide extends ConsumerWidget {
  const _ColorGuide();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(settingsProvider);
    final days = settings.neglectDays;

    String meaning(RecoveryState state) => switch (state) {
          RecoveryState.fatigued => tr('Travaillé récemment. Laissez-le récupérer.',
              'Trained recently. Let it recover.'),
          RecoveryState.recovering => tr('Il récupère. Mieux vaut encore attendre.',
              'Still recovering. Better to wait.'),
          RecoveryState.ready =>
            tr('Vous pouvez l’entraîner.', 'Good to train.'),
          RecoveryState.neglected => tr(
              'Prêt aussi, mais sans séance depuis plus de $days jours. '
                  'À reprendre en priorité.',
              'Also ready, but not trained in over $days days. Put it first.'),
        };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('Ce que disent les couleurs', 'What the colors mean'),
              style: text.titleLarge),
          const SizedBox(height: Insets.md),
          for (final state in RecoveryState.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: state.color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_shortName(state), style: text.labelLarge),
                        Text(meaning(state), style: text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: Insets.sm),
          const Divider(height: Insets.lg),
          const ContrastSwitch(),
        ],
      ),
    );
  }
}

/// Proposé dans le guide autant que dans les réglages : c'est ici qu'on
/// s'aperçoit que deux couleurs se ressemblent.
class ContrastSwitch extends ConsumerWidget {
  const ContrastSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(settingsProvider);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: settings.colorBlindSafe,
      onChanged: (v) => ref
          .read(settingsProvider.notifier)
          .update(settings.copyWith(colorBlindSafe: v)),
      title: Text(tr('Couleurs pour daltoniens', 'Color-blind friendly colors'),
          style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
      subtitle: Text(
          tr('Le vert devient bleu clair, plus facile à distinguer du rouge.',
              'Green becomes light blue, easier to tell from red.'),
          style: text.bodySmall),
    );
  }
}

/// Version courte, à la place du curseur tant qu'il n'y a rien à projeter.
class ColorKey extends StatelessWidget {
  const ColorKey({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => showColorGuide(context),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                    tr('Ce que disent les couleurs', 'What the colors mean'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge),
              ),
              const Icon(Icons.info_outline_rounded,
                  size: 20, color: Palette.muted),
            ],
          ),
          Row(
            children: [
              for (final (i, state) in RecoveryState.values.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 26,
                        decoration: BoxDecoration(
                          color: state.color,
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      const SizedBox(height: 5),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_shortName(state),
                            maxLines: 1,
                            style: text.labelSmall?.copyWith(color: Palette.ink)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
