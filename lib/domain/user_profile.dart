/// Profil physiologique et modèle de récupération associé.
///
/// ───────────────────────────────────────────────────────────────────────────
/// PORTÉE DE CE MODÈLE
///
/// Aucune équation validée ne relie un profil à une durée de récupération.
/// Ne sont donc retenus que les facteurs dont la littérature confirme au
/// moins le sens ; leur ampleur reste une estimation. Voir `reference.dart`.
///
///   • Expérience — retenue. Effet de la séance répétée : l'exposition
///     régulière atténue les dommages musculaires.
///   • Sommeil — retenu. Le manque de sommeil réduit la synthèse protéique.
///   • Âge — écarté. Une méta-analyse de 36 études (Fernandes, 2025) ne
///     trouve pas de récupération plus lente.
///   • Sexe — écarté. Écarts faibles et contradictoires.
///   • Corpulence, taille du muscle — écartées : aucun effet démontré.
///
/// Âge, sexe, taille et poids ne servent plus qu'aux repères alimentaires.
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
  long('long', 'Plus de 9 h', 'Over 9 hours', 1.00);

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

}

/// Poste de travail (3 × 8).
enum ShiftType {
  morning('morning', 'Matin', '5 h – 12 h',
      'Allez-y plutôt en début d\'après-midi, après le poste : la fatigue d\'un réveil très tôt pèse davantage le soir.',
      'Early shift', 5, 12,
      'Go in the early afternoon, right after work. A very early start takes a bigger toll by evening.',
      1.0),
  afternoon('afternoon', 'Après-midi', '12 h – 20 h',
      'Entraînez-vous le matin, avant le poste, avec un échauffement un peu plus long.',
      'Late shift', 12, 20,
      'Train in the morning before work, with a slightly longer warm-up.',
      1.0),
  night('night', 'Nuit', '20 h – 4 h',
      'Dormez d\'abord. Entraînez-vous après votre sommeil principal, avant de reprendre le poste.',
      'Night shift', 20, 4,
      'Sleep first. Train after your main sleep, before your next shift.',
      1.08),
  rest('rest', 'Repos', 'Journée libre',
      'Bon créneau pour une séance longue, si vous avez bien dormi.',
      'Day off', 0, 0,
      'A good time for a long workout, if you slept well.',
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

  /// Majoration estimée du travail de nuit, équivalente à une nuit de 6 à 7 h.
  /// Aucune étude ne mesure directement son effet sur la récupération.
  final double recoveryMultiplier;

  static ShiftType fromId(String? id) =>
      values.firstWhere((s) => s.id == id, orElse: () => ShiftType.rest);
}
