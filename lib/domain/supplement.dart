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
/// Les doses sont les plages usuellement retenues dans la littérature
/// sportive. Ce n'est pas un avis médical : en cas de traitement, de
/// pathologie rénale ou hépatique, ou de grossesse, l'avis d'un professionnel
/// de santé prime sur toute supplémentation.
/// ───────────────────────────────────────────────────────────────────────────
library;

enum EvidenceLevel {
  strong('solide'),
  moderate('modéré'),
  weak('faible');

  const EvidenceLevel(this.label);
  final String label;
}

/// Entrée du catalogue : ce que le produit est, pas ce que l'utilisateur en fait.
class Supplement {
  const Supplement({
    required this.id,
    required this.name,
    required this.unit,
    required this.defaultDose,
    required this.defaultPerDay,
    required this.evidence,
    required this.description,
  });

  final String id;
  final String name;
  final String unit;
  final double defaultDose;
  final int defaultPerDay;
  final EvidenceLevel evidence;
  final String description;

  static const List<Supplement> catalog = [
    Supplement(
      id: 'creatine', name: 'Créatine monohydrate', unit: 'g',
      defaultDose: 4, defaultPerDay: 1, evidence: EvidenceLevel.strong,
      description: 'Le complément le mieux documenté pour la force et la masse. '
          "L'effet vient de la saturation musculaire : c'est la régularité qui "
          "compte, pas l'horaire.",
    ),
    Supplement(
      id: 'whey', name: 'Protéine en poudre', unit: 'g',
      defaultDose: 30, defaultPerDay: 1, evidence: EvidenceLevel.strong,
      description: "Utile seulement si l'apport alimentaire ne suffit pas à "
          "atteindre la cible quotidienne. Ce n'est pas un produit magique, "
          'c\'est de la nourriture pratique.',
    ),
    Supplement(
      id: 'caffeine', name: 'Caféine', unit: 'mg',
      defaultDose: 200, defaultPerDay: 1, evidence: EvidenceLevel.strong,
      description: "3 à 6 mg par kilo, 45 à 60 min avant l'effort. Améliore la "
          "performance et réduit la perception de l'effort. À éviter en fin de journée.",
    ),
    Supplement(
      id: 'vitd', name: 'Vitamine D3', unit: 'UI',
      defaultDose: 1500, defaultPerDay: 1, evidence: EvidenceLevel.strong,
      description: "Carence fréquente d'octobre à avril sous nos latitudes. Un "
          'dosage sanguin vaut mieux qu\'une supplémentation à l\'aveugle.',
    ),
    Supplement(
      id: 'omega3', name: 'Oméga-3 (EPA+DHA)', unit: 'mg',
      defaultDose: 1500, defaultPerDay: 1, evidence: EvidenceLevel.moderate,
      description: 'Bénéfices cardiovasculaires établis ; effet sur la '
          'récupération musculaire plus discuté.',
    ),
    Supplement(
      id: 'beta', name: 'Bêta-alanine', unit: 'g',
      defaultDose: 4, defaultPerDay: 2, evidence: EvidenceLevel.moderate,
      description: 'Agit sur les efforts de 1 à 4 minutes. Saturation '
          'progressive sur plusieurs semaines. Picotements fréquents et sans gravité.',
    ),
    Supplement(
      id: 'citrulline', name: 'Citrulline malate', unit: 'g',
      defaultDose: 7, defaultPerDay: 1, evidence: EvidenceLevel.moderate,
      description: "Pris 60 min avant l'effort. Effet modeste sur le volume de travail.",
    ),
    Supplement(
      id: 'magnesium', name: 'Magnésium', unit: 'mg',
      defaultDose: 350, defaultPerDay: 1, evidence: EvidenceLevel.moderate,
      description: "Intéressant en cas d'apport alimentaire faible ou de sudation "
          'importante. Forme bisglycinate mieux tolérée.',
    ),
    Supplement(
      id: 'zinc', name: 'Zinc', unit: 'mg',
      defaultDose: 12, defaultPerDay: 1, evidence: EvidenceLevel.moderate,
      description: 'Utile en cas de carence. Au-delà, aucun bénéfice démontré et '
          "un excès nuit à l'absorption du cuivre.",
    ),
    Supplement(
      id: 'multi', name: 'Multivitamines', unit: 'dose',
      defaultDose: 1, defaultPerDay: 1, evidence: EvidenceLevel.weak,
      description: "Filet de sécurité si l'alimentation est irrégulière. Ne "
          'compense pas une mauvaise alimentation.',
    ),
    Supplement(
      id: 'collagen', name: 'Collagène + vitamine C', unit: 'g',
      defaultDose: 15, defaultPerDay: 1, evidence: EvidenceLevel.weak,
      description: "Pistes sur les tendons et articulations, 30 à 60 min avant "
          "l'effort. Preuves encore limitées.",
    ),
    Supplement(
      id: 'ashwagandha', name: 'Ashwagandha', unit: 'mg',
      defaultDose: 600, defaultPerDay: 1, evidence: EvidenceLevel.weak,
      description: 'Signaux sur le stress et le sommeil. Données sur la '
          'performance peu convaincantes.',
    ),
    Supplement(
      id: 'bcaa', name: 'BCAA / EAA', unit: 'g',
      defaultDose: 10, defaultPerDay: 1, evidence: EvidenceLevel.weak,
      description: "Sans intérêt démontré si l'apport total en protéines est déjà "
          'atteint. Les acides aminés sont déjà dans la whey et la viande.',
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
