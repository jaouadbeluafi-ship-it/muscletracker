/// Compléments alimentaires : catalogue, objectif journalier et suivi.
///
/// ───────────────────────────────────────────────────────────────────────────
/// NIVEAUX DE PREUVE
///
/// Chaque entrée porte son niveau de preuve, pour que l'utilisateur sache ce
/// qu'il achète plutôt que de suivre un argumentaire commercial :
///
///   • solide  — effet reproduit par de nombreux essais contrôlés et des
///               méta-analyses concordantes (créatine, protéines, caféine).
///   • modéré  — effet réel mais d'ampleur limitée, ou dépendant du contexte
///               (carence préalable, type d'effort).
///   • faible  — données préliminaires, contradictoires, ou bénéfice nul dès
///               lors que l'alimentation couvre déjà le besoin (BCAA).
///
/// Le niveau porte sur la force et le muscle, pas sur la santé en général.
/// Doses et limites : voir `reference.dart`. Ce n'est pas un avis médical : en cas de traitement, de
/// pathologie rénale ou hépatique, ou de grossesse, l'avis d'un professionnel
/// de santé prime sur toute supplémentation.
/// ───────────────────────────────────────────────────────────────────────────
library;

import '../core/language.dart';

enum EvidenceLevel {
  strong('preuve solide', 'strong evidence'),
  moderate('preuve modérée', 'some evidence'),
  weak('preuve faible', 'weak evidence');

  const EvidenceLevel(this._french, this._english);
  final String _french, _english;
  String get label => tr(_french, _english);
}

/// Entrée du catalogue : ce que le produit est, pas ce que l'utilisateur en fait.
class Supplement {
  const Supplement({
    required this.id,
    required this.french,
    required this.englishName,
    required String unit,
    required this.defaultDose,
    required this.defaultPerDay,
    required this.evidence,
    required this.frenchDescription,
    required this.englishDescription,
    this.dailyLimit,
  }) : _unit = unit;

  final String id;
  final String french;
  final String englishName;
  final String _unit;

  String get name => tr(french, englishName);
  String get unit => switch (_unit) {
        'UI' => tr('UI', 'IU'),
        'dose' => tr('dose', 'serving'),
        _ => _unit,
      };
  final double defaultDose;
  final int defaultPerDay;
  final EvidenceLevel evidence;

  /// Limite de sécurité ou dose maximale étudiée, par jour ; nulle si aucune
  /// valeur de référence n'est établie.
  final double? dailyLimit;

  bool exceeds(double perDay) => dailyLimit != null && perDay > dailyLimit!;
  final String frenchDescription;
  final String englishDescription;

  String get description => tr(frenchDescription, englishDescription);

