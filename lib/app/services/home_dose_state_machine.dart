import '/app/models/schedule.dart';
import '/app/models/schedule_group.dart';
import '/app/utils/dose_time.dart';

enum PillInteractState {
  groupLocked,
  locked,
  alarmLocked,
  available,
  taken,
}

enum TakeMedicineOutcome {
  refreshed,
  needsInterval,
  groupCompleted,
  dayCompleted,
}

class TakeMedicineResult {
  const TakeMedicineResult({
    required this.outcome,
    this.nextMedicineName,
    this.nextScheduleId,
    this.completedGroupNumber,
  });

  final TakeMedicineOutcome outcome;
  final String? nextMedicineName;
  final int? nextScheduleId;
  final int? completedGroupNumber;
}

class HomeDoseStateMachine {
  static int? activeGroupNumber(List<ScheduleGroup> groups) {
    for (final g in groups) {
      if (g.isAnyPending) return g.groupNumber;
    }
    return null;
  }

  static bool isGroupUnlocked(ScheduleGroup group, List<ScheduleGroup> groups) {
    if (group.groupNumber <= 1) return true;
    final prev = groups
        .where((g) => g.groupNumber == group.groupNumber - 1)
        .firstOrNull;
    return prev?.isAllTaken ?? false;
  }

  static List<Schedule> orderedSchedules(ScheduleGroup group) {
    final list = List<Schedule>.from(group.schedules);
    list.sort((a, b) {
      final cmp = a.sortOrder.compareTo(b.sortOrder);
      if (cmp != 0) return cmp;
      return (a.id ?? 0).compareTo(b.id ?? 0);
    });
    return list;
  }

  static bool isAlarmLocked(Schedule schedule, DateTime now) {
    return DoseTime.isMinuteLocked(schedule.intervalUnlockAt, now);
  }

  static Schedule? firstAvailablePill(
    ScheduleGroup group,
    List<ScheduleGroup> groups,
    DateTime now,
  ) {
    if (!isGroupUnlocked(group, groups)) return null;
    if (group.isAllTaken) return null;
    if (activeGroupNumber(groups) != group.groupNumber) return null;

    for (final s in orderedSchedules(group)) {
      if (s.isTaken) continue;
      if (isAlarmLocked(s, now)) continue;
      return s;
    }
    return null;
  }

  static PillInteractState pillState(
    Schedule schedule,
    ScheduleGroup group,
    List<ScheduleGroup> groups,
    DateTime now,
  ) {
    if (schedule.isTaken) return PillInteractState.taken;
    if (!isGroupUnlocked(group, groups)) return PillInteractState.groupLocked;
    if (activeGroupNumber(groups) != group.groupNumber) {
      return PillInteractState.groupLocked;
    }
    if (isAlarmLocked(schedule, now)) return PillInteractState.alarmLocked;

    final first = firstAvailablePill(group, groups, now);
    if (first?.id == schedule.id) return PillInteractState.available;
    return PillInteractState.locked;
  }

  static bool canDrag(
    Schedule schedule,
    ScheduleGroup group,
    List<ScheduleGroup> groups,
    DateTime now,
  ) {
    if (schedule.isTaken) return false;
    if (!isGroupUnlocked(group, groups)) return false;
    if (activeGroupNumber(groups) != group.groupNumber) return false;
    if (isAlarmLocked(schedule, now)) return false;
    return true;
  }

  /// 组内下一粒待设置间隔的药（跳过已服与已有间隔锁的）
  static Schedule? nextForInterval(ScheduleGroup group, DateTime now) {
    for (final s in orderedSchedules(group)) {
      if (s.isTaken) continue;
      if (isAlarmLocked(s, now)) continue;
      return s;
    }
    return null;
  }

  static Schedule? nextPendingInGroup(ScheduleGroup group) {
    for (final s in orderedSchedules(group)) {
      if (!s.isTaken) return s;
    }
    return null;
  }

  static bool canResetTaken(
    Schedule schedule,
    ScheduleGroup group,
    List<ScheduleGroup> groups,
  ) {
    if (!schedule.isTaken) return false;

    final ordered = orderedSchedules(group);
    final idx = ordered.indexWhere((s) => s.id == schedule.id);
    if (idx >= 0) {
      for (int i = idx + 1; i < ordered.length; i++) {
        if (ordered[i].isTaken) return false;
      }
    }

    for (final g in groups) {
      if (g.groupNumber <= group.groupNumber) continue;
      if (g.schedules.any((s) => s.isTaken)) return false;
    }
    return true;
  }

  static String formatClock(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  static String alarmUnlockLabel(Schedule schedule) {
    final unlockAt = schedule.intervalUnlockAt;
    if (unlockAt == null) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(unlockAt);
    return '⏰ ${formatClock(dt)} 可服用';
  }

  static String takenTimeLabel(Schedule schedule) {
    final takenAt = schedule.takenAt;
    if (takenAt == null) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(takenAt);
    return '🕐 ${formatClock(dt)} 服用';
  }

  static String groupLabel(int n) {
    const labels = ['', '一', '二', '三', '四', '五', '六'];
    return n <= labels.length - 1 ? labels[n] : '$n';
  }
}
