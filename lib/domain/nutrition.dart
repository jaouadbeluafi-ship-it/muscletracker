/// Calcul des besoins nutritionnels pour la prise de muscle.
///
/// ───────────────────────────────────────────────────────────────────────────
/// BASE SCIENTIFIQUE ET LIMITES
///
/// Le calcul se déroule en quatre temps :
///
///   1. Métabolisme de base — équation de Mifflin-St Jeor, la plus fiable
///      des formules prédictives d'usage courant. Marge d'erreur d'environ
///      10 % sur un individu donné.
///   2. Dépense totale — multiplication par un facteur d'activité, choisi
///      selon la fréquence d'entraînement et l'activité professionnelle.
///   3. Surplus énergétique — 8 %. Entre 5 et 15 %, un surplus plus grand
///      ajoute surtout du gras (Helms, 2023).
///   4. Répartition des macronutriments — protéines et lipides fixés par
///      kilogramme de poids, glucides en complément.
///
/// Repères retenus :
///   • Protéines — 1,6 à 2,2 g/kg/jour. Les méta-analyses situent le plateau
///     du bénéfice autour de 1,6 g/kg ; au-delà de 2,2 g/kg, aucun gain
///     supplémentaire démontré chez le sportif sain.
///   • Lipides — au moins 0,8 g/kg, pour la production hormonale et
///     l'absorption des vitamines liposolubles.
///   • Glucides — le reste de l'apport énergétique. Ils alimentent le travail
///     de force et reconstituent le glycogène.
///
/// CE QUE CE CALCUL N'EST PAS : un avis diététique personnalisé. Les besoins
/// réels varient selon la génétique, la composition corporelle, l'état de
/// santé et les traitements en cours. En cas de pathologie rénale, hépatique,
/// de diabète, de grossesse ou de trouble du comportement alimentaire, ces
/// chiffres ne s'appliquent pas : seul un professionnel de santé peut établir
/// des recommandations valables.
///
/// La méthode la plus fiable reste l'observation : ajuster selon l'évolution
/// réelle du poids et des performances sur trois à quatre semaines.
/// ───────────────────────────────────────────────────────────────────────────
library;

import 'dart:math' as math;

import '../core/language.dart';
import 'user_profile.dart';

/// Objectif alimentaire. Les coefficients suivent les repères usuels :
/// déficit modéré en sèche (perte d'environ 0,5 % du poids par semaine, ce
/// qui préserve la masse maigre), surplus léger en prise de masse. Les
/// protéines montent en sèche, où elles protègent le muscle malgré le
/// déficit énergétique.
enum DietGoal {
  cut('cut', 'Sèche', 0.82, 0.2,
      'Déficit modéré : perdre du gras en préservant le muscle.',
      'Cut', 'Moderate deficit: lose fat while keeping your muscle.'),
  maintain('maintain', 'Maintien', 1.00, 0.0,
      'Stabiliser le poids et progresser à composition constante.',
      'Maintain', 'Hold your weight steady while you keep getting stronger.'),
  bulk('bulk', 'Prise de masse', 1.08, 0.0,
      'Surplus léger : construire du muscle en limitant la prise de gras.',
      'Bulk', 'Small surplus: build muscle while keeping fat gain low.');

  const DietGoal(this.id, this._french, this.calorieFactor, this.proteinBonus,
      this._frenchDescription, this._english, this._englishDescription);

  final String id;
  final String _french, _frenchDescription, _english, _englishDescription;
  final double calorieFactor;

  String get title => tr(_french, _english);
  String get description => tr(_frenchDescription, _englishDescription);

  /// Grammes de protéines par kilo ajoutés à la base.
  final double proteinBonus;

  static DietGoal fromId(String? id) =>
      values.firstWhere((g) => g.id == id, orElse: () => DietGoal.bulk);
}

/// Résultat du calcul, en grammes et kilocalories par jour.
class NutritionPlan {
  const NutritionPlan({
    required this.basalCalories,
    required this.maintenanceCalories,
    required this.targetCalories,
    required this.proteinGrams,
    required this.fatGrams,
    required this.carbGrams,
    required this.proteinPerKg,
  });