  static const List<Supplement> catalog = [
    Supplement(
      id: 'creatine', french: 'Créatine monohydrate', englishName: 'Creatine monohydrate', unit: 'g',
      defaultDose: 4, defaultPerDay: 1, evidence: EvidenceLevel.strong,
      frenchDescription: 'Le complément le mieux documenté pour la force : 3 à 5 g par jour. La régularité compte, pas l’horaire. Avis médical en cas de maladie des reins.',
      englishDescription: 'The best-studied supplement for strength: 3 to 5 g a day. Taking it every day matters, not when you take it. Ask a doctor first if you have kidney disease.',
    ),
    Supplement(
      id: 'whey', french: 'Protéine en poudre', englishName: 'Protein powder', unit: 'g',
      defaultDose: 30, defaultPerDay: 1, evidence: EvidenceLevel.strong,
      frenchDescription: 'Utile seulement si vos repas n’atteignent pas la cible du jour. C’est de la nourriture pratique, rien de plus.',
      englishDescription: 'Only worth it if food doesn’t get you to your daily target. It’s convenient food, nothing more.',
    ),
    Supplement(
      id: 'caffeine', french: 'Caféine', englishName: 'Caffeine', unit: 'mg',
      defaultDose: 200, defaultPerDay: 1, evidence: EvidenceLevel.strong, dailyLimit: 400,
      frenchDescription: 'Environ 3 mg par kilo, 45 à 60 min avant. Pas plus de 200 mg en une fois ni 400 mg par jour, café compris. Dès 100 mg, elle peut gêner le sommeil : à éviter avant de dormir, même de jour.',
      englishDescription: 'About 3 mg per kg (1.4 mg per lb), 45 to 60 minutes before. No more than 200 mg at once or 400 mg a day, coffee included. As little as 100 mg can disturb sleep, so skip it before bed, even in the daytime.',
    ),
    Supplement(
      id: 'vitd', french: 'Vitamine D3', englishName: 'Vitamin D3', unit: 'UI',
      defaultDose: 1000, defaultPerDay: 1, evidence: EvidenceLevel.weak, dailyLimit: 4000,
      frenchDescription: 'Utile en cas de manque, à vérifier par une prise de sang. Pas d’effet démontré sur la force.',
      englishDescription: 'Useful if you’re low, which a blood test can tell you. No proven effect on strength.',
    ),
    Supplement(
      id: 'omega3', french: 'Oméga-3 (EPA+DHA)', englishName: 'Omega-3 (EPA+DHA)', unit: 'mg',
      defaultDose: 1000, defaultPerDay: 1, evidence: EvidenceLevel.weak,
      frenchDescription: 'Effet incertain sur la récupération. À forte dose, demandez un avis médical en cas de maladie du cœur.',
      englishDescription: 'Unclear effect on recovery. At high doses, ask a doctor first if you have heart disease.',
    ),
    Supplement(
      id: 'beta', french: 'Bêta-alanine', englishName: 'Beta-alanine', unit: 'g',
      defaultDose: 1.6, defaultPerDay: 3, evidence: EvidenceLevel.moderate, dailyLimit: 6,
      frenchDescription: 'Pour les efforts de 1 à 4 minutes : 4 à 6 g par jour en petites prises, au moins 4 semaines. Les picotements sont fréquents et sans gravité connue.',
      englishDescription: 'For efforts lasting 1 to 4 minutes: 4 to 6 g a day in small doses, for at least 4 weeks. Tingling is common, with no known harm.',
    ),
    Supplement(
      id: 'citrulline', french: 'Citrulline malate', englishName: 'Citrulline malate', unit: 'g',
      defaultDose: 8, defaultPerDay: 1, evidence: EvidenceLevel.moderate,
      frenchDescription: '8 g une heure avant. L’effet sur la performance est réel, mais petit.',
      englishDescription: '8 g an hour before training. The effect on performance is real but small.',
    ),
    Supplement(
      id: 'magnesium', french: 'Magnésium', englishName: 'Magnesium', unit: 'mg',
      defaultDose: 200, defaultPerDay: 1, evidence: EvidenceLevel.weak, dailyLimit: 250,
      frenchDescription: 'Utile surtout si votre alimentation en manque. En complément, pas plus de 250 mg par jour : au-delà, risque de diarrhée.',
      englishDescription: 'Mostly useful if your diet is low in it. Keep supplements to 250 mg a day: more can cause diarrhea.',
    ),
    Supplement(
      id: 'zinc', french: 'Zinc', englishName: 'Zinc', unit: 'mg',
      defaultDose: 10, defaultPerDay: 1, evidence: EvidenceLevel.weak, dailyLimit: 25,
      frenchDescription: 'Utile seulement en cas de manque. Pas plus de 25 mg par jour, alimentation comprise.',
      englishDescription: 'Only useful if you’re low. No more than 25 mg a day, food included.',
    ),
    Supplement(
      id: 'multi', french: 'Multivitamines', englishName: 'Multivitamin', unit: 'dose',
      defaultDose: 1, defaultPerDay: 1, evidence: EvidenceLevel.weak,
      frenchDescription: 'Une sécurité si vous mangez irrégulièrement. Ne remplace pas une bonne alimentation.',
      englishDescription: 'A safety net if you eat irregularly. It won’t replace a good diet.',
    ),
    Supplement(
      id: 'collagen', french: 'Collagène + vitamine C', englishName: 'Collagen + vitamin C', unit: 'g',
      defaultDose: 15, defaultPerDay: 1, evidence: EvidenceLevel.weak,
      frenchDescription: 'Des pistes pour les tendons, avec 30 à 60 min d’avance sur la séance. Preuves encore fragiles.',
      englishDescription: 'Early signs of benefit for tendons when taken 30 to 60 minutes before training. Evidence is still thin.',
    ),
    Supplement(
      id: 'ashwagandha', french: 'Ashwagandha', englishName: 'Ashwagandha', unit: 'mg',
      defaultDose: 300, defaultPerDay: 1, evidence: EvidenceLevel.weak,
      frenchDescription: 'Déconseillée par l’Anses en cas de grossesse, d’allaitement, avant 18 ans, ou de trouble de la thyroïde, du foie ou du cœur. Peut endormir : prudence avant de conduire ou à un poste de sécurité.',
      englishDescription: 'France’s health agency advises against it if you’re pregnant, breastfeeding, or under 18, or have a thyroid, liver, or heart condition. It can cause drowsiness, so be careful before driving or safety-critical work.',
    ),
    Supplement(
      id: 'bcaa', french: 'BCAA / EAA', englishName: 'BCAA / EAA', unit: 'g',
      defaultDose: 10, defaultPerDay: 1, evidence: EvidenceLevel.weak,
      frenchDescription: 'Inutile si vous atteignez déjà votre cible de protéines : la viande, les œufs et la whey en contiennent.',
      englishDescription: 'Pointless if you already hit your protein target: meat, eggs, and whey contain them.',
    ),
  ];

