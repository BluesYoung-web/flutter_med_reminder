import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_med_reminder/app/utils/dose_time.dart';

void main() {
  group('DoseTime', () {
    test('truncateToMinute drops seconds', () {
      final dt = DateTime(2026, 5, 29, 10, 23, 45, 999);
      expect(DoseTime.truncateToMinute(dt), DateTime(2026, 5, 29, 10, 23));
    });

    test('isMinuteLocked false within same minute', () {
      final unlock = DateTime(2026, 5, 29, 10, 30, 59).millisecondsSinceEpoch;
      final now = DateTime(2026, 5, 29, 10, 30, 5);
      expect(DoseTime.isMinuteLocked(unlock, now), isFalse);
    });

    test('isMinuteLocked true before unlock minute', () {
      final unlock = DateTime(2026, 5, 29, 10, 31).millisecondsSinceEpoch;
      final now = DateTime(2026, 5, 29, 10, 30, 59);
      expect(DoseTime.isMinuteLocked(unlock, now), isTrue);
    });
  });
}
