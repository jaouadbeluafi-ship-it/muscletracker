/// Formatage centralisé des dates et durées, dans la langue de l'application.
library;

import 'package:intl/intl.dart';

import 'language.dart';

abstract final class Formatters {
  static final Map<String, DateFormat> _cache = {};

  static DateFormat _format(String french, String english) {
    final pattern = tr(french, english);
    return _cache.putIfAbsent('${L10n.dateLocale} $pattern',
        () => DateFormat(pattern, L10n.dateLocale));
  }

  static String get _clock => L10n.twelveHour ? 'h:mm a' : 'HH:mm';

  static String capitalized(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  /// « Dimanche 27 décembre · 11:13 »
  static String dayAndTime(DateTime date) => capitalized(
      _format('EEEE d MMMM · HH:mm', 'EEEE, MMMM d · $_clock').format(date));

  static String monthYear(DateTime date) =>
      capitalized(_format('MMMM y', 'MMMM y').format(date));

  static String _dayMonth(DateTime date) =>
      _format('d MMM', 'MMM d').format(date);

  static String dateAndTime(DateTime date) =>
      '${_dayMonth(date)} · ${_format('HH:mm', _clock).format(date)}';

  static String weekday(DateTime date) => _format('EEEE', 'EEEE').format(date);

  static int _daysFrom(DateTime now, DateTime date) =>
      DateTime.utc(date.year, date.month, date.day)
          .difference(DateTime.utc(now.year, now.month, now.day))
          .inDays;

  static String _day(DateTime date, DateTime now) => switch (_daysFrom(now, date)) {
        0 => tr('aujourd’hui', 'today'),
        1 => tr('demain', 'tomorrow'),
        < 7 => weekday(date),
        _ => _dayMonth(date),
      };

  /// « 14 h », « 2 PM » ou « 14:00 ».
  static String _hour(DateTime date) => L10n.english
      ? _format('', L10n.twelveHour ? 'h a' : 'HH:00').format(date)
      : '${date.hour} h';

  /// Heure pleine suivante : annoncer « 11 h » pour 10 h 40 évite d'arriver
  /// trop tôt, et une estimation à la minute n'aurait aucun sens.
  static DateTime _ceil(DateTime date) =>
      date.minute == 0 && date.second == 0
          ? date
          : DateTime(date.year, date.month, date.day, date.hour + 1);

  /// « demain, 9 h »
  static String moment(DateTime date, DateTime now) =>
      '${_day(date, now)}${tr(', ', ' at ')}${_hour(date)}';

  /// « mercredi vers 11 h »
  static String readyAt(DateTime date, DateTime now) {
    final d = _ceil(date);
    return '${_day(d, now)} ${tr('vers', 'around')} ${_hour(d)}';
  }

  /// Version courte, pour les étiquettes posées sur le corps : « mer. 11 h ».
  static String readyShort(DateTime date, DateTime now) {
    final d = _ceil(date);
    final days = _daysFrom(now, d);
    if (L10n.english && days == 0) return _hour(d);
    final day = switch (days) {
      0 => 'auj.',
      1 when !L10n.english => 'demain',
      < 7 => _format('EEE', 'EEE').format(d),
      _ => _dayMonth(d),
    };
    return '$day ${_hour(d)}';
  }

  /// « 2 j 5 h » — lisible d'un coup d'œil, contrairement à « 53 h ».
  static String elapsed(double? hours) {
    if (hours == null) return tr('Jamais entraîné', 'Never trained');
    final d = tr('j', 'd');
    final days = hours ~/ 24;
    final remainder = hours.round() % 24;
    if (days == 0) return '$remainder h';
    if (remainder == 0) return '$days $d';
    return '$days $d $remainder h';
  }

  /// Séparateur de milliers en anglais ; le français garde son affichage.
  static String calories(int value) => L10n.english
      ? NumberFormat.decimalPattern('en_US').format(value)
      : '$value';
}
