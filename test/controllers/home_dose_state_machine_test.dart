import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_med_reminder/app/models/medicine.dart';
import 'package:flutter_med_reminder/app/models/schedule.dart';
import 'package:flutter_med_reminder/app/models/schedule_group.dart';
import 'package:flutter_med_reminder/app/services/home_dose_state_machine.dart';

ScheduleGroup _group({
  required int num,
  required List<Schedule> schedules,
  List<Medicine>? medicines,
}) {
  return ScheduleGroup(
    groupNumber: num,
    scheduledTime: '08:00',
    schedules: schedules,
    medicines: medicines ?? [],
  );
}

Schedule _schedule({
  required int id,
  required int medicineId,
  int group = 1,
  String status = 'pending',
  int? intervalUnlockAt,
  int sortOrder = 0,
}) {
  return Schedule(
    id: id,
    medicineId: medicineId,
    groupNumber: group,
    scheduledTime: '08:00',
    date: '2026-05-29',
    status: status,
    intervalUnlockAt: intervalUnlockAt,
    sortOrder: sortOrder,
  );
}

void main() {
  final now = DateTime(2026, 5, 29, 10, 0);

  group('HomeDoseStateMachine active group', () {
    test('first group with pending is active', () {
      final groups = [
        _group(num: 1, schedules: [_schedule(id: 1, medicineId: 1)]),
        _group(num: 2, schedules: [_schedule(id: 2, medicineId: 2, group: 2)]),
      ];
      expect(HomeDoseStateMachine.activeGroupNumber(groups), 1);
    });

    test('second group active when first complete', () {
      final groups = [
        _group(num: 1, schedules: [_schedule(id: 1, medicineId: 1, status: 'taken')]),
        _group(num: 2, schedules: [_schedule(id: 2, medicineId: 2, group: 2)]),
      ];
      expect(HomeDoseStateMachine.activeGroupNumber(groups), 2);
    });
  });

  group('HomeDoseStateMachine pill state', () {
    test('only first pending in active group is available', () {
      final g1 = _group(num: 1, schedules: [
        _schedule(id: 1, medicineId: 1, sortOrder: 0),
        _schedule(id: 2, medicineId: 2, sortOrder: 1),
      ]);
      final groups = [g1];

      expect(
        HomeDoseStateMachine.pillState(g1.schedules[0], g1, groups, now),
        PillInteractState.available,
      );
      expect(
        HomeDoseStateMachine.pillState(g1.schedules[1], g1, groups, now),
        PillInteractState.locked,
      );
    });

    test('alarm locked when interval not reached', () {
      final unlock = now.add(const Duration(minutes: 30)).millisecondsSinceEpoch;
      final g1 = _group(num: 1, schedules: [
        _schedule(id: 1, medicineId: 1, status: 'taken'),
        _schedule(id: 2, medicineId: 2, intervalUnlockAt: unlock),
      ]);
      final groups = [g1];

      expect(
        HomeDoseStateMachine.pillState(g1.schedules[1], g1, groups, now),
        PillInteractState.alarmLocked,
      );
    });

    test('same minute unlock is not alarm locked', () {
      final unlock = DateTime(2026, 5, 29, 10, 0, 45).millisecondsSinceEpoch;
      final sameMinute = DateTime(2026, 5, 29, 10, 0, 10);
      final g1 = _group(num: 1, schedules: [
        _schedule(id: 1, medicineId: 1, status: 'taken'),
        _schedule(id: 2, medicineId: 2, intervalUnlockAt: unlock),
      ]);
      final groups = [g1];

      expect(
        HomeDoseStateMachine.pillState(g1.schedules[1], g1, groups, sameMinute),
        isNot(PillInteractState.alarmLocked),
      );
    });

    test('later group is groupLocked', () {
      final g1 = _group(num: 1, schedules: [_schedule(id: 1, medicineId: 1)]);
      final g2 = _group(num: 2, schedules: [_schedule(id: 2, medicineId: 2, group: 2)]);
      final groups = [g1, g2];

      expect(
        HomeDoseStateMachine.pillState(g2.schedules[0], g2, groups, now),
        PillInteractState.groupLocked,
      );
    });
  });

  group('HomeDoseStateMachine labels', () {
    test('taken time label formats clock', () {
      final s = _schedule(id: 1, medicineId: 1, status: 'taken');
      s.takenAt = DateTime(2026, 5, 29, 8, 5).millisecondsSinceEpoch;
      expect(HomeDoseStateMachine.takenTimeLabel(s), '🕐 08:05 服用');
    });
  });

  group('HomeDoseStateMachine drag', () {
    test('sequential locked pill in active group is draggable', () {
      final g1 = _group(num: 1, schedules: [
        _schedule(id: 1, medicineId: 1, sortOrder: 0),
        _schedule(id: 2, medicineId: 2, sortOrder: 1),
      ]);
      expect(
        HomeDoseStateMachine.canDrag(g1.schedules[1], g1, [g1], now),
        isTrue,
      );
    });

    test('alarm locked pill is not draggable', () {
      final unlock = now.add(const Duration(minutes: 30)).millisecondsSinceEpoch;
      final g1 = _group(num: 1, schedules: [
        _schedule(id: 1, medicineId: 1, status: 'taken'),
        _schedule(id: 2, medicineId: 2, intervalUnlockAt: unlock),
      ]);
      expect(
        HomeDoseStateMachine.canDrag(g1.schedules[1], g1, [g1], now),
        isFalse,
      );
    });
  });
}
