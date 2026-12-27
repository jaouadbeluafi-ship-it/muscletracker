/// Fiche détaillée d'un groupe musculaire.
///
/// Strictement en lecture seule : l'ouvrir ne modifie jamais les données.
library;

import 'package:flutter/material.dart';

import '../../core/language.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/recovery.dart';

class MuscleDetailSheet extends StatelessWidget {
  const MuscleDetailSheet({
    super.key,
    required this.status,
  });

  final MuscleStatus status;

  @override
  Widget build(BuildContext context) {
    final color = status.color;

    return Padding(
      padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xl),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(status.muscle.displayName,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Insets.lg),

            SizedBox(
              width: 156,
              height: 156,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: status.progress,
                      strokeWidth: 14,
                      strokeCap: StrokeCap.round,
                      valueColor: AlwaysStoppedAnimation(color),
                      backgroundColor: Palette.line,
                    ),
                  ),
                  Text(tr('${status.availabilityPercent} %', '${status.availabilityPercent}%'),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: Palette.readable(color),
                          )),
                ],
              ),
            ),

            const SizedBox(height: Insets.md),
            Text(status.state.title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: Palette.readable(color))),
            const SizedBox(height: 4),
            Text(status.state.advice,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),

            const SizedBox(height: Insets.lg),
            _row(context, tr('Dernière séance', 'Last workout'),
                status.lastTrained == null ? tr('Jamais', 'Never') : Formatters.dateAndTime(status.lastTrained!)),
            _row(context, tr('Temps écoulé', 'Time since'), Formatters.elapsed(status.hoursSince)),
            if (status.state == RecoveryState.neglected && status.hoursSince != null)
              _row(context, tr('Désentraînement', 'Without training'),
                  tr('${(status.hoursSince! / 24).round()} jours sans stimulus', '${(status.hoursSince! / 24).round()} days')),
            if (status.readyDate != null)
              _row(context, tr('Repos jusqu’à', 'Rest until'),
                  Formatters.readyAt(status.readyDate!, DateTime.now())),

          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            Text(value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    )),
          ],
        ),
      );
}
