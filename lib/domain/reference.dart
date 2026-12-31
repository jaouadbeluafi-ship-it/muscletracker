/// Sources scientifiques des durées, des repères et des doses affichés.
///
/// Toute valeur de l'application renvoie à une entrée de cette liste, ou est
/// signalée comme une estimation. Relue le 31 décembre 2026.
library;

import '../core/language.dart';

/// Ce que vaut l'information, indépendamment de l'avis qu'on en a.
enum Confidence {
  measured('Mesuré', 'Measured'),
  mixed('Partiel', 'Partial'),
  estimate('Estimé', 'Estimated');

  const Confidence(this._french, this._english);
  final String _french, _english;
  String get label => tr(_french, _english);
}

enum ReferenceTopic {
  recovery('Récupération', 'Recovery'),
  nutrition('Alimentation', 'Nutrition'),
  supplements('Compléments', 'Supplements');

  const ReferenceTopic(this._french, this._english);
  final String _french, _english;
  String get title => tr(_french, _english);
}

class Reference {
  const Reference(this.topic, this.confidence, this._french, this._english, this._source);

  final ReferenceTopic topic;
  final Confidence confidence;
  final String _french, _english;

  /// Auteurs, revue, année et identifiant permanent.
  final String _source;

  String get source => _source
      .replaceAll('{meta}', tr('méta-analyse', 'meta-analysis'))
      .replaceAll('{etudes}', tr('études', 'studies'))
      .replaceAll('{hommes}', tr('hommes entraînés', 'trained men'))
      .replaceAll('{debutants}', tr('hommes non entraînés', 'untrained men'));

  String get claim => tr(_french, _english);

  static const _r = ReferenceTopic.recovery;
  static const _n = ReferenceTopic.nutrition;
  static const _s = ReferenceTopic.supplements;

