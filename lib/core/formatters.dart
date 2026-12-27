/// Formatage centralisé des dates et durées.
library;

import 'package:intl/intl.dart';

abstract final class Formatters {
  static final _longDate = DateFormat('EEEE d MMMM', 'fr_FR');
  static final _dayMonth = DateFormat('d MMM', 'fr_FR');
  static final _time = DateFormat('HH:mm', 'fr_FR');

  static final _dayAndTime = DateFormat('EEEE d MMMM · HH:mm', 'fr_FR');
  static final _monthYear = DateFormat('MMMM y', 'fr_FR');
  static final _dayMonthShort = DateFormat('d/MM', 'fr_FR');

  static String capitalized(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  static String dayAndTime(DateTime date) => capitalized(_dayAndTime.format(date));
  static String monthYear(DateTime date) => capitalized(_monthYear.format(date));
  static String dayMonthShort(DateTime date) => _dayMonthShort.format(date);

  static final _weekday = DateFormat('EEEE', 'fr_FR');
  static final _weekdayShort = DateFormat('EEE', 'fr_FR');

  static String weekday(DateTime date) => _weekday.format(date);

  static int _daysFrom(DateTime now, DateTime date) =>
      DateTime.utc(date.year, date.month, date.day)
          .difference(DateTime.utc(now.year, now.month, now.day))
          .inDays;

  static String _day(DateTime date, DateTime now) => switch (_daysFrom(now, date)) {
        0 => 'aujourd’hui',
        1 => 'demain',
        < 7 => weekday(date),
        _ => _dayMonth.format(date),
      };

  /// Heure pleine suivante : annoncer « 11 h » pour 10 h 40 évite d'arriver
  /// trop tôt, et une estimation à la minute n'aurait aucun sens.
  static DateTime _ceil(DateTime date) =>
      date.minute == 0 && date.second == 0
          ? date
          : DateTime(date.year, date.month, date.day, date.hour + 1);

  /// « demain, 9 h »
  static String moment(DateTime date, DateTime now) =>
      '${_day(date, now)}, ${date.hour} h';

  /// « mercredi vers 11 h »
  static String readyAt(DateTime date, DateTime now) {
    final d = _ceil(date);
    return '${_day(d, now)} vers ${d.hour} h';
  }

  /// Version courte, pour les étiquettes posées sur le corps : « mer. 11 h ».
  static String readyShort(DateTime date, DateTime now) {
    final d = _ceil(date);
    final day = switch (_daysFrom(now, d)) {
      0 => 'auj.',
      1 => 'demain',
      < 7 => _weekdayShort.format(d),
      _ => _dayMonth.format(d),
    };
    return '$day ${d.hour} h';
  }

  static String longDate(DateTime date) {
    final text = _longDate.format(date);
    return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
  }

  static String dateAndTime(DateTime date) =>
      '${_dayMonth.format(date)} · ${_time.format(date)}';

  /// « 2 j 5 h » — lisible d'un coup d'œil, contrairement à « 53 h ».
  static String elapsed(double? hours) {
    if (hours == null) return 'Jamais entraîné';
    final days = hours ~/ 24;
    final remainder = hours.round() % 24;
    if (days == 0) return '$remainder h';
    if (remainder == 0) return '$days j';
    return '$days j $remainder h';
  }

  static String duration(int minutes) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours == 0) return '$rest min';
    if (rest == 0) return '$hours h';
    return '$hours h $rest';
  }
}
