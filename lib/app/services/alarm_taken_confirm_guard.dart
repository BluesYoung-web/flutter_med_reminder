/// 抑制 alarm 插件 updateStream 在「设闹钟 / 重调度」时误触发「已服用」。
class AlarmTakenConfirmGuard {
  AlarmTakenConfirmGuard._();

  static final Map<int, int> _suppressUntilMs = {};

  static void suppress(
    int scheduleId, {
    Duration duration = const Duration(seconds: 15),
  }) {
    _suppressUntilMs[scheduleId] =
        DateTime.now().add(duration).millisecondsSinceEpoch;
  }

  static bool shouldIgnore(int scheduleId) {
    final until = _suppressUntilMs[scheduleId];
    if (until == null) return false;
    if (DateTime.now().millisecondsSinceEpoch < until) return true;
    _suppressUntilMs.remove(scheduleId);
    return false;
  }
}
