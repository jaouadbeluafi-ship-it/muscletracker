/// Photographie complète des données de l'application, et son encodage JSON.
///
/// Un seul fichier, un seul format. Le volume est minuscule — quelques
/// centaines de séances au bout de plusieurs années — ce qui rend une base
/// SQL inutile : lecture et écriture se comptent en millisecondes, et le
/// fichier reste lisible à l'œil nu, donc réparable à la main en cas de
/// problème.
///
/// Le format reprend celui de l'export iOS (mêmes identifiants de muscles,
/// mêmes clés) : un fichier de sauvegarde reste interchangeable entre les
/// deux applications. Les clés inconnues d'une version plus ancienne sont
/// simplement ignorées à la lecture, ce qui permet d'ajouter des champs
/// sans casser les sauvegardes existantes.
library;

import '../core/language.dart';
import '../domain/muscle_group.dart';
import '../domain/nutrition.dart';
import '../domain/session_template.dart';
import '../domain/supplement.dart';
import '../domain/training_type.dart';
import '../domain/user_profile.dart';
import '../state/app_state.dart';

class AppSnapshot {
  const AppSnapshot({
    this.sessions = const [],
    this.cardio = const [],
    this.settings = const Settings(),
    this.supplementGoals = const [],
    this.supplementLog = SupplementLog.empty,
    this.templates = const [],
  });

  final List<WorkoutSession> sessions;
  final List<CardioEntry> cardio;
  final Settings settings;
  final List<SupplementGoal> supplementGoals;
  final SupplementLog supplementLog;
  final List<SessionTemplate> templates;

  /// Premier lancement : aucune séance enregistrée. L'écran d'accueil
  /// s'en sert pour accueillir l'utilisateur au lieu de l'alerter.
  bool get isFirstRun => sessions.isEmpty && cardio.isEmpty;

  AppSnapshot copyWith({
    List<WorkoutSession>? sessions,
    List<CardioEntry>? cardio,
    Settings? settings,
    List<SupplementGoal>? supplementGoals,
    SupplementLog? supplementLog,
    List<SessionTemplate>? templates,
  }) =>
      AppSnapshot(
        sessions: sessions ?? this.sessions,
        cardio: cardio ?? this.cardio,
        settings: settings ?? this.settings,
        supplementGoals: supplementGoals ?? this.supplementGoals,
        supplementLog: supplementLog ?? this.supplementLog,
        templates: templates ?? this.templates,
      );

  // ---------------------------------------------------------------------
  // Encodage
  // ---------------------------------------------------------------------

  static const int formatVersion = 2;

  Map<String, dynamic> toJson() => {
        'version': formatVersion,
        'exportedAt': DateTime.now().toIso8601String(),
        'sessions': [
          for (final s in sessions)
            {
              'id': s.id,
              'date': s.date.toIso8601String(),
              'muscles': [for (final m in s.muscles) m.id],
              'type': s.type.id,
              'eccentric': s.eccentric,
              'reserve': s.reserve,
              'comment': s.comment,
            }
        ],
        'cardio': [
          for (final c in cardio)
            {'id': c.id, 'date': c.date.toIso8601String(), 'minutes': c.minutes}
        ],
        'settings': {
          'fatiguedHours': settings.fatiguedHours,
          'readyHours': settings.readyHours,
          'neglectDays': settings.neglectDays,
          'weeklyGoal': settings.weeklyGoal,
          'usesProfileModel': settings.usesProfileModel,
          'shift': settings.shift.id,
          'showsWorkoutSuggestions': settings.showsWorkoutSuggestions,
          'tracksCardio': settings.tracksCardio,
          'cardioWeeklyGoal': settings.cardioWeeklyGoal,
          'tracksTrainingType': settings.tracksTrainingType,
          'dietGoal': settings.dietGoal.id,
          'tracksSupplements': settings.tracksSupplements,
          'colorBlindSafe': settings.colorBlindSafe,
          'language': settings.language.id,
          'units': settings.units.id,
          'profile': {
            'sex': settings.profile.sex.id,
            'age': settings.profile.age,
            'heightCm': settings.profile.heightCm,
            'weightKg': settings.profile.weightKg,
            'experience': settings.profile.experience.id,
            'sleep': settings.profile.sleep.id,
          },
        },
        'supplements': {
          'goals': [
            for (final g in supplementGoals)
              {'id': g.id, 'dose': g.dose, 'perDay': g.perDay}
          ],
          'log': supplementLog.toJson(),
        },
        'templates': [
          for (final t in templates)
            {'id': t.id, 'name': t.name, 'muscles': [for (final m in t.muscles) m.id]}
        ],
      };

  /// Lecture tolérante : un champ absent ou corrompu retombe sur sa valeur
  /// par défaut plutôt que de faire échouer tout le chargement. Perdre un
  /// réglage vaut mieux que perdre l'historique.
  static AppSnapshot fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> rows(Object? value) => value is List
        ? [for (final e in value) if (e is Map) e.cast<String, dynamic>()]
        : const [];

