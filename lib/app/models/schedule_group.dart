import '/app/models/medicine.dart';
import '/app/models/schedule.dart';

class ScheduleGroup {
  final int groupNumber;
  final String scheduledTime;
  final List<Schedule> schedules;
  final List<Medicine> medicines;

  ScheduleGroup({
    required this.groupNumber,
    required this.scheduledTime,
    required this.schedules,
    required this.medicines,
  });

  bool get isAllTaken => schedules.every((s) => s.isTaken);
  bool get isAnyPending => schedules.any((s) => s.isPending);
  bool get isLocked {
    if (groupNumber == 1) return false;
    return !isAllTaken && !isAnyPending;
  }

  int get pendingCount => schedules.where((s) => s.isPending).length;
  int get totalCount => schedules.length;
}
