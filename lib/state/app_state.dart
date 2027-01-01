/// État applicatif.
///
/// Chaque magasin démarre sur les données lues au lancement et réécrit sa
/// part du fichier à chaque changement, via [Persistence]. Les écrans ne
/// voient rien de tout cela : ils lisent et modifient l'état comme avant.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/language.dart';
import '../domain/muscle_group.dart';
import '../domain/recovery.dart';
import '../domain/recovery_engine.dart';
import '../domain/nutrition.dart';
import '../domain/session_template.dart';
import '../domain/supplement.dart';
import '../domain/training_type.dart';
import '../domain/user_profile.dart';
import '../domain/workout_recommender.dart';
import '../data/app_snapshot.dart';
import '../data/persistence.dart';

/// Séance réalisée.
@immutable
class WorkoutSession implements TrainedSession {
  const WorkoutSession({
    required this.id,
    required this.date,
    required this.muscles,
    this.type = TrainingType.hypertrophy,
    this.eccentric = false,
    this.reserve = false,
    this.comment = '',
  });

  final String id;
  @override
  final DateTime date;
  @override
  final List<MuscleGroup> muscles;

  /// Régime de la séance : module la durée de récupération.
  final TrainingType type;

  /// Travail excentrique accentué (freinage sous charge).
  final bool eccentric;

  /// Séries arrêtées avant l'échec, avec des répétitions en réserve.
  final bool reserve;

  final String comment;

  String get title =>
      muscles.isEmpty ? tr('Séance', 'Workout') : muscles.map((m) => m.shortName).join(' + ');

  /// Coefficient transmis au moteur de récupération.
  @override
  double get recoveryWeight =>
      type.recoveryFactor *
      (eccentric ? TrainingType.eccentricRecoveryBonus : 1.0) *
      (reserve ? TrainingType.reserveRecoveryFactor : 1.0);
}

/// Séance cardio, sans effet sur la récupération musculaire.
@immutable
class CardioEntry {
  const CardioEntry({required this.id, required this.date, this.minutes = 30});
  final String id;
  final DateTime date;
  final int minutes;
}

/// Réglages utilisateur.
@immutable
class Settings {
  const Settings({
    this.fatiguedHours = 24,
    this.readyHours = 72,
    this.neglectDays = 14,
    this.weeklyGoal = 4,
    this.profile = const UserProfile(),
    this.usesProfileModel = true,
    this.shift = ShiftType.rest,
    this.showsWorkoutSuggestions = false,
    this.tracksCardio = true,
    this.cardioWeeklyGoal = 2,
    this.tracksTrainingType = false,
    this.dietGoal = DietGoal.bulk,
    this.tracksSupplements = true,
    this.colorBlindSafe = false,
    this.language = AppLanguage.auto,
    this.units = UnitSystem.auto,
  });

  final double fatiguedHours;
  final double readyHours;
  final int neglectDays;
  final int weeklyGoal;
  final UserProfile profile;
  final bool usesProfileModel;
  final ShiftType shift;
  final bool showsWorkoutSuggestions;
  final bool tracksCardio;
  final int cardioWeeklyGoal;

  /// Demande le régime d'entraînement au moment de valider une séance.
  final bool tracksTrainingType;

  /// Objectif alimentaire, réglable depuis la carte nutrition.
  final DietGoal dietGoal;

  /// Affiche la carte de suivi des compléments sur l'accueil.
  final bool tracksSupplements;
  final bool colorBlindSafe;

  final AppLanguage language;
  final UnitSystem units;

  /// La silhouette découle du sexe renseigné dans le profil : pas de réglage
  /// redondant. « Non précisé » retombe sur la morphologie masculine.
  BodyFigure get figure => profile.sex.bodyFigure;

  /// Durées de référence appliquées quand le profil pilote le calcul.
  static const double _baseFatiguedHours = 24;
  static const double _baseReadyHours = 72;

  /// Sans adaptation au profil, rien n'est pondéré : les durées saisies
  /// s'appliquent telles quelles, à tous les muscles.
  double get globalRecoveryFactor =>
      usesProfileModel
          ? profile.experience.recoveryFactor * restFactor
          : 1.0;

  /// Sommeil court et travail de nuit agissent par la même voie, le manque de
  /// sommeil : on retient le plus pénalisant, sans les cumuler.
  double get restFactor =>
      math.max(profile.sleep.recoveryFactor, shift.recoveryMultiplier);

  RecoveryThresholds get thresholds => RecoveryThresholds(
        fatiguedHours: usesProfileModel ? _baseFatiguedHours : fatiguedHours,
        readyHours: usesProfileModel ? _baseReadyHours : readyHours,
        neglectHours: neglectDays * 24.0,
        fullNeglectHours: neglectDays * 48.0,
      ).scaledBy(globalRecoveryFactor).normalized;

  /// Borne de saisie exposée par l'écran de réglages.
  static const int minNeglectDays = 4;

