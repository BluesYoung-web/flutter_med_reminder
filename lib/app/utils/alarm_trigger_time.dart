import '/app/services/schedule_engine.dart';
import '/app/utils/dose_time.dart';

/// 根据 schedule 字段计算下一次闹钟触发时间（分钟粒度）。
DateTime? resolveAlarmTriggerAt({
  required String scheduledTime,
  required String date,
  required int? intervalUnlockAt,
  required DateTime now,
}) {
  final nowMinute = DoseTime.truncateToMinute(now);
  late final DateTime triggerAt;

  if (intervalUnlockAt != null &&
      DoseTime.isMinuteLocked(intervalUnlockAt, now)) {
    triggerAt = DoseTime.truncateToMinute(
      DateTime.fromMillisecondsSinceEpoch(intervalUnlockAt),
    );
  } else {
    triggerAt = DoseTime.truncateToMinute(
      ScheduleEngine.parseTime(scheduledTime, DateTime.parse(date)),
    );
  }

  if (triggerAt.isBefore(nowMinute)) return null;
  return triggerAt;
}
