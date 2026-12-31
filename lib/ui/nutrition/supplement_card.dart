/// Carte de suivi des compléments, dans l'onglet Assiette.
///
/// Répond d'un coup d'œil à la seule question qui se pose vraiment :
/// « est-ce que j'ai pris ma créatine aujourd'hui ? » Un appui coche,
/// un appui de plus décoche — aucun sous-menu sur le trajet.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language.dart';
import '../../core/theme.dart';
import '../../domain/supplement.dart';
import '../../state/app_state.dart';

Color evidenceColor(EvidenceLevel level) => switch (level) {
      EvidenceLevel.strong => const Color(0xFF0A7A54),
      EvidenceLevel.moderate => const Color(0xFF9A5B00),
      EvidenceLevel.weak => Palette.muted,
    };

Widget _limit(BuildContext context, Supplement item) => Text(
      tr('Au-dessus de la limite conseillée : ${item.dailyLimit!.round()} ${item.unit} par jour.',
          'Above the recommended limit of ${item.dailyLimit!.round()} ${item.unit} a day.'),
      style: Theme.of(context)
          .textTheme
          .labelSmall
          ?.copyWith(color: Palette.danger, fontWeight: FontWeight.w600),
    );

class SupplementCard extends ConsumerWidget {
  const SupplementCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(settingsProvider).tracksSupplements) {
      return const SizedBox.shrink();
    }

    final store = ref.watch(supplementsProvider);
    final now = ref.watch(nowProvider);

    if (store.goals.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Compléments alimentaires', 'Supplements'),
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(tr('Choisissez ceux que vous prenez pour les suivre au quotidien.', 'Choose the ones you take to track them every day.'),
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: Insets.md),
              OutlinedButton(
                onPressed: () => _openPicker(context),
                child: Text(tr('Choisir mes compléments', 'Choose my supplements')),
              ),
            ],
          ),
        ),
      );
    }

    final done = store.goals
        .where((g) => store.log.taken(g.id, now) >= g.perDay)
        .length;
    final allDone = done == store.goals.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('Compléments du jour', 'Today’s supplements'),
                    style: Theme.of(context).textTheme.titleSmall),
                Text('$done / ${store.goals.length}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: allDone ? const Color(0xFF0A7A54) : null,
                        )),
              ],
            ),
            Text(
              allDone
                  ? tr("Tout est pris pour aujourd'hui.", 'All done for today.')
                  : tr('Touchez pour cocher. Remise à zéro à minuit.', 'Tap to check off. Resets at midnight.'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: Insets.sm),

            for (final goal in store.goals)
              _row(context, ref, goal, store, now),

            const SizedBox(height: Insets.sm),
            OutlinedButton(
              onPressed: () => _openPicker(context),
              child: Text(tr('Modifier mes compléments', 'Edit my supplements')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, WidgetRef ref, SupplementGoal goal,
      ({List<SupplementGoal> goals, SupplementLog log}) store, DateTime now) {
    final entry = goal.catalogEntry;
    final taken = store.log.taken(goal.id, now);
    final full = taken >= goal.perDay;
    final streak = store.log.streak(goal.id, now, goal.perDay);

    final subtitle = StringBuffer(
        '${goal.dose.toStringAsFixed(goal.dose % 1 == 0 ? 0 : 1)} ${entry?.unit ?? ''}');
    if (goal.perDay > 1) subtitle.write(tr(' × ${goal.perDay} par jour', ' × ${goal.perDay} a day'));
    if (streak > 2) subtitle.write(tr(" · $streak jours d'affilée", ' · $streak days in a row'));

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        ref.read(supplementsProvider.notifier).toggleTaken(goal.id, now);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Icon(full ? Icons.check_circle : Icons.circle_outlined,
                color: full ? Palette.success : Palette.outline,
                size: 28),
            const SizedBox(width: Insets.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry?.name ?? goal.id,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: full
                                ? Theme.of(context).colorScheme.onSurface.withOpacity(0.55)
                                : null,
                          )),
                  Text(subtitle.toString(),
                      style: Theme.of(context).textTheme.labelSmall),
                  if (entry != null && entry.exceeds(goal.dose * goal.perDay))
                    _limit(context, entry),
                ],
              ),
            ),
            if (goal.perDay > 1)
              Text('$taken/${goal.perDay}',
                  style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  void _openPicker(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => const SupplementPicker(),
      );
}

/// Sélection et objectif journalier, dans une seule feuille.
class SupplementPicker extends ConsumerWidget {
  const SupplementPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(supplementsProvider);
    final notifier = ref.read(supplementsProvider.notifier);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      expand: false,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xl),
        children: [
          Text(tr('Mes compléments', 'My supplements'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            tr('Sélectionnez ce que vous prenez, puis ajustez la dose et le nombre '
            'de prises par jour.', 'Select what you take, then set the dose and how many times a day.'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: Insets.md),

          for (final item in Supplement.catalog)
            _entry(context, notifier, store, item),

          const SizedBox(height: Insets.md),
          Text(
            tr('Le niveau de preuve porte sur la force et le muscle. Ce n’est pas un '
            'avis médical. En cas de traitement en cours, de pathologie rénale ou '
            'hépatique, ou de grossesse, demandez l\'avis d\'un professionnel de '
            'santé avant toute supplémentation.', 'Evidence levels are about strength and muscle. This isn’t medical '
                'advice. If you take medication, have kidney or liver disease, or are '
                'pregnant, talk to a health professional before taking any supplement.'),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }

  Widget _entry(BuildContext context, SupplementStore notifier,
      ({List<SupplementGoal> goals, SupplementLog log}) store, Supplement item) {
    final mine = store.goals.where((g) => g.id == item.id).firstOrNull;
    final color = evidenceColor(item.evidence);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              notifier.toggleChoice(item.id);
            },
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(mine != null ? Icons.check_circle : Icons.circle_outlined,
                    color: mine != null ? Palette.accent : Palette.outline,
                    size: 26),
                const SizedBox(width: Insets.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(item.name,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(item.evidence.label,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: color, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(item.description,
                          style: Theme.of(context).textTheme.labelSmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (mine != null && item.exceeds(mine.dose * mine.perDay))
            Padding(
              padding: const EdgeInsets.only(left: 34, top: 6),
              child: _limit(context, item),
            ),
          if (mine != null)
            Padding(
              padding: const EdgeInsets.only(left: 32, top: 10),
              child: Row(
                children: [
                  Text(tr('Dose', 'Dose'), style: Theme.of(context).textTheme.labelSmall),
                  const SizedBox(width: Insets.sm),
                  SizedBox(
                    // Assez large pour « 1000 mg » : une dose tronquée se lit faux.
                    width: 100,
                    child: TextFormField(
                      initialValue: mine.dose.toStringAsFixed(
                          mine.dose % 1 == 0 ? 0 : 1),
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.right,
                      decoration: InputDecoration(
                        isDense: true,
                        suffixText: item.unit,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (v) => notifier.setGoal(item.id,
                          dose: double.tryParse(v.replaceAll(',', '.'))),
                    ),
                  ),
                  const Spacer(),
                  Text(tr('prises/jour', 'times a day'), style: Theme.of(context).textTheme.labelSmall),
                  const SizedBox(width: Insets.sm),
                  SizedBox(
                    width: 52,
                    child: TextFormField(
                      initialValue: '${mine.perDay}',
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.right,
                      decoration: const InputDecoration(
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) =>
                          notifier.setGoal(item.id, perDay: int.tryParse(v)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
