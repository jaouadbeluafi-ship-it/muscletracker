/// Assiette du jour : calories, macronutriments, équivalents concrets et
/// compléments.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/language.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/nutrition.dart';
import '../../state/app_state.dart';
import '../settings/settings_page.dart';
import 'supplement_card.dart';

enum _Macro {
  protein('Protéines', 'Protein', Palette.protein),
  carbs('Glucides', 'Carbs', Palette.carbs),
  fat('Lipides', 'Fat', Palette.fat);

  const _Macro(this._french, this._english, this.color);
  final String _french, _english;
  String get title => tr(_french, _english);
  final Color color;

  int grams(NutritionPlan p) => switch (this) {
        protein => p.proteinGrams,
        carbs => p.carbGrams,
        fat => p.fatGrams,
      };

  int calories(NutritionPlan p) => switch (this) {
        protein => p.proteinCalories,
        carbs => p.carbCalories,
        fat => p.fatCalories,
      };

  List<FoodEquivalent> examples(NutritionPlan p) => switch (this) {
        protein => NutritionCalculator.proteinExamples(p.proteinGrams),
        carbs => NutritionCalculator.carbExamples(p.carbGrams),
        fat => NutritionCalculator.fatExamples(p.fatGrams),
      };
}

class PlatePage extends ConsumerStatefulWidget {
  const PlatePage({super.key});

  @override
  ConsumerState<PlatePage> createState() => _PlatePageState();
}

class _PlatePageState extends ConsumerState<PlatePage> {
  _Macro _macro = _Macro.protein;

