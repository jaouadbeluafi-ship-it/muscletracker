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

  static String _capitalized(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  static String dayAndTime(DateTime date) => _capitalized(_dayAndTime.format(date));
  static String monthYear(DateTime date) => _capitalized(_monthYear.format(date));
  static String dayMonthShort(DateTime date) => _dayMonthShort.format(date);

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
