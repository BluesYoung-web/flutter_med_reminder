import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_med_reminder/app/utils/alarm_trigger_time.dart';

void main() {
  group('resolveAlarmTriggerAt', () {
    test('uses scheduled time when no interval lock', () {
      final now = DateTime(2026, 5, 29, 8, 0);
      final trigger = resolveAlarmTriggerAt(
        scheduledTime: '12:30',
        date: '2026-05-29',
        intervalUnlockAt: null,
        now: now,
      );
      expect(trigger, DateTime(2026, 5, 29, 12, 30));
    });
  });

  group('notification payload schedule id', () {
    int? parseId(String? payload) {
      if (payload == null) return null;
      for (final prefix in ['medicine_alarm_taken:', 'medicine_alarm:']) {
        if (payload.startsWith(prefix)) {
          return int.tryParse(payload.substring(prefix.length));
        }
      }
      return null;
    }

    test('parses medicine_alarm_taken payload', () {
      expect(parseId('medicine_alarm_taken:42'), 42);
    });
  });
}