  static const List<Reference> all = [
    // -- Récupération
    Reference(_r, Confidence.measured,
        'Après des séries menées à l’échec, il faut au moins 48 h. À 72 h, la force est revenue : c’est notre durée de base.',
        'After sets to failure, you need at least 48 hours. By 72 hours strength is back, so that’s our starting point.',
        'Goulart et al., 14 {hommes}, Eur J Sport Sci, 2021. doi.org/10.1080/17461391.2020.1789227'),
    Reference(_r, Confidence.measured,
        'S’arrêter avant l’échec accélère la récupération : l’écart est net entre 24 et 48 h après la séance.',
        'Stopping short of failure speeds up recovery, with a clear difference 24 to 48 hours after the workout.',
        'Morán-Navarro et al., 10 {hommes}, Eur J Appl Physiol, 2017. doi.org/10.1007/s00421-017-3725-7'),
    Reference(_r, Confidence.measured,
        'À l’échec, les séries longues fatiguent plus longtemps que les séries courtes.',
        'When taken to failure, high-rep sets cause longer-lasting fatigue than low-rep sets.',
        'Pareja-Blanco et al., J Strength Cond Res, 2020. doi.org/10.1519/JSC.0000000000002756'),
    Reference(_r, Confidence.mixed,
        'Un petit muscle ne récupère pas plus vite. Chez des débutants, les bras récupèrent même moins vite que les cuisses. Nous comptons donc la même durée partout.',
        'Small muscles don’t recover faster. In beginners, arms even recover more slowly than thighs. So we use the same time for every muscle.',
        'Chen et al., 15 {debutants}, 2019. pubmed.ncbi.nlm.nih.gov/30663816'),
    Reference(_r, Confidence.measured,
        'En moyenne, l’âge n’aggrave pas les dommages musculaires : il n’entre plus dans le calcul.',
        'On average, age doesn’t make muscle damage worse, so it’s no longer part of the calculation.',
        'Fernandes et al., {meta}, 36 {etudes}, J Aging Phys Act, 2025. doi.org/10.1123/japa.2024-0165'),
    Reference(_r, Confidence.mixed,
        'Entre femmes et hommes, les écarts sont faibles et se contredisent : le sexe n’entre plus dans le calcul.',
        'Differences between women and men are small and inconsistent, so sex is no longer part of the calculation.',
        'Amdi et al., Int J Sports Med, 2025. doi.org/10.1055/a-2563-9449'),
    Reference(_r, Confidence.mixed,
        'Une nuit blanche réduit de 18 % la fabrication de protéines du muscle. L’effet exact sur la durée de récupération n’est pas connu : notre majoration est estimée.',
        'One night without sleep cuts muscle protein synthesis by 18%. The exact effect on recovery time isn’t known, so our adjustment is an estimate.',
        'Lamon et al., Physiol Rep, 2021. doi.org/10.14814/phy2.14660'),
    Reference(_r, Confidence.measured,
        'Quand on manque de sommeil, la performance baisse surtout l’après-midi et le soir.',
        'When you’re short on sleep, performance drops mostly in the afternoon and evening.',
        'Craven et al., {meta}, Sports Med, 2022. doi.org/10.1007/s40279-022-01706-y'),
    Reference(_r, Confidence.measured,
        'Sans entraînement, la force tient jusqu’à 3 semaines environ, puis baisse.',
        'Without training, strength holds for about 3 weeks, then drops.',
        'McMaster et al., Sports Med, 2013. pubmed.ncbi.nlm.nih.gov/23529287'),
    Reference(_r, Confidence.estimate,
        'Aucune formule validée ne donne une durée exacte pour une personne. Les ajustements selon l’expérience, le sommeil et le travail de nuit sont nos estimations. Vos sensations passent avant.',
        'No validated formula gives an exact time for one person. The adjustments for experience, sleep, and night work are our estimates. How you feel comes first.',
        'MuscleTracker'),
    // -- Alimentation
    Reference(_n, Confidence.measured,
        'Au-delà de 1,6 g de protéines par kilo et par jour, le gain de muscle n’augmente plus en moyenne.',
        'Beyond 1.6 g of protein per kg per day (0.73 g per lb), muscle gain stops increasing on average.',
        'Morton et al., {meta}, 49 {etudes}, Br J Sports Med, 2018. doi.org/10.1136/bjsports-2017-097608'),
    Reference(_n, Confidence.mixed,
        'Un gros surplus de calories fait surtout prendre du gras. Nous visons 8 %.',
        'A large calorie surplus mostly adds fat. We aim for 8%.',
        'Helms et al., Sports Med Open, 2023. doi.org/10.1186/s40798-023-00651-y'),
    Reference(_n, Confidence.estimate,
        'Vos calories sont estimées à partir de votre taille, votre poids, votre âge et votre sexe. L’écart peut dépasser 10 %.',
        'Your calories are estimated from your height, weight, age, and sex. They can be off by more than 10%.',
        'Mifflin et al., Am J Clin Nutr, 1990'),
    // -- Compléments
    Reference(_s, Confidence.measured,
        'Créatine : 3 à 5 g par jour, efficace et bien tolérée chez les personnes en bonne santé.',
        'Creatine: 3 to 5 g a day works and is well tolerated in healthy people.',
        'Kreider et al., ISSN, 2017. doi.org/10.1186/s12970-017-0173-z'),
    Reference(_s, Confidence.measured,
        'Caféine : jusqu’à 200 mg en une fois et 400 mg par jour, café compris, sans risque connu chez l’adulte en bonne santé.',
        'Caffeine: up to 200 mg at once and 400 mg a day, coffee included, raises no safety concern in healthy adults.',
        'EFSA, 2015. doi.org/10.2903/j.efsa.2015.4102'),
    Reference(_s, Confidence.measured,
        'Bêta-alanine : 4 à 6 g par jour, en petites prises, pendant au moins 4 semaines.',
        'Beta-alanine: 4 to 6 g a day in small doses, for at least 4 weeks.',
        'Trexler et al., ISSN, 2015. doi.org/10.1186/s12970-015-0090-y'),
    Reference(_s, Confidence.mixed,
        'Citrulline : un effet réel, mais petit, sur la force et la puissance.',
        'Citrulline: a real but small effect on strength and power.',
        'Trexler et al., {meta}, Sports Med, 2019. doi.org/10.1007/s40279-019-01091-z'),
    Reference(_s, Confidence.measured,
        'Vitamine D : pas d’effet démontré sur la force maximale des sportifs.',
        'Vitamin D: no proven effect on maximal strength in athletes.',
        '{meta}, 11 {etudes}, Front Nutr, 2023. doi.org/10.3389/fnut.2023.1163313'),
    Reference(_s, Confidence.mixed,
        'Oméga-3 : au-delà de 1 g par jour, un trouble du rythme cardiaque plus fréquent dans les essais. À discuter avec un médecin en cas de maladie du cœur.',
        'Omega-3: above 1 g a day, trials found more cases of irregular heartbeat. Ask a doctor if you have heart disease.',
        'Gencer et al., Circulation, 2021. pubmed.ncbi.nlm.nih.gov/34612056'),
    Reference(_s, Confidence.mixed,
        'Collagène : des améliorations possibles, avec un niveau de certitude faible à modéré.',
        'Collagen: possible improvements, with low to moderate certainty.',
        'Bischof et al., Sports Med, 2024. doi.org/10.1007/s40279-024-02079-0'),
    Reference(_s, Confidence.measured,
        'Limites de sécurité en Europe : magnésium en complément 250 mg, zinc 25 mg, vitamine D 100 µg (4 000 UI) par jour.',
        'European safety limits per day: supplemental magnesium 250 mg, zinc 25 mg, vitamin D 100 mcg (4,000 IU).',
        'EFSA, 2025. efsa.europa.eu'),
    Reference(_s, Confidence.mixed,
        'Ashwagandha : déconseillée par l’Anses aux femmes enceintes ou allaitantes, aux mineurs et en cas de trouble hormonal, du foie ou du cœur.',
        'Ashwagandha: France’s health agency advises against it if you’re pregnant, breastfeeding, or under 18, or have a hormonal, liver, or heart condition.',
        'Anses, 2024, 2021-SA-0077'),
  ];

  static Iterable<Reference> on(ReferenceTopic topic) =>
      all.where((r) => r.topic == topic);
}