    DateTime? date(Object? value) =>
        value is String ? DateTime.tryParse(value) : null;

    final sessions = <WorkoutSession>[];
    for (final row in rows(json['sessions'])) {
      final when = date(row['date']);
      if (when == null) continue;
      final muscles = [
        for (final id in (row['muscles'] as List? ?? const []))
          if (MuscleGroup.fromId('$id') case final m?) m
      ];
      if (muscles.isEmpty) continue;
      sessions.add(WorkoutSession(
        id: '${row['id'] ?? when.microsecondsSinceEpoch}',
        date: when,
        muscles: muscles,
        type: TrainingType.fromId(row['type'] as String?),
        eccentric: row['eccentric'] == true,
        reserve: row['reserve'] == true,
        comment: '${row['comment'] ?? ''}',
      ));
    }

    final cardio = <CardioEntry>[];
    for (final row in rows(json['cardio'])) {
      final when = date(row['date']);
      if (when == null) continue;
      cardio.add(CardioEntry(
        id: '${row['id'] ?? when.microsecondsSinceEpoch}',
        date: when,
        minutes: (row['minutes'] as num?)?.toInt() ?? 30,
      ));
    }

    final s = (json['settings'] as Map?)?.cast<String, dynamic>() ?? const {};
    final p = (s['profile'] as Map?)?.cast<String, dynamic>() ?? const {};
    const fallback = Settings();

    final settings = Settings(
      fatiguedHours: (s['fatiguedHours'] as num?)?.toDouble() ?? fallback.fatiguedHours,
      readyHours: (s['readyHours'] as num?)?.toDouble() ?? fallback.readyHours,
      neglectDays: (s['neglectDays'] as num?)?.toInt() ?? fallback.neglectDays,
      weeklyGoal: (s['weeklyGoal'] as num?)?.toInt() ?? fallback.weeklyGoal,
      usesProfileModel: s['usesProfileModel'] as bool? ?? fallback.usesProfileModel,
      shift: ShiftType.fromId(s['shift'] as String?),
      showsWorkoutSuggestions:
          s['showsWorkoutSuggestions'] as bool? ?? fallback.showsWorkoutSuggestions,
      tracksCardio: s['tracksCardio'] as bool? ?? fallback.tracksCardio,
      cardioWeeklyGoal: (s['cardioWeeklyGoal'] as num?)?.toInt() ?? fallback.cardioWeeklyGoal,
      tracksTrainingType: s['tracksTrainingType'] as bool? ?? fallback.tracksTrainingType,
      dietGoal: DietGoal.fromId(s['dietGoal'] as String?),
      tracksSupplements: s['tracksSupplements'] as bool? ?? fallback.tracksSupplements,
      colorBlindSafe: s['colorBlindSafe'] as bool? ?? fallback.colorBlindSafe,
      language: AppLanguage.fromId(s['language'] as String?),
      units: UnitSystem.fromId(s['units'] as String?),
      profile: UserProfile(
        sex: BiologicalSex.fromId(p['sex'] as String?),
        age: (p['age'] as num?)?.toInt(),
        heightCm: (p['heightCm'] as num?)?.toDouble(),
        weightKg: (p['weightKg'] as num?)?.toDouble(),
        experience: TrainingExperience.fromId(p['experience'] as String?),
        sleep: SleepDuration.fromId(p['sleep'] as String?),
      ),
    );

    final sup = (json['supplements'] as Map?)?.cast<String, dynamic>() ?? const {};
    final goals = <SupplementGoal>[];
    for (final row in rows(sup['goals'])) {
      final id = '${row['id']}';
      if (Supplement.byId(id) == null) continue;
      goals.add(SupplementGoal(
        id: id,
        dose: (row['dose'] as num?)?.toDouble() ?? 0,
        perDay: ((row['perDay'] as num?)?.toInt() ?? 1).clamp(1, 6),
      ));
    }

    final templates = <SessionTemplate>[];
    for (final row in rows(json['templates'])) {
      final ids = row['muscles'];
      final muscles = [
        for (final id in ids is List ? ids : const [])
          if (MuscleGroup.fromId('$id') case final m?) m
      ];
      final name = '${row['name'] ?? ''}'.trim();
      if (muscles.isEmpty || name.isEmpty) continue;
      if (templates.length == SessionTemplate.maxCount) break;
      templates.add(SessionTemplate(
          id: '${row['id'] ?? name}', name: name, muscles: muscles));
    }

    return AppSnapshot(
      sessions: sessions..sort((a, b) => a.date.compareTo(b.date)),
      cardio: cardio,
      settings: settings,
      supplementGoals: goals,
      supplementLog: SupplementLog.fromJson(sup['log']),
      templates: templates,
    );
  }
}
