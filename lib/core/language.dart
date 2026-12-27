/// Langue et unités.
///
/// Chaque texte porte ses deux versions côte à côte, `tr('…', '…')` : on ne
/// peut pas modifier l'une sans voir l'autre, et aucune clé ne peut manquer.
/// L'anglais est écrit pour un lecteur américain, pas traduit mot à mot.
library;

import 'dart:ui' show Locale, PlatformDispatcher;

/// Choix de l'utilisateur ; [auto] suit le téléphone.
enum AppLanguage {
  auto('auto'),
  french('fr'),
  english('en');

  const AppLanguage(this.id);
  final String id;

  /// Chaque langue s'écrit dans sa propre langue : on doit la reconnaître
  /// même quand le reste de l'écran est illisible.
  String get title => switch (this) {
        auto => tr('Automatique', 'Automatic'),
        french => 'Français',
        english => 'English',
      };

  static AppLanguage fromId(String? id) =>
      values.firstWhere((l) => l.id == id, orElse: () => auto);
}

enum UnitSystem {
  auto('auto'),
  metric('metric'),
  imperial('imperial');

  const UnitSystem(this.id);
  final String id;

  String get title => switch (this) {
        auto => tr('Automatique', 'Automatic'),
        metric => tr('Kilos, centimètres', 'Kilograms, centimeters'),
        imperial => tr('Livres, pieds', 'Pounds, feet'),
      };

  static UnitSystem fromId(String? id) =>
      values.firstWhere((u) => u.id == id, orElse: () => auto);
}

abstract final class L10n {
  static bool english = false;
  static bool imperial = false;
  static bool twelveHour = false;

  /// Pays anglophones où l'heure s'écrit couramment sur douze heures.
  static const _twelveHourRegions = {'US', 'CA', 'AU', 'NZ', 'IN', 'PH'};

  /// À appeler avant de reconstruire les écrans.
  static void apply(AppLanguage language, UnitSystem units) {
    final phone = PlatformDispatcher.instance.locale;
    final region = phone.countryCode?.toUpperCase();

    english = switch (language) {
      AppLanguage.english => true,
      AppLanguage.french => false,
      AppLanguage.auto => phone.languageCode != 'fr',
    };
    imperial = switch (units) {
      UnitSystem.metric => false,
      UnitSystem.imperial => true,
      UnitSystem.auto => english && region == 'US',
    };
    twelveHour = english && _twelveHourRegions.contains(region);
  }

  static String get dateLocale => english ? 'en_US' : 'fr_FR';
  static Locale get locale =>
      english ? const Locale('en', 'US') : const Locale('fr', 'FR');
}

String tr(String french, String english) => L10n.english ? english : french;

/// Conversions d'affichage. Les données restent toujours en kilos,
/// centimètres et grammes.
abstract final class Units {
  static const double poundsPerKilo = 2.2046226;
  static const double centimetersPerInch = 2.54;
  static const double _gramsPerOunce = 28.349523;

  /// Poids d'un aliment : « 503 g », ou « 18 oz » puis « 2.7 lb ».
  static String food(int grams) {
    if (!L10n.imperial) return '$grams g';
    final ounces = grams / _gramsPerOunce;
    return ounces < 32
        ? '${ounces.round()} oz'
        : '${(ounces / 16).toStringAsFixed(1)} lb';
  }
}