  void _pick(_Macro macro) {
    HapticFeedback.selectionClick();
    setState(() => _macro = macro);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final plan = ref.watch(nutritionProvider);
    final settings = ref.watch(settingsProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: pagePadding(context),
        children: [
          Text(tr('Votre assiette du jour', 'What to eat today'), style: text.headlineSmall),
          const SizedBox(height: Insets.md),
          if (NutritionCalculator.isMinor(settings.profile))
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Insets.lg),
                child: Text(
                  tr('Avant 18 ans, nous n’affichons pas d’objectif de calories. '
                          'Un médecin ou un diététicien peut vous guider.',
                      'We don’t show calorie targets for anyone under 18. A doctor '
                          'or dietitian can guide you.'),
                  style: text.bodyMedium,
                ),
              ),
            )
          else if (plan == null)
            _missingProfile(context)
          else ...[
            _goal(settings),
            if (NutritionCalculator.safeGoal(settings.profile, settings.dietGoal) !=
                settings.dietGoal) ...[
              const SizedBox(height: Insets.sm),
              Text(
                tr('Votre poids est déjà bas pour votre taille : nous affichons le '
                        'maintien. Parlez-en à un médecin avant toute sèche.',
                    'Your weight is already low for your height, so we’re showing '
                        'maintenance. Talk to a doctor before cutting.'),
                style: text.bodySmall?.copyWith(color: Palette.danger),
              ),
            ],
            const SizedBox(height: Insets.lg),
            Center(child: _plate(plan)),
            const SizedBox(height: Insets.lg),
            Row(
              children: [
                for (final macro in _Macro.values) ...[
                  if (macro != _Macro.values.first) const SizedBox(width: Insets.sm),
                  Expanded(child: _tab(macro, plan)),
                ],
              ],
            ),
            const SizedBox(height: Insets.md),
            _foods(plan),
          ],
          const SizedBox(height: Insets.md),
          // Dosages établis chez l'adulte.
          if (!NutritionCalculator.isMinor(settings.profile)) const SupplementCard(),
          if (plan != null) ...[
            const SizedBox(height: Insets.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                tr(
                    'Maintien estimé : ${plan.maintenanceCalories} kcal par jour. '
                    'Estimation issue de l\'équation de Mifflin-St Jeor : marge d\'erreur '
                    'd\'environ 10 %. Ajustez selon l\'évolution réelle de votre poids sur '
                    'trois à quatre semaines. En cas de pathologie rénale, hépatique, de '
                    'diabète ou de grossesse, demandez l\'avis d\'un professionnel de santé.',
                    'Estimated maintenance: ${Formatters.calories(plan.maintenanceCalories)} '
                    'calories a day. This uses the Mifflin-St Jeor equation, which can be '
                    'off by about 10%. Adjust based on how your weight actually changes '
                    'over three to four weeks. If you have kidney or liver disease or '
                    'diabetes, or if you’re pregnant, talk to a health professional first.'),
                style: text.labelSmall,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Sans âge, taille ni poids, tout chiffre serait inventé : on le dit.
  Widget _missingProfile(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('Indiquez votre âge, votre taille et votre poids pour connaître '
                'vos besoins.', 'Add your age, height, and weight to see how much you need.'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: Insets.md),
              FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
                ),
                child: Text(tr('Compléter mon profil', 'Complete my profile')),
              ),
            ],
          ),
        ),
      );

  Widget _goal(Settings settings) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(23),
          ),
          child: DropdownButton<DietGoal>(
            value: settings.dietGoal,
            underline: const SizedBox.shrink(),
            borderRadius: BorderRadius.circular(18),
            style: text.labelMedium,
            iconEnabledColor: Palette.ink,
            items: [
              for (final goal in DietGoal.values)
                DropdownMenuItem(value: goal, child: Text(goal.title)),
            ],
            onChanged: (goal) {
              if (goal == null) return;
              ref
                  .read(settingsProvider.notifier)
                  .update(settings.copyWith(dietGoal: goal));
            },
          ),
        ),
        const SizedBox(height: Insets.sm),
        Text(settings.dietGoal.description, style: text.bodySmall),
      ],
    );
  }

  Widget _plate(NutritionPlan plan) {
    const size = 270.0;
    final shares = [for (final m in _Macro.values) m.calories(plan)];

    return GestureDetector(
      onTapUp: (details) {
        final offset = details.localPosition - const Offset(size / 2, size / 2);
        if (offset.distance > size / 2) return;
        var angle = math.atan2(offset.dy, offset.dx) + math.pi / 2;
        if (angle < 0) angle += 2 * math.pi;
        final total = shares.fold(0, (a, b) => a + b);
        var end = 0.0;
        for (final (i, share) in shares.indexed) {
          end += share / total * 2 * math.pi;
          if (angle <= end) return _pick(_Macro.values[i]);
        }
      },
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _PlatePainter(shares: shares, selected: _macro.index),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(Formatters.calories(plan.targetCalories),
                  style: Theme.of(context).textTheme.headlineLarge),
              Text(tr('kcal', 'calories'), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(_Macro macro, NutritionPlan plan) {
    final text = Theme.of(context).textTheme;
    final active = macro == _macro;
    final color = active ? Colors.white : Palette.ink;

    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? Palette.ink : Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _pick(macro),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(radius: 4, backgroundColor: macro.color),
                    const SizedBox(width: 5),
                    Text(macro.title,
                        style: text.labelMedium?.copyWith(fontSize: 13.5, color: color)),
                  ],
                ),
                Text('${macro.grams(plan)} g',
                    style: text.titleSmall?.copyWith(color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _foods(NutritionPlan plan) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('L’équivalent dans l’assiette', 'What that looks like in food'), style: text.titleSmall),
            const SizedBox(height: 2),
            Text(
              tr('Chaque ligne couvre à elle seule toute la journée. '
              'Ce sont des équivalences, pas une addition.', 'Each line covers your whole day on its own. '
                  'These are alternatives, not a meal plan.'),
              style: text.labelSmall,
            ),
            const SizedBox(height: Insets.sm),
            for (final example in _macro.examples(plan))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 78,
                      child: Text(Units.food(example.grams), style: text.labelMedium),
                    ),
                    Expanded(
                      child: Text(
                        example.note == null
                            ? example.food
                            : '${example.food}, ${example.note}',
                        style: text.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            if (_macro == _Macro.protein) ...[
              const SizedBox(height: Insets.sm),
              Text(
                  L10n.imperial
                      ? tr(
                          'Soit ${(plan.proteinPerKg / Units.poundsPerKilo).toStringAsFixed(1).replaceAll('.', ',')} g '
                              'de protéines par livre de poids.',
                          'That’s ${(plan.proteinPerKg / Units.poundsPerKilo).toStringAsFixed(1)} g '
                              'of protein per pound of body weight.')
                      : tr(
                          'Soit ${plan.proteinPerKg.toStringAsFixed(1).replaceAll('.', ',')} g '
                              'de protéines par kilo de poids.',
                          'That’s ${plan.proteinPerKg.toStringAsFixed(1)} g '
                              'of protein per kilogram of body weight.'),
                  style: text.labelSmall),
            ],
          ],
        ),
      ),
    );
  }
}

/// Une assiette vue de dessus, partagée selon les calories de chaque
/// macronutriment. La part choisie est pleine, les autres s'effacent.
class _PlatePainter extends CustomPainter {
  _PlatePainter({required this.shares, required this.selected});

  final List<int> shares;
  final int selected;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;

    canvas.drawCircle(
      center.translate(0, 10),
      radius - 4,
      Paint()
        ..color = const Color(0x2424334F)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawCircle(center, radius, Paint()..color = Colors.white);
    canvas.drawCircle(center, radius - 9, Paint()..color = const Color(0xFFF1F4F8));

    const hole = 0.46;
    final outer = radius - 16;
    final inner = radius * hole;
    final total = shares.fold(0, (a, b) => a + b);
    if (total == 0) return;

    var start = -math.pi / 2;
    for (final (i, share) in shares.indexed) {
      final sweep = share / total * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: (outer + inner) / 2),
        start + 0.015,
        sweep - 0.03,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = outer - inner
          ..color = Color.lerp(const Color(0xFFF1F4F8), _Macro.values[i].color,
              i == selected ? 1 : 0.42)!,
      );
      start += sweep;
    }
    canvas.drawCircle(center, inner - 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PlatePainter old) =>
      old.selected != selected || old.shares.join() != shares.join();
}