  Settings copyWith({
    double? fatiguedHours,
    double? readyHours,
    int? neglectDays,
    int? weeklyGoal,
    UserProfile? profile,
    bool? usesProfileModel,
    ShiftType? shift,
    bool? showsWorkoutSuggestions,
    bool? tracksCardio,
    int? cardioWeeklyGoal,
    bool? tracksTrainingType,
    DietGoal? dietGoal,
    bool? tracksSupplements,
    bool? colorBlindSafe,
    AppLanguage? language,
    UnitSystem? units,
  }) =>
      Settings(
        fatiguedHours: fatiguedHours ?? this.fatiguedHours,
        readyHours: readyHours ?? this.readyHours,
        neglectDays: neglectDays ?? this.neglectDays,
        weeklyGoal: weeklyGoal ?? this.weeklyGoal,
        profile: profile ?? this.profile,
        usesProfileModel: usesProfileModel ?? this.usesProfileModel,
        shift: shift ?? this.shift,
        showsWorkoutSuggestions: showsWorkoutSuggestions ?? this.showsWorkoutSuggestions,
        tracksCardio: tracksCardio ?? this.tracksCardio,
        cardioWeeklyGoal: cardioWeeklyGoal ?? this.cardioWeeklyGoal,
        tracksTrainingType: tracksTrainingType ?? this.tracksTrainingType,
        dietGoal: dietGoal ?? this.dietGoal,
        tracksSupplements: tracksSupplements ?? this.tracksSupplements,
        colorBlindSafe: colorBlindSafe ?? this.colorBlindSafe,
        language: language ?? this.language,
        units: units ?? this.units,
      );
}

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

/// Rempli dans `main()` avant le premier affichage : aucun écran de
/// chargement, l'accueil s'ouvre directement sur les vraies données.
final persistenceProvider = Provider<Persistence>(
  (_) => throw StateError('Persistence non initialisée dans main()'),
);

class SessionStore extends StateNotifier<List<WorkoutSession>> {
  SessionStore(this._persistence) : super(_persistence.snapshot.sessions);

  final Persistence _persistence;

  void _commit(List<WorkoutSession> next) {
    state = next;
    _persistence.update((s) => s.copyWith(sessions: next));
  }

  /// Ajoute une séance, ou remplace celle qui porte le même identifiant.
  void put(WorkoutSession session) => _commit([
        for (final s in state)
          if (s.id != session.id) s,
        session,
      ]..sort((a, b) => a.date.compareTo(b.date)));

  /// Annule une séance archivée. Comme tous les états sont recalculés depuis
  /// l'historique, les couleurs du corps se corrigent d'elles-mêmes.
  void cancel(String id) => _commit(state.where((s) => s.id != id).toList());
}

/// Séances types, dans l'ordre où elles ont été créées.
class TemplateStore extends StateNotifier<List<SessionTemplate>> {
  TemplateStore(this._persistence) : super(_persistence.snapshot.templates);

  final Persistence _persistence;

  void replaceAll(List<SessionTemplate> next) {
    state = next;
    _persistence.update((s) => s.copyWith(templates: next));
  }

  /// Ajoute, ou remplace sur place celle qui porte le même identifiant.
  void put(SessionTemplate template) => replaceAll([
        for (final t in state) t.id == template.id ? template : t,
        if (state.every((t) => t.id != template.id)) template,
      ]);

  void remove(String id) => replaceAll(state.where((t) => t.id != id).toList());
}

class CardioStore extends StateNotifier<List<CardioEntry>> {
  CardioStore(this._persistence) : super(_persistence.snapshot.cardio);

  final Persistence _persistence;

  void _commit(List<CardioEntry> next) {
    state = next;
    _persistence.update((s) => s.copyWith(cardio: next));
  }

  void add() => _commit([
        ...state,
        CardioEntry(id: DateTime.now().microsecondsSinceEpoch.toString(), date: DateTime.now()),
      ]);

  void remove(String id) => _commit(state.where((c) => c.id != id).toList());

  /// Remet une entrée supprimée par erreur.
  void put(CardioEntry entry) =>
      _commit([...state.where((c) => c.id != entry.id), entry]);

  List<CardioEntry> thisWeek(DateTime now) {
    final start = now.subtract(Duration(days: now.weekday - 1));
    final monday = DateTime(start.year, start.month, start.day);
    return state.where((c) => c.date.isAfter(monday)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }
}

class SettingsStore extends StateNotifier<Settings> {
  SettingsStore(this._persistence) : super(_persistence.snapshot.settings) {
    L10n.apply(state.language, state.units);
    RecoveryPalette.colorBlindSafe = state.colorBlindSafe;
  }

  final Persistence _persistence;

