/// Profil physiologique et modèle de récupération associé.
///
/// ───────────────────────────────────────────────────────────────────────────
/// PORTÉE DE CE MODÈLE
///
/// Les coefficients ci-dessous sont des heuristiques construites à partir
/// d'ordres de grandeur publiés sur la récupération musculaire. Ce n'est PAS
/// un algorithme clinique validé : aucune équation de ce type n'existe
/// aujourd'hui dans la littérature. Chaque facteur porte son niveau de preuve.
///
///   • Expérience d'entraînement — solide. Effet de la séance répétée : à
///     charge relative égale, un pratiquant entraîné subit moins de dommages
///     musculaires et récupère plus vite.
///   • Sommeil — solide. La restriction de sommeil altère la synthèse
///     protéique et ralentit la récupération de la force.
///   • Âge — modéré à solide. Résistance anabolique et récupération de force
///     plus lente après 40-50 ans.
///   • Sexe — modeste et hétérogène. Moins de marqueurs de dommage et
///     récupération souvent plus rapide chez la femme après travail
///     excentrique, mais l'ampleur varie d'une étude à l'autre.
///   • Taille et poids — FAIBLE. Facteur le moins étayé, conservé parce qu'une
///     masse tissulaire plus importante implique davantage de dommages
///     absolus, mais plafonné à quelques pour cent.
///
/// Le meilleur indicateur reste la sensation : douleur, force disponible et
/// qualité du sommeil priment sur toute estimation calculée.
/// ───────────────────────────────────────────────────────────────────────────
library;

import '../core/language.dart';
import 'muscle_group.dart';

enum BiologicalSex {
  unspecified('unspecified', 'Non précisé', 'Prefer not to say'),
  female('female', 'Femme', 'Female'),
  male('male', 'Homme', 'Male');

  const BiologicalSex(this.id, this._french, this._english);
  final String id;
  final String _french, _english;
  String get title => tr(_french, _english);

  static BiologicalSex fromId(String? id) =>
      values.firstWhere((s) => s.id == id, orElse: () => BiologicalSex.unspecified);

  /// Silhouette utilisée par défaut sur le corps interactif.
  BodyFigure get bodyFigure => this == BiologicalSex.female ? BodyFigure.female : BodyFigure.male;
}

enum TrainingExperience {
  beginner('beginner', 'Débutant', 'Moins d\'un an de pratique régulière',
      'Beginner', 'Less than a year of consistent training', 1.20),
  intermediate('intermediate', 'Intermédiaire', 'Un à trois ans de pratique régulière',
      'Intermediate', 'One to three years of consistent training', 1.00),
  advanced('advanced', 'Avancé', 'Plus de trois ans de pratique régulière',
      'Advanced', 'More than three years of consistent training', 0.85);

  const TrainingExperience(this.id, this._french, this._frenchDetail,
      this._english, this._englishDetail, this.recoveryFactor);
  final String id;
  final String _french, _frenchDetail, _english, _englishDetail;
  String get title => tr(_french, _english);
  String get detail => tr(_frenchDetail, _englishDetail);

  /// Effet de la séance répétée.
  final double recoveryFactor;

  static TrainingExperience fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => TrainingExperience.intermediate);
}

enum SleepDuration {
  short('short', 'Moins de 6 h', 'Under 6 hours', 1.20),
  moderate('moderate', '6 à 7 h', '6 to 7 hours', 1.08),
  optimal('optimal', '7 à 9 h', '7 to 9 hours', 1.00),
  long('long', 'Plus de 9 h', 'Over 9 hours', 0.97);

  const SleepDuration(this.id, this._french, this._english, this.recoveryFactor);
  final String id;
  final String _french, _english;
  String get title => tr(_french, _english);
  final double recoveryFactor;

  static SleepDuration fromId(String? id) =>
      values.firstWhere((s) => s.id == id, orElse: () => SleepDuration.optimal);
}

class UserProfile {
  const UserProfile({
    this.sex = BiologicalSex.unspecified,
    this.age,
    this.heightCm,
    this.weightKg,
    this.experience = TrainingExperience.intermediate,
    this.sleep = SleepDuration.optimal,
  });

  final BiologicalSex sex;
  final int? age;
  final double? heightCm;
  final double? weightKg;
  final TrainingExperience experience;
  final SleepDuration sleep;

  /// Sentinelle interne. Âge, taille et poids sont facultatifs : sans elle,
  /// `copyWith(age: null)` serait indiscernable d'un appel qui ne mentionne
  /// pas l'âge, et vider un champ du formulaire deviendrait impossible.
  static const Object _keep = Object();

  UserProfile copyWith({
    BiologicalSex? sex,
    Object? age = _keep,
    Object? heightCm = _keep,
    Object? weightKg = _keep,
    TrainingExperience? experience,
    SleepDuration? sleep,
  }) =>
      UserProfile(
        sex: sex ?? this.sex,
        age: identical(age, _keep) ? this.age : age as int?,
        heightCm: identical(heightCm, _keep) ? this.heightCm : heightCm as double?,
        weightKg: identical(weightKg, _keep) ? this.weightKg : weightKg as double?,
        experience: experience ?? this.experience,
        sleep: sleep ?? this.sleep,
      );

