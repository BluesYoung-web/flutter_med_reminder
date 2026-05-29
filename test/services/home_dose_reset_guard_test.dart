import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_med_reminder/app/models/medicine.dart';
import 'package:flutter_med_reminder/app/models/schedule.dart';
import 'package:flutter_med_reminder/app/models/schedule_group.dart';
import 'package:flutter_med_reminder/app/services/alarm_taken_confirm_guard.dart';
import 'package:flutter_med_reminder/app/services/home_dose_state_machine.dart';

ScheduleGroup _group({
  required int groupNumber,
  required List<Schedule> schedules,
}) {
  return ScheduleGroup(
    groupNumber: groupNumber,
    scheduledTime: '08:00',
    schedules: schedules,
    medicines: [Medicine(name: '药', id: 1)],
  );
}

void main() {
  group('canResetTaken', () {
    test('blocks when a later group has taken medicine', () {
      final g1 = _group(
        groupNumber: 1,
        schedules: [Schedule(id: 1, status: 'taken')],
      );
      final g2 = _group(
        groupNumber: 2,
        schedules: [Schedule(id: 2, status: 'taken')],
      );
      final groups = [g1, g2];

      expect(
        HomeDoseStateMachine.canResetTaken(g1.schedules.first, g1, groups),
        isFalse,
      );
    });

    test('allows when later groups are all pending', () {
      final g1 = _group(
        groupNumber: 1,
        schedules: [Schedule(id: 1, status: 'taken')],
      );
      final g2 = _group(
        groupNumber: 2,
        schedules: [Schedule(id: 2, status: 'pending')],
      );
      final groups = [g1, g2];

      expect(
        HomeDoseStateMachine.canResetTaken(g1.schedules.first, g1, groups),
        isTrue,
      );
    });

    test('blocks when a later pill in same group is taken', () {
      final g1 = _group(
        groupNumber: 1,
        schedules: [
          Schedule(id: 1, status: 'taken', sortOrder: 0),
          Schedule(id: 2, status: 'taken', sortOrder: 1),
        ],
      );

      expect(
        HomeDoseStateMachine.canResetTaken(g1.schedules.first, g1, [g1]),
        isFalse,
      );
    });
  });

  group('AlarmTakenConfirmGuard', () {
    test('ignores events within suppress window', () async {
      AlarmTakenConfirmGuard.suppress(42, duration: const Duration(seconds: 2));
      expect(AlarmTakenConfirmGuard.shouldIgnore(42), isTrue);
      expect(AlarmTakenConfirmGuard.shouldIgnore(42), isTrue);
    });
  });
}