  static Supplement? byId(String id) {
    for (final s in catalog) {
      if (s.id == id) return s;
    }
    return null;
  }
}

/// Objectif journalier fixé par l'utilisateur pour un complément qu'il prend.
class SupplementGoal {
  const SupplementGoal({required this.id, required this.dose, required this.perDay});

  final String id;
  final double dose;
  final int perDay;

  Supplement? get catalogEntry => Supplement.byId(id);

  SupplementGoal copyWith({double? dose, int? perDay}) =>
      SupplementGoal(id: id, dose: dose ?? this.dose, perDay: perDay ?? this.perDay);
}

/// Journal des prises, par jour calendaire. Les cases se remettent à zéro
/// à minuit : « l'ai-je pris aujourd'hui ? » est la seule question posée.
class SupplementLog {
  const SupplementLog(this._entries);

  final Map<String, Map<String, int>> _entries;

  static const SupplementLog empty = SupplementLog({});

  static String dayKey(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  int taken(String id, DateTime day) => _entries[dayKey(day)]?[id] ?? 0;

  /// Un appui incrémente ; au-delà de l'objectif, le compteur revient à zéro,
  /// ce qui permet de corriger une erreur sans menu.
  SupplementLog toggle(String id, DateTime day, int target) {
    final key = dayKey(day);
    final next = {
      for (final e in _entries.entries) e.key: {...e.value},
    };
    final entry = next.putIfAbsent(key, () => {});
    final value = (entry[id] ?? 0) + 1;
    entry[id] = value > target ? 0 : value;
    return SupplementLog(next);
  }

  /// Jours consécutifs où l'objectif a été atteint.
  ///
  /// La journée en cours, encore incomplète, ne casse pas la série : ne pas
  /// avoir encore pris sa créatine ce matin n'efface pas deux mois d'assiduité.
  int streak(String id, DateTime now, int target) {
    var count = 0;
    for (var i = 0; i < 400; i++) {
      final day = now.subtract(Duration(days: i));
      if (taken(id, day) >= target) {
        count++;
      } else if (i > 0) {
        break;
      }
    }
    return count;
  }

  Map<String, dynamic> toJson() => {
        for (final day in _entries.entries)
          if (day.value.values.any((v) => v > 0)) day.key: day.value,
      };

  /// Lecture tolérante : une entrée malformée est ignorée, le reste du
  /// journal est conservé.
  static SupplementLog fromJson(Object? raw) {
    if (raw is! Map) return SupplementLog.empty;
    final out = <String, Map<String, int>>{};
    for (final day in raw.entries) {
      final value = day.value;
      if (value is! Map) continue;
      final counts = <String, int>{};
      for (final e in value.entries) {
        final n = e.value;
        if (n is num && n > 0) counts['${e.key}'] = n.toInt();
      }
      if (counts.isNotEmpty) out['${day.key}'] = counts;
    }
    return SupplementLog(out);
  }

  /// Part des jours où l'objectif a été atteint, sur une fenêtre glissante.
  double adherence(String id, DateTime now, int target, {int days = 30}) {
    var ok = 0;
    for (var i = 0; i < days; i++) {
      if (taken(id, now.subtract(Duration(days: i))) >= target) ok++;
    }
    return ok / days;
  }
}
