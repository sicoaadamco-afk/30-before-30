import 'package:intl/intl.dart';

/// Date helpers that keep date math in one place.
extension DateX on DateTime {
  DateTime get dateOnly => DateTime(year, month, day);

  bool isSameDay(DateTime other) => year == other.year && month == other.month && day == other.day;

  bool isSameMonth(DateTime other) => year == other.year && month == other.month;

  /// `yyyy-MM-dd` key used for day-based storage (e.g. habit logs).
  String get dayKey => DateFormat('yyyy-MM-dd').format(this);

  /// Monday of this date's week.
  DateTime get startOfWeek => dateOnly.subtract(Duration(days: weekday - 1));

  DateTime get startOfMonth => DateTime(year, month);

  int get daysInMonth => DateTime(year, month + 1, 0).day;
}

/// Whole calendar days from [from] to [to] (negative if [to] is earlier).
int daysBetween(DateTime from, DateTime to) => to.dateOnly.difference(from.dateOnly).inHours ~/ 24;

/// The date on which someone born on [birthday] turns [age].
DateTime birthdayAtAge(DateTime birthday, int age) {
  final year = birthday.year + age;
  // Handle 29 Feb birthdays in non-leap years.
  final lastDay = DateTime(year, birthday.month + 1, 0).day;
  return DateTime(year, birthday.month, birthday.day.clamp(1, lastDay));
}

DateTime parseDayKey(String key) => DateTime.parse(key);
