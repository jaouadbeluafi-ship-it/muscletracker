/// Fiche détaillée d'un groupe musculaire.
///
/// Strictement en lecture seule : l'ouvrir ne modifie jamais les données.
library;

import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/recovery.dart';

class MuscleDetailSheet extends StatelessWidget {
  const MuscleDetailSheet({
    super.key,
    required this.status,
    required this.onStart,
    this.showsSuggestion = true,
  });

  final MuscleStatus status;
  final VoidCallback onStart;

  /// Réglage « Suggérer une séance type » : quand il est désactivé,
  /// la fiche reste purement informative.
  final bool showsSuggestion;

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
              width: 132,
              height: 132,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: status.progress,
                      strokeWidth: 10,
                      strokeCap: StrokeCap.round,
                      valueColor: AlwaysStoppedAnimation(color),
                      backgroundColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                    ),
                  ),
                  Text('${status.availabilityPercent} %',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: color,
                            fontWeight: FontWeight.bold,
                          )),
                ],
              ),
            ),

            const SizedBox(height: Insets.md),
            Text(status.state.title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: color)),
            const SizedBox(height: 4),
            Text(status.state.advice,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),

            const SizedBox(height: Insets.lg),
            _row(context, 'Dernière séance',
                status.lastTrained == null ? 'Jamais' : Formatters.dateAndTime(status.lastTrained!)),
            _row(context, 'Temps écoulé', Formatters.elapsed(status.hoursSince)),
            _row(context, 'Disponibilité', '${status.availabilityPercent} %'),
            if (status.state == RecoveryState.neglected && status.hoursSince != null)
              _row(context, 'Désentraînement',
                  '${(status.hoursSince! / 24).round()} jours sans stimulus'),
            if (status.readyDate != null)
              _row(context, 'Disponible dans',
                  Formatters.elapsed(
                      status.readyDate!.difference(DateTime.now()).inMinutes / 60)),

            const SizedBox(height: Insets.lg),
            if (!showsSuggestion)
              Padding(
                padding: const EdgeInsets.only(bottom: Insets.md),
                child: Text(
                  'Les suggestions de séance sont désactivées dans les réglages.',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Commencer la séance'),
            ),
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
