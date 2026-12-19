extension DateTimeExtensions on DateTime {
  DateTime lastSaturday() {
    DateTime date = this;
    while (date.weekday != 6) {
      date = date.subtract(const Duration(days: 1));
    }

    return date;
  }

  /// The ISO week as `<year>/<week>`. Weeks start on Monday and belong to the
  /// year of their Thursday, so the first days of January can be in the old year.
  String isoWeekPath() {
    // UTC, so a daylight saving change can't shift the day count.
    final thursday = DateTime.utc(year, month, day + DateTime.thursday - weekday);
    final daysSinceNewYear =
        thursday.difference(DateTime.utc(thursday.year)).inDays;

    return "${thursday.year}/${daysSinceNewYear ~/ 7 + 1}";
  }

  DateTime nextSunday() {
    DateTime date = this;
    while (date.weekday != 7) {
      date = date.add(const Duration(days: 1));
    }

    return date;
  }
}