  /// Ralentissement lié à l'âge. Les bornes correspondent aux tranches où la
  /// littérature observe un infléchissement de la récupération.
  double get ageFactor {
    final value = age;
    if (value == null) return 1.0;
    if (value < 30) return 0.95;
    if (value < 40) return 1.00;
    if (value < 50) return 1.08;
    if (value < 60) return 1.16;
    return 1.25;
  }

  /// Volontairement faible : les écarts observés sont réels mais modestes.
  double get sexFactor => sex == BiologicalSex.female ? 0.95 : 1.0;

  /// Le facteur le plus faible du modèle : influence plafonnée à ±8 %.
  double get bodyMassFactor {
    final h = heightCm;
    final w = weightKg;
    if (h == null || w == null || h <= 100 || w <= 30) return 1.0;
    final metres = h / 100;
    final bmi = w / (metres * metres);
    return (1 + (bmi - 24) * 0.006).clamp(0.95, 1.08);
  }

  /// Coefficient global appliqué aux seuils, borné pour qu'aucune combinaison
  /// de réglages ne produise une recommandation absurde.
  double get recoveryFactor {
    final raw = experience.recoveryFactor *
        ageFactor *
        sexFactor *
        sleep.recoveryFactor *
        bodyMassFactor;
    return raw.clamp(0.7, 1.6);
  }

  /// Décomposition affichée dans les réglages, pour que l'utilisateur voie
  /// d'où vient le chiffre plutôt que de le subir.
  List<({String label, double factor})> get breakdown => [
        (label: tr('Expérience', 'Experience'), factor: experience.recoveryFactor),
        (label: tr('Sommeil', 'Sleep'), factor: sleep.recoveryFactor),
        if (age != null) (label: tr('Âge', 'Age'), factor: ageFactor),
        if (sex != BiologicalSex.unspecified) (label: tr('Sexe', 'Sex'), factor: sexFactor),
        if (heightCm != null && weightKg != null)
          (label: tr('Corpulence', 'Body size'), factor: bodyMassFactor),
      ];
}

/// Poste de travail (3 × 8).
enum ShiftType {
  morning('morning', 'Matin', '5 h – 12 h',
      'Une séance de 60 à 75 minutes en fin d\'après-midi est idéale, une fois la température corporelle au plus haut.',
      'Early shift', 5, 12,
      'Aim for a 60- to 75-minute workout in the late afternoon, when your body temperature peaks.',
      1.0),
  afternoon('afternoon', 'Après-midi', '12 h – 20 h',
      'Privilégiez une séance courte et intense le matin, après un échauffement plus long que d\'habitude.',
      'Late shift', 12, 20,
      'Go for a short, intense workout in the morning, with a longer warm-up than usual.',
      1.0),
  night('night', 'Nuit', '20 h – 4 h',
      'Entraînez-vous en début de soirée avant la prise de poste, ou après 2 à 3 heures de sommeil au réveil.',
      'Night shift', 20, 4,
      'Train in the early evening before your shift, or after you wake up from 2 to 3 hours of sleep.',
      1.12),
  rest('rest', 'Repos', 'Journée libre',
      'C\'est le meilleur créneau pour une séance longue sur les gros groupes musculaires.',
      'Day off', 0, 0,
      'Your best chance for a long workout on the big muscle groups.',
      1.0);

  const ShiftType(this.id, this._french, this._frenchSchedule, this._frenchAdvice,
      this._english, this._start, this._end, this._englishAdvice, this.recoveryMultiplier);
  final String id;
  final String _french, _frenchSchedule, _frenchAdvice, _english, _englishAdvice;
  final int _start, _end;

  String get advice => tr(_frenchAdvice, _englishAdvice);

  /// « Matin · 5 h – 12 h », « Early shift, 5 AM – 12 PM ».
  String get label {
    // « Repos · Journée libre » ne tenait pas dans la case.
    if (this == rest) return tr(_french, _english);
    if (!L10n.english) return '$_french · $_frenchSchedule';
    String hour(int h) => L10n.twelveHour
        ? '${h % 12 == 0 ? 12 : h % 12} ${h < 12 ? 'AM' : 'PM'}'
        : '${h.toString().padLeft(2, '0')}:00';
    return '$_english, ${hour(_start)} – ${hour(_end)}';
  }

  /// Majoration liée à la désynchronisation circadienne. Distincte de la durée
  /// de sommeil du profil : dormir sept heures en journée ne vaut pas sept
  /// heures la nuit.
  final double recoveryMultiplier;

  static ShiftType fromId(String? id) =>
      values.firstWhere((s) => s.id == id, orElse: () => ShiftType.rest);
}
