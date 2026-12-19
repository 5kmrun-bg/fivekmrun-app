import 'package:fivekmrun_flutter/common/date_extensions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('test lastSaturday extension', () {
    test('should return same day if saturday', () {
      var saturday = DateTime(2023, 9, 16);
      expect(saturday.lastSaturday().day, 16);
      expect(saturday.lastSaturday().weekday, 6);
    });

    test('should return last week\'s saturday', () {
      var saturday = DateTime(2023, 9, 15);
      expect(saturday.lastSaturday().day, 9);
      expect(saturday.lastSaturday().weekday, 6);
    });

    test('should return this week\'s saturday', () {
      var saturday = DateTime(2023, 9, 17);
      expect(saturday.lastSaturday().day, 16);
      expect(saturday.lastSaturday().weekday, 6);
    });
  });

  group('isoWeekPath', () {
    test('changes week on Monday', () {
      expect(DateTime(2026, 11, 1, 23, 59).isoWeekPath(), "2026/44");
      expect(DateTime(2026, 11, 2).isoWeekPath(), "2026/45");
    });

    test('puts late December in the new year', () {
      expect(DateTime(2025, 12, 29).isoWeekPath(), "2026/1");
    });

    test('puts early January in the old year', () {
      expect(DateTime(2027, 1, 1).isoWeekPath(), "2026/53");
      expect(DateTime(2027, 1, 4).isoWeekPath(), "2027/1");
    });
  });
}
