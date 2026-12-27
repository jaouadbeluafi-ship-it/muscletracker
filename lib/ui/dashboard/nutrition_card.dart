/// Carte des apports nutritionnels, en bas de l'écran d'accueil.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../domain/nutrition.dart';
import '../../state/app_state.dart';

class NutritionCard extends ConsumerStatefulWidget {
  const NutritionCard({super.key});

  @override
  ConsumerState<NutritionCard> createState() => _NutritionCardState();
}

enum _Macro { protein, carbs, fat }

class _NutritionCardState extends ConsumerState<NutritionCard> {
  _Macro _tab = _Macro.protein;

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(nutritionProvider);
    final settings = ref.watch(settingsProvider);

    // Sans âge, taille ni poids, tout chiffre serait inventé : on le dit.
    if (plan == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Apports journaliers',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                'Renseignez âge, taille et poids dans les réglages pour obtenir vos besoins.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    }

    final examples = switch (_tab) {
      _Macro.protein => NutritionCalculator.proteinExamples(plan.proteinGrams),
      _Macro.carbs => NutritionCalculator.carbExamples(plan.carbGrams),
      _Macro.fat => NutritionCalculator.fatExamples(plan.fatGrams),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text('Apports journaliers',
                      style: Theme.of(context).textTheme.titleSmall),
                ),
                DropdownButton<DietGoal>(
                  value: settings.dietGoal,
                  underline: const SizedBox.shrink(),
                  isDense: true,
                  alignment: Alignment.centerRight,
                  style: Theme.of(context).textTheme.labelMedium,
                  items: [
                    for (final goal in DietGoal.values)
                      DropdownMenuItem(
                          value: goal,
                          alignment: Alignment.centerRight,
                          child: Text(goal.title)),
                  ],
                  onChanged: (goal) {
                    if (goal == null) return;
                    ref.read(settingsProvider.notifier)
                        .update(settings.copyWith(dietGoal: goal));
                  },
                ),
              ],
            ),
            Text(settings.dietGoal.description,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text('${plan.targetCalories} kcal par jour · maintenance estimée '
                '${plan.maintenanceCalories} kcal',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: Insets.md),

            _bar(context, 'Protéines', plan.proteinGrams, plan.proteinCalories,
                Palette.protein, plan.targetCalories),
            _bar(context, 'Glucides', plan.carbGrams, plan.carbCalories,
                Palette.carbs, plan.targetCalories),
            _bar(context, 'Lipides', plan.fatGrams, plan.fatCalories,
                Palette.fat, plan.targetCalories),

            const SizedBox(height: Insets.sm),
            Text('Soit ${plan.proteinPerKg.toStringAsFixed(1)} g de protéines par kilo.',
                style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: Insets.md),

            SegmentedButton<_Macro>(
              expandedInsets: EdgeInsets.zero,
              segments: const [
                ButtonSegment(value: _Macro.protein, label: Text('Protéines')),
                ButtonSegment(value: _Macro.carbs, label: Text('Glucides')),
                ButtonSegment(value: _Macro.fat, label: Text('Lipides')),
              ],
              selected: {_tab},
              showSelectedIcon: false,
              onSelectionChanged: (value) => setState(() => _tab = value.first),
            ),

            const SizedBox(height: Insets.sm),
            Text(
              'Chaque ligne couvre à elle seule le besoin quotidien — '
              'ce sont des équivalences, pas une addition.',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: Insets.sm),

            for (final example in examples)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        example.note == null
                            ? example.food
                            : '${example.food} (${example.note})',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    Text('${example.grams} g',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            )),
                  ],
                ),
              ),

            const SizedBox(height: Insets.md),
            Text(
              'Estimation issue de l\'équation de Mifflin-St Jeor : marge d\'erreur '
              'd\'environ 10 %. Ajustez selon l\'évolution réelle de votre poids sur '
              'trois à quatre semaines. En cas de pathologie rénale, hépatique, de '
              'diabète ou de grossesse, demandez l\'avis d\'un professionnel de santé.',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, String label, int grams, int kcal,
          Color color, int total) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodyMedium),
                Text('$grams g · $kcal kcal',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(
                value: total > 0 ? kcal / total : 0,
                minHeight: 10,
                backgroundColor: Palette.line,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ],
        ),
      );
}
