import 'package:flutter_test/flutter_test.dart';

/// Unit tests for ReminderService logic.
///
/// We cannot import the actual service (depends on DB + notifications),
/// so we replicate the pure algorithms and verify them directly.
void main() {
  // ── Constants matching ReminderService ──
  const int missedCheckBaseId = 800000;
  const int priorityReminderBaseId = 700000;

  // ── Helper: replicate the missed-dose detection logic ──
  bool isMissedDose({
    required DateTime now,
    required String scheduledTime,
  }) {
    final parts = scheduledTime.split(':');
    final hour = int.tryParse(parts[0]) ?? 8;
    final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    final scheduledDateTime = DateTime(now.year, now.month, now.day, hour, minute);
    return now.isAfter(scheduledDateTime) &&
        now.difference(scheduledDateTime).inHours < 2;
  }

  // ── Helper: replicate priority threshold check ──
  bool isHighPriority(int priority) => priority >= 2;

  // ── Helper: replicate priority reminder time window ──
  bool isWithinPriorityWindow({
    required DateTime now,
    required String scheduledTime,
  }) {
    final parts = scheduledTime.split(':');
    final hour = int.tryParse(parts[0]) ?? 8;
    final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    final scheduledDateTime = DateTime(now.year, now.month, now.day, hour, minute);
    final reminderTime = scheduledDateTime.subtract(const Duration(minutes: 15));
    return now.isAfter(reminderTime) &&
        now.difference(reminderTime).inMinutes < 5;
  }

  // ── Helper: replicate notification ID calculation ──
  int missedDoseNotificationId(int groupNum) => missedCheckBaseId + groupNum;
  int priorityNotificationId(int groupNum) => priorityReminderBaseId + groupNum;

  // ── Helper: replicate pending count ──
  int pendingCount(List<Map<String, dynamic>> schedules) =>
      schedules.where((s) => s['status'] == 'pending').length;

  // ── Helper: replicate all-taken check ──
  bool allTaken(List<Map<String, dynamic>> schedules) =>
      schedules.every((s) => s['status'] == 'taken');

  group('Missed dose detection', () {
    test('detects missed dose when time has passed within 2 hours', () {
      final now = DateTime(2026, 5, 28, 10, 30); // 10:30
      expect(isMissedDose(now: now, scheduledTime: '09:00'), isTrue);
    });

    test('does NOT detect missed dose when scheduled time is in the future', () {
      final now = DateTime(2026, 5, 28, 7, 0);
      expect(isMissedDose(now: now, scheduledTime: '09:00'), isFalse);
    });

    test('does NOT detect missed dose when past the 2-hour window', () {
      final now = DateTime(2026, 5, 28, 14, 0); // 14:00
      expect(isMissedDose(now: now, scheduledTime: '11:00'), isFalse); // 3 hours ago
    });

    test('detects missed dose at exactly the boundary (1h59m)', () {
      final now = DateTime(2026, 5, 28, 10, 59); // 10:59
      expect(isMissedDose(now: now, scheduledTime: '09:00'), isTrue); // 1h59m ago
    });

    test('does NOT detect missed dose at exactly 2 hours', () {
      final now = DateTime(2026, 5, 28, 11, 0); // 11:00
      // inHours truncates, so 2h0m → inHours == 2, fails < 2 check
      expect(isMissedDose(now: now, scheduledTime: '09:00'), isFalse);
    });

    test('detects missed dose 1 minute after scheduled time', () {
      final now = DateTime(2026, 5, 28, 8, 1);
      expect(isMissedDose(now: now, scheduledTime: '08:00'), isTrue);
    });
  });

  group('Priority threshold', () {
    test('priority >= 2 is high priority', () {
      expect(isHighPriority(2), isTrue);
      expect(isHighPriority(3), isTrue);
      expect(isHighPriority(10), isTrue);
    });

    test('priority < 2 is NOT high priority', () {
      expect(isHighPriority(0), isFalse);
      expect(isHighPriority(1), isFalse);
    });
  });

  group('Priority reminder time window (15 min before, 5 min window)', () {
    test('is NOT within window at exactly 15 minutes before (isAfter is exclusive)', () {
      final now = DateTime(2026, 5, 28, 8, 45); // 08:45 == reminderTime
      expect(isWithinPriorityWindow(now: now, scheduledTime: '09:00'), isFalse);
    });

    test('is within window 14 minutes before (1 min after reminder time)', () {
      final now = DateTime(2026, 5, 28, 8, 46); // 08:46
      expect(isWithinPriorityWindow(now: now, scheduledTime: '09:00'), isTrue);
    });

    test('is within window 11 minutes before (4 min after reminder time)', () {
      final now = DateTime(2026, 5, 28, 8, 49); // 08:49 → reminder at 08:45, diff=4min
      expect(isWithinPriorityWindow(now: now, scheduledTime: '09:00'), isTrue);
    });

    test('is NOT within window 10 minutes before (5 min after reminder time)', () {
      final now = DateTime(2026, 5, 28, 8, 50); // 08:50 → diff=5min, fails < 5
      expect(isWithinPriorityWindow(now: now, scheduledTime: '09:00'), isFalse);
    });

    test('is NOT within window before reminder time', () {
      final now = DateTime(2026, 5, 28, 8, 20); // 08:20 → before 08:45
      expect(isWithinPriorityWindow(now: now, scheduledTime: '09:00'), isFalse);
    });

    test('is NOT within window at scheduled time', () {
      final now = DateTime(2026, 5, 28, 9, 0); // 09:00 → diff=15min, fails < 5
      expect(isWithinPriorityWindow(now: now, scheduledTime: '09:00'), isFalse);
    });
  });

  group('Notification ID calculation', () {
    test('missed dose notification ID = baseId + groupNum', () {
      expect(missedDoseNotificationId(1), 800001);
      expect(missedDoseNotificationId(3), 800003);
      expect(missedDoseNotificationId(0), 800000);
    });

    test('priority notification ID = baseId + groupNum', () {
      expect(priorityNotificationId(1), 700001);
      expect(priorityNotificationId(2), 700002);
      expect(priorityNotificationId(0), 700000);
    });

    test('missed dose and priority IDs do not collide', () {
      // For any group number, the two ID ranges should never overlap
      for (int g = 0; g < 100; g++) {
        expect(missedDoseNotificationId(g) != priorityNotificationId(g), isTrue);
      }
    });
  });

  group('Pending count', () {
    test('counts only pending schedules', () {
      final schedules = [
        {'status': 'pending'},
        {'status': 'taken'},
        {'status': 'pending'},
        {'status': 'missed'},
      ];
      expect(pendingCount(schedules), 2);
    });

    test('returns 0 when no pending schedules', () {
      final schedules = [
        {'status': 'taken'},
        {'status': 'taken'},
      ];
      expect(pendingCount(schedules), 0);
    });

    test('returns full count when all pending', () {
      final schedules = [
        {'status': 'pending'},
        {'status': 'pending'},
        {'status': 'pending'},
      ];
      expect(pendingCount(schedules), 3);
    });

    test('returns 0 for empty list', () {
      expect(pendingCount([]), 0);
    });
  });

  group('All-taken check', () {
    test('returns true when all schedules are taken', () {
      final schedules = [
        {'status': 'taken'},
        {'status': 'taken'},
      ];
      expect(allTaken(schedules), isTrue);
    });

    test('returns false when any schedule is pending', () {
      final schedules = [
        {'status': 'taken'},
        {'status': 'pending'},
      ];
      expect(allTaken(schedules), isFalse);
    });

    test('returns true for empty list', () {
      // Vacuously true — no schedules means none are untaken
      expect(allTaken([]), isTrue);
    });

    test('returns false when any schedule is missed', () {
      final schedules = [
        {'status': 'taken'},
        {'status': 'missed'},
      ];
      expect(allTaken(schedules), isFalse);
    });
  });
}