  void update(Settings next) {
    // Avant de prévenir les écrans : ils se reconstruisent dans la foulée.
    L10n.apply(next.language, next.units);
    RecoveryPalette.colorBlindSafe = next.colorBlindSafe;
    state = next;
    _persistence.update((s) => s.copyWith(settings: next));
  }
}

final sessionsProvider = StateNotifierProvider<SessionStore, List<WorkoutSession>>(
    (ref) => SessionStore(ref.watch(persistenceProvider)));

final templatesProvider =
    StateNotifierProvider<TemplateStore, List<SessionTemplate>>(
        (ref) => TemplateStore(ref.watch(persistenceProvider)));

final cardioProvider = StateNotifierProvider<CardioStore, List<CardioEntry>>(
    (ref) => CardioStore(ref.watch(persistenceProvider)));

final settingsProvider = StateNotifierProvider<SettingsStore, Settings>(
    (ref) => SettingsStore(ref.watch(persistenceProvider)));

/// Compléments suivis et journal des prises.
class SupplementStore extends StateNotifier<({List<SupplementGoal> goals, SupplementLog log})> {
  SupplementStore(this._persistence)
      : super((
          goals: _persistence.snapshot.supplementGoals,
          log: _persistence.snapshot.supplementLog,
        ));

  final Persistence _persistence;

  void _commit(List<SupplementGoal> goals, SupplementLog log) {
    state = (goals: goals, log: log);
    _persistence.update((s) => s.copyWith(supplementGoals: goals, supplementLog: log));
  }

  void toggleChoice(String id) {
    final existing = state.goals.where((g) => g.id == id).toList();
    if (existing.isNotEmpty) {
      _commit(state.goals.where((g) => g.id != id).toList(), state.log);
      return;
    }
    final entry = Supplement.byId(id);
    if (entry == null) return;

    final next = [
      ...state.goals,
      SupplementGoal(id: id, dose: entry.defaultDose, perDay: entry.defaultPerDay),
    ]..sort((a, b) => Supplement.catalog.indexWhere((s) => s.id == a.id)
        .compareTo(Supplement.catalog.indexWhere((s) => s.id == b.id)));
    _commit(next, state.log);
  }

  void setGoal(String id, {double? dose, int? perDay}) {
    _commit([
      for (final g in state.goals)
        if (g.id == id) g.copyWith(dose: dose, perDay: perDay?.clamp(1, 6)) else g
    ], state.log);
  }

  void toggleTaken(String id, DateTime day) {
    final target = state.goals.firstWhere(
      (g) => g.id == id,
      orElse: () => const SupplementGoal(id: '', dose: 0, perDay: 1),
    ).perDay;
    _commit(state.goals, state.log.toggle(id, day, target));
  }
}

final supplementsProvider = StateNotifierProvider<SupplementStore,
    ({List<SupplementGoal> goals, SupplementLog log})>(
    (ref) => SupplementStore(ref.watch(persistenceProvider)));

/// Remplace toutes les données par celles d'une sauvegarde, sur le disque
/// puis à l'écran.
Future<void> restoreSnapshot(WidgetRef ref, AppSnapshot snapshot) async {
  final persistence = ref.read(persistenceProvider);
  persistence.update((_) => snapshot);
  await persistence.flush();
  ref
    ..invalidate(sessionsProvider)
    ..invalidate(cardioProvider)
    ..invalidate(templatesProvider)
    ..invalidate(settingsProvider)
    ..invalidate(supplementsProvider);
}

/// Heure de référence des écrans, rafraîchie chaque minute et à chaque
/// retour au premier plan : laissée ouverte, l'application montrerait sinon
/// la récupération d'il y a plusieurs heures.
final nowProvider = Provider<DateTime>((ref) {
  final timer = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return DateTime.now();
});

Map<MuscleGroup, MuscleStatus> _statusesAt(Ref ref, DateTime moment) {
  final settings = ref.watch(settingsProvider);
  return RecoveryEngine(
    thresholds: settings.thresholds,
  ).statuses(ref.watch(sessionsProvider), now: moment);
}

final statusesProvider = Provider<Map<MuscleGroup, MuscleStatus>>(
    (ref) => _statusesAt(ref, ref.watch(nowProvider)));

/// Heures d'avance choisies sur le curseur de l'accueil ; 0 : maintenant.
final previewHoursProvider = StateProvider<int>((_) => 0);

/// État du corps à l'heure du curseur. Sans effet sur les données.
final previewStatusesProvider = Provider<Map<MuscleGroup, MuscleStatus>>((ref) {
  final hours = ref.watch(previewHoursProvider);
  if (hours == 0) return ref.watch(statusesProvider);
  return _statusesAt(ref, ref.watch(nowProvider).add(Duration(hours: hours)));
});

/// Vide quand les suggestions sont désactivées dans les réglages.
final recommendationsProvider = Provider<List<WorkoutRecommendation>>((ref) {
  if (!ref.watch(settingsProvider).showsWorkoutSuggestions) return const [];
  return const WorkoutRecommender().recommendations(ref.watch(statusesProvider));
});

final recoveryMessageProvider = Provider<String>(
  (ref) => const WorkoutRecommender().recoveryMessage(ref.watch(statusesProvider)),
);

/// Plan nutritionnel, `null` tant que le profil est incomplet.
final nutritionProvider = Provider<NutritionPlan?>((ref) {
  final settings = ref.watch(settingsProvider);
  return NutritionCalculator.calculate(
    profile: settings.profile,
    sessionsPerWeek: settings.weeklyGoal,
    goal: settings.dietGoal,
  );
});
