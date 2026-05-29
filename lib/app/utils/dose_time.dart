/// 服药/闹钟时间统一按「分钟」粒度处理，忽略秒与毫秒。
class DoseTime {
  DoseTime._();

  static DateTime truncateToMinute(DateTime value) => DateTime(
        value.year,
        value.month,
        value.day,
        value.hour,
        value.minute,
      );

  static int toMinuteEpoch(DateTime value) =>
      truncateToMinute(value).millisecondsSinceEpoch;

  static bool isBeforeMinute(DateTime value, DateTime other) =>
      truncateToMinute(value).isBefore(truncateToMinute(other));

  /// 间隔锁是否仍未到可服用分钟（unlockAt 为毫秒时间戳）。
  static bool isMinuteLocked(int? unlockAtMillis, DateTime now) {
    if (unlockAtMillis == null) return false;
    return isBeforeMinute(
      now,
      DateTime.fromMillisecondsSinceEpoch(unlockAtMillis),
    );
  }
}