  final int basalCalories;
  final int maintenanceCalories;
  final int targetCalories;
  final int proteinGrams;
  final int fatGrams;
  final int carbGrams;
  final double proteinPerKg;

  int get proteinCalories => proteinGrams * 4;
  int get fatCalories => fatGrams * 9;
  int get carbCalories => carbGrams * 4;
}

/// Équivalence concrète : « 150 g de protéines ≈ 480 g de blanc de poulet ».
class FoodEquivalent {
  const FoodEquivalent({
    required this.food,
    required this.grams,
    this.note,
  });

  final String food;
  final int grams;

  /// Précision utile, par exemple le poids une fois cuit.
  final String? note;
}

abstract final class NutritionCalculator {
  /// Pas d'objectif de calories avant 18 ans : la croissance change tout.
  static const int adultAge = 18;

  /// En dessous de cet indice de masse corporelle, un déficit serait risqué.
  static const double _minimumBmiForCut = 18.5;

  static bool isMinor(UserProfile p) => p.age != null && p.age! < adultAge;

  /// Objectif réellement appliqué : pas de sèche en cas de poids trop bas.
  static DietGoal safeGoal(UserProfile p, DietGoal goal) {
    final h = p.heightCm, w = p.weightKg;
    if (goal != DietGoal.cut || h == null || w == null || h < 100) return goal;
    final bmi = w / ((h / 100) * (h / 100));
    return bmi < _minimumBmiForCut ? DietGoal.maintain : goal;
  }

  /// Niveau d'activité, hors séances de musculation déjà comptées.
  static double _activityFactor(int sessionsPerWeek) {
    return switch (sessionsPerWeek) {
      <= 1 => 1.35,
      2 || 3 => 1.45,
      4 || 5 => 1.60,
      _ => 1.72,
    };
  }

  /// Métabolisme de base — équation de Mifflin-St Jeor.
  ///
  /// Sans sexe renseigné, la moyenne des deux constantes est utilisée, ce qui
  /// évite d'imposer une hypothèse à l'utilisateur.
  static double _basalMetabolicRate({
    required double weightKg,
    required double heightCm,
    required int age,
    required BiologicalSex sex,
  }) {
    final core = 10 * weightKg + 6.25 * heightCm - 5 * age;
    return switch (sex) {
      BiologicalSex.male => core + 5,
      BiologicalSex.female => core - 161,
      BiologicalSex.unspecified => core - 78,
    };
  }

  /// Calcule le plan nutritionnel, ou `null` si le profil est incomplet :
  /// mieux vaut ne rien afficher qu'un chiffre bâti sur des valeurs inventées.
  static NutritionPlan? calculate({
    required UserProfile profile,
    required int sessionsPerWeek,
    DietGoal goal = DietGoal.bulk,
  }) {
    final weight = profile.weightKg;
    final height = profile.heightCm;
    final age = profile.age;
    if (weight == null || height == null || age == null) return null;
    if (weight < 30 || height < 100 || age < adultAge || age > 100) return null;

    final bmr = _basalMetabolicRate(
      weightKg: weight,
      heightCm: height,
      age: age,
      sex: profile.sex,
    );

    final maintenance = bmr * _activityFactor(sessionsPerWeek);

    goal = safeGoal(profile, goal);
    // Jamais sous le métabolisme de base.
    final target = math.max(maintenance * goal.calorieFactor, bmr);

    // Protéines : le pratiquant avancé, plus proche de son plafond, tire
    // parti d'un apport un peu plus élevé.
    final proteinPerKg = switch (profile.experience) {
          TrainingExperience.beginner => 1.6,
          TrainingExperience.intermediate => 1.8,
          TrainingExperience.advanced => 2.0,
        } +
        goal.proteinBonus;

    final proteinGrams = weight * proteinPerKg;
    // En sèche les lipides descendent, sans passer sous le seuil hormonal.
    final fatGrams = weight * (goal == DietGoal.cut ? 0.8 : 0.9);

    final remaining = target - proteinGrams * 4 - fatGrams * 9;
    // Plancher de sécurité : sous ce seuil, la qualité des séances chute.
    final carbFloor = weight * (goal == DietGoal.cut ? 1.5 : 2.0);
    final carbGrams = (remaining / 4).clamp(carbFloor, double.infinity);

    return NutritionPlan(
      basalCalories: bmr.round(),
      maintenanceCalories: maintenance.round(),
      targetCalories: (proteinGrams * 4 + fatGrams * 9 + carbGrams * 4).round(),
      proteinGrams: proteinGrams.round(),
      fatGrams: fatGrams.round(),
      carbGrams: carbGrams.round(),
      proteinPerKg: proteinPerKg,
    );
  }

