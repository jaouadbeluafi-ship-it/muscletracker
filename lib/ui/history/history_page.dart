/// Historique : toutes les séances, de la plus récente à la plus ancienne.
/// Toucher une séance ouvre sa correction.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import 'session_sheet.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final tracksCardio = ref.watch(settingsProvider).tracksCardio;

    final entries = <({DateTime date, Object item})>[
      for (final s in ref.watch(sessionsProvider)) (date: s.date, item: s),
      if (tracksCardio)
        for (final c in ref.watch(cardioProvider)) (date: c.date, item: c),
    ]..sort((a, b) => b.date.compareTo(a.date));

    final rows = <Widget>[];
    String? month;
    for (final entry in entries) {
      final label = Formatters.monthYear(entry.date);
      if (label != month) {
        month = label;
        rows.add(Padding(
          padding: EdgeInsets.only(top: rows.isEmpty ? 0 : Insets.lg, bottom: Insets.sm),
          child: Text(label, style: text.titleSmall),
        ));
      }
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: Insets.sm),
        child: switch (entry.item) {
          final WorkoutSession s => _SessionTile(s),
          final CardioEntry c => _CardioTile(c),
          _ => const SizedBox.shrink(),
        },
      ));
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: pagePadding(context),
        children: [
          Text(tr('Historique', 'History'), style: text.headlineLarge),
          const SizedBox(height: 4),
          Text(
            entries.isEmpty
                ? tr('Vos séances apparaîtront ici.', 'Your workouts will show up here.')
                : tr('Touchez une séance pour la corriger ou la supprimer.', 'Tap a workout to edit or delete it.'),
            style: text.bodySmall,
          ),
          const SizedBox(height: Insets.md),
          FilledButton(
            onPressed: () => showSessionSheet(context),
            child: Text(tr('Ajouter une séance', 'Add a workout')),
          ),
          const SizedBox(height: Insets.lg),
          ...rows,
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile(this.session);
  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: () => showSessionSheet(context, session: session),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.md, Insets.md, Insets.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Formatters.dayAndTime(session.date), style: text.bodySmall),
                    const SizedBox(height: 2),
                    Text(session.muscles.map((m) => m.displayName).join(', '),
                        style: text.labelMedium),
                  ],
                ),
              ),
              const SizedBox(width: Insets.sm),
              const Icon(Icons.edit_outlined, size: 20, color: Palette.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardioTile extends ConsumerWidget {
  const _CardioTile(this.entry);
  final CardioEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Insets.lg, 6, 4, 6),
        child: Row(
          children: [
            const Icon(Icons.favorite_rounded, size: 18, color: Palette.ink),
            const SizedBox(width: Insets.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Formatters.dayAndTime(entry.date), style: text.bodySmall),
                  Text('Cardio', style: text.labelMedium),
                ],
              ),
            ),
            IconButton(
              tooltip: tr('Supprimer', 'Delete'),
              icon: const Icon(Icons.close_rounded, size: 20, color: Palette.muted),
              onPressed: () {
                final store = ref.read(cardioProvider.notifier)..remove(entry.id);
                showUndo(ScaffoldMessenger.of(context), tr('Cardio supprimé', 'Cardio deleted'),
                    () => store.put(entry));
              },
            ),
          ],
        ),
      ),
    );
  }
}
