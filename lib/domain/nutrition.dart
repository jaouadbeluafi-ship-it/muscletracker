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
///   3. Surplus énergétique — un excédent modéré (10 à 15 %) suffit à la
///      prise de muscle. Au-delà, le gain supplémentaire est surtout adipeux.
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

import 'training_type.dart';
import 'user_profile.dart';

/// Objectif alimentaire. Les coefficients suivent les repères usuels :
/// déficit modéré en sèche (perte d'environ 0,5 % du poids par semaine, ce
/// qui préserve la masse maigre), surplus léger en prise de masse. Les
/// protéines montent en sèche, où elles protègent le muscle malgré le
/// déficit énergétique.
enum DietGoal {
  cut('cut', 'Sèche', 0.82, 0.35,
      'Déficit modéré : perdre du gras en préservant le muscle.'),
  maintain('maintain', 'Maintien', 1.00, 0.0,
      'Stabiliser le poids et progresser à composition constante.'),
  bulk('bulk', 'Prise de masse', 1.12, 0.0,
      'Surplus léger : construire du muscle en limitant la prise de gras.');

  const DietGoal(this.id, this.title, this.calorieFactor, this.proteinBonus, this.description);

  final String id;
  final String title;
  final double calorieFactor;

  /// Grammes de protéines par kilo ajoutés à la base.
  final double proteinBonus;
  final String description;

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

  String get label => note == null ? '$grams g de $food' : '$grams g de $food ($note)';
}

abstract final class NutritionCalculator {

  /// Niveau d'activité, hors séances de musculation déjà comptées.
  static double _activityFactor(int sessionsPerWeek, ShiftType shift) {
    // Le travail posté implique généralement une activité debout soutenue.
    final base = switch (sessionsPerWeek) {
      <= 1 => 1.35,
      2 || 3 => 1.45,
      4 || 5 => 1.60,
      _ => 1.72,
    };
    return shift == ShiftType.rest ? base : base + 0.05;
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
    required ShiftType shift,
    DietGoal goal = DietGoal.bulk,
    TrainingType? dominantType,
  }) {
    final weight = profile.weightKg;
    final height = profile.heightCm;
    final age = profile.age;
    if (weight == null || height == null || age == null) return null;
    if (weight < 30 || height < 100 || age < 14 || age > 100) return null;

    final bmr = _basalMetabolicRate(
      weightKg: weight,
      heightCm: height,
      age: age,
      sex: profile.sex,
    );

    final maintenance = bmr * _activityFactor(sessionsPerWeek, shift);

    // En prise de masse, le débutant tolère un surplus un peu plus large.
    final factor = goal == DietGoal.bulk &&
            profile.experience == TrainingExperience.beginner
        ? 1.15
        : goal.calorieFactor;
    final target = maintenance * factor;

    // Protéines : le pratiquant avancé, plus proche de son plafond, tire
    // parti d'un apport un peu plus élevé.
    final proteinPerKg = switch (profile.experience) {
          TrainingExperience.beginner => 1.7,
          TrainingExperience.intermediate => 1.9,
          TrainingExperience.advanced => 2.1,
        } *
            (dominantType?.proteinFactor ?? 1.0) +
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
        FoodEquivalent(food: 'blanc de poulet', grams: (grams / 0.31).round(), note: 'cuit'),
        FoodEquivalent(food: 'œufs entiers', grams: (grams / 0.126).round(), note: 'environ ${(grams / 0.126 / 55).round()} œufs'),
        FoodEquivalent(food: 'thon au naturel', grams: (grams / 0.26).round(), note: 'égoutté'),
        FoodEquivalent(food: 'lentilles', grams: (grams / 0.09).round(), note: 'cuites'),
        FoodEquivalent(food: 'fromage blanc 0 %', grams: (grams / 0.08).round()),
      ];

  static List<FoodEquivalent> carbExamples(int grams) => [
        FoodEquivalent(food: 'riz blanc', grams: (grams / 0.78).round(), note: 'cru, soit ${(grams / 0.28).round()} g cuit'),
        FoodEquivalent(food: 'pâtes', grams: (grams / 0.75).round(), note: 'crues, soit ${(grams / 0.25).round()} g cuites'),
        FoodEquivalent(food: 'pommes de terre', grams: (grams / 0.17).round(), note: 'cuites'),
        FoodEquivalent(food: 'pain complet', grams: (grams / 0.45).round()),
        FoodEquivalent(food: 'flocons d\'avoine', grams: (grams / 0.60).round(), note: 'crus'),
      ];

  static List<FoodEquivalent> fatExamples(int grams) => [
        FoodEquivalent(food: 'huile d\'olive', grams: (grams / 1.0).round(), note: 'environ ${(grams / 10).round()} cuillères à soupe'),
        FoodEquivalent(food: 'amandes', grams: (grams / 0.50).round()),
        FoodEquivalent(food: 'avocat', grams: (grams / 0.15).round(), note: 'environ ${(grams / 0.15 / 200).toStringAsFixed(1)} avocat'),
        FoodEquivalent(food: 'beurre de cacahuète', grams: (grams / 0.50).round()),
        FoodEquivalent(food: 'saumon', grams: (grams / 0.13).round(), note: 'cuit'),
      ];
}