  // -- Équivalences concrètes -----------------------------------------------
  //
  // Valeurs pour 100 g d'aliment, issues des tables de composition usuelles.
  // Objectif : rendre les grammes parlants, pas remplacer une pesée précise.

  static List<FoodEquivalent> proteinExamples(int grams) => [
        FoodEquivalent(food: tr('blanc de poulet', 'chicken breast'), grams: (grams / 0.31).round(), note: tr('cuit', 'cooked')),
        FoodEquivalent(food: tr('œufs entiers', 'eggs'), grams: (grams / 0.126).round(), note: tr('environ ${(grams / 0.126 / 55).round()} œufs', 'about ${(grams / 0.126 / 55).round()} large')),
        FoodEquivalent(food: tr('thon au naturel', 'tuna canned in water'), grams: (grams / 0.26).round(), note: tr('égoutté', 'drained')),
        FoodEquivalent(food: tr('lentilles', 'lentils'), grams: (grams / 0.09).round(), note: tr('cuites', 'cooked')),
        // Produit laitier maigre courant dans chaque pays.
        L10n.english
            ? FoodEquivalent(food: 'nonfat Greek yogurt', grams: (grams / 0.10).round())
            : FoodEquivalent(food: 'fromage blanc 0 %', grams: (grams / 0.08).round()),
      ];

  static List<FoodEquivalent> carbExamples(int grams) => [
        FoodEquivalent(food: tr('riz blanc', 'white rice'), grams: (grams / 0.78).round(), note: tr('cru, soit ${(grams / 0.28).round()} g cuit', 'dry, or ${Units.food((grams / 0.28).round())} cooked')),
        FoodEquivalent(food: tr('pâtes', 'pasta'), grams: (grams / 0.75).round(), note: tr('crues, soit ${(grams / 0.25).round()} g cuites', 'dry, or ${Units.food((grams / 0.25).round())} cooked')),
        FoodEquivalent(food: tr('pommes de terre', 'potatoes'), grams: (grams / 0.17).round(), note: tr('cuites', 'cooked')),
        FoodEquivalent(food: tr('pain complet', 'whole-wheat bread'), grams: (grams / 0.45).round()),
        FoodEquivalent(food: tr('flocons d\'avoine', 'rolled oats'), grams: (grams / 0.60).round(), note: tr('crus', 'dry')),
      ];

  static List<FoodEquivalent> fatExamples(int grams) => [
        FoodEquivalent(food: tr('huile d\'olive', 'olive oil'), grams: (grams / 1.0).round(), note: tr('environ ${(grams / 10).round()} cuillères à soupe', 'about ${(grams / 13.5).round()} tablespoons')),
        FoodEquivalent(food: tr('amandes', 'almonds'), grams: (grams / 0.50).round()),
        FoodEquivalent(food: tr('avocat', 'avocado'), grams: (grams / 0.15).round(), note: tr('environ ${(grams / 0.15 / 200).toStringAsFixed(1)} avocat', 'about ${(grams / 0.15 / 200).toStringAsFixed(1)} whole')),
        FoodEquivalent(food: tr('beurre de cacahuète', 'peanut butter'), grams: (grams / 0.50).round()),
        FoodEquivalent(food: tr('saumon', 'salmon'), grams: (grams / 0.13).round(), note: tr('cuit', 'cooked')),
      ];
}
