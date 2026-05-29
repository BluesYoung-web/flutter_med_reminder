import 'dart:io';

import 'package:alarm/alarm.dart';
import 'package:flutter/services.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/services/alarm_taken_confirm_guard.dart';
import '/app/services/database_service.dart';
import '/app/services/notification_service.dart';
import '/app/services/permission_service.dart';
import '/app/utils/alarm_trigger_time.dart';
import '/app/utils/dose_time.dart';

class AlarmService {
  static const _androidChannel = MethodChannel('nylo.dev/android');

  static bool _initialized = false;

  /// 批量重调度期间为 true，避免 updateStream 误判为「已服用」。
  static bool isRescheduling = false;

  static Future<void> init() async {
    if (_initialized) return;
    await Alarm.init();
    _initialized = true;
  }

  /// 切后台前/回前台时重新把已存闹钟交给原生 AlarmManager（Dart 定时器在后台会被停掉）。
  static Future<void> refreshNativeAlarms() async {
    if (!_initialized) return;
    await Alarm.checkAlarm();
    if (Platform.isAndroid) {
      try {
        await _androidChannel.invokeMethod<void>('rescheduleNativeAlarms');
      } on PlatformException catch (e) {
        NyLogger.error('rescheduleNativeAlarms failed: $e');
      }
    }
  }

  /// 熄屏响铃时点亮屏幕并拉到前台（依赖 MainActivity 锁屏显示能力）。
  static Future<void> wakeScreenForAlarm() async {
    if (!Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod<void>('wakeScreenForAlarm');
    } on PlatformException catch (e) {
      NyLogger.error('wakeScreenForAlarm failed: $e');
    }
  }

  /// 从数据库重注册所有待服用的闹钟（冷启动、切后台、杀进程恢复后补登记）。
  static Future<void> rescheduleAllPendingFromDatabase() async {
    if (!_initialized) return;
    if (PermissionService.isInPermissionFlow) return;

    isRescheduling = true;
    try {
      await _rescheduleAllPendingFromDatabase();
    } finally {
      isRescheduling = false;
    }
  }

  static Future<void> _rescheduleAllPendingFromDatabase() async {
    await refreshNativeAlarms();

    final prefs = await SharedPreferences.getInstance();
    final alarmEnabled = prefs.getBool('alarm_enabled') ?? true;
    if (!alarmEnabled) {
      await cancelAll();
      return;
    }

    if (!await PermissionService.canScheduleExactAlarms()) {
      NyLogger.error(
        'Exact alarm not allowed; skipped rescheduleAllPendingFromDatabase.',
      );
      return;
    }

    final rows = await DatabaseService.getPendingSchedulesFromToday();
    final now = DateTime.now();
    final keepIds = <int>{};

    for (final row in rows) {
      final scheduleId = row['id'] as int?;
      if (scheduleId == null) continue;

      final triggerAt = resolveAlarmTriggerAt(
        scheduledTime: row['scheduled_time'] as String? ?? '08:00',
        date: row['date'] as String? ?? DatabaseService.todayDateString(),
        intervalUnlockAt: row['interval_unlock_at'] as int?,
        now: now,
      );

      if (triggerAt == null) {
        await NotificationService.cancelMedicineAlarmBackup(scheduleId);
        continue;
      }

      keepIds.add(scheduleId);
      await setMedicineAlarm(
        id: scheduleId,
        dateTime: triggerAt,
        medicineName: row['medicine_name'] as String? ?? '服药提醒',
        dosage: row['medicine_dosage'] as String?,
      );
    }

    final stored = await Alarm.getAlarms();
    for (final alarm in stored) {
      if (!keepIds.contains(alarm.id)) {
        await cancelAlarm(alarm.id);
      }
    }

    await _syncAlarmGuardService();
    await syncNativeAlarmStore();
  }

  static Future<bool> setMedicineAlarm({
    required int id,
    required DateTime dateTime,
    required String medicineName,
    String? dosage,
    double volume = 0.8,
    bool vibrate = true,
  }) async {
    final now = DateTime.now();
    final triggerAt = DoseTime.truncateToMinute(dateTime);
    final nowMinute = DoseTime.truncateToMinute(now);
    if (triggerAt.isBefore(nowMinute)) {
      return false;
    }

    if (!await PermissionService.canScheduleExactAlarms()) {
      NyLogger.error(
        'Exact alarm not allowed; native alarm will not fire in background.',
      );
      return false;
    }

    final body = dosage != null
        ? '该服用 $medicineName ($dosage) 了'
        : '该服用 $medicineName 了';

    final alarmSettings = AlarmSettings(
      id: id,
      dateTime: triggerAt,
      loopAudio: true,
      vibrate: vibrate,
      warningNotificationOnKill: true,
      androidFullScreenIntent: true,
      androidStopAlarmOnTermination: false,
      volumeSettings: VolumeSettings.fixed(
        volume: volume,
        volumeEnforced: true,
      ),
      notificationSettings: NotificationSettings(
        title: '服药提醒',
        body: body,
        stopButton: '已服用',
      ),
    );

    AlarmTakenConfirmGuard.suppress(id);
    final scheduled = await Alarm.set(alarmSettings: alarmSettings);
    if (!scheduled) {
      NyLogger.error('Alarm.set failed for schedule id $id');
      return false;
    }

    final stored = await Alarm.getAlarm(id);
    if (stored == null) {
      NyLogger.error('Alarm id $id not found in storage after set');
      return false;
    }

    await NotificationService.scheduleMedicineAlarmBackup(
      id: id,
      dateTime: triggerAt,
      title: '服药提醒',
      body: body,
    );

    await _syncAlarmGuardService();
    await syncNativeAlarmStore();
    return true;
  }

  /// 将待服用闹钟同步到原生 AlarmManager（划掉后台后仍可响铃）。
  static Future<void> syncNativeAlarmStore() async {
    if (!Platform.isAndroid) return;
    try {
      final rows = await DatabaseService.getPendingSchedulesFromToday();
      final now = DateTime.now();
      final payload = <Map<String, dynamic>>[];

      for (final row in rows) {
        final scheduleId = row['id'] as int?;
        if (scheduleId == null) continue;

        final triggerAt = resolveAlarmTriggerAt(
          scheduledTime: row['scheduled_time'] as String? ?? '08:00',
          date: row['date'] as String? ?? DatabaseService.todayDateString(),
          intervalUnlockAt: row['interval_unlock_at'] as int?,
          now: now,
        );
        if (triggerAt == null) continue;

        final name = row['medicine_name'] as String? ?? '服药提醒';
        final dosage = row['medicine_dosage'] as String?;
        final body = dosage != null
            ? '该服用 $name ($dosage) 了'
            : '该服用 $name 了';

        payload.add({
          'id': scheduleId,
          'triggerAtMs': triggerAt.millisecondsSinceEpoch,
          'title': '服药提醒',
          'body': body,
        });
      }

      await _androidChannel.invokeMethod<void>(
        'syncNativeMedicineAlarms',
        payload,
      );
    } on PlatformException catch (e) {
      NyLogger.error('syncNativeAlarmStore failed: $e');
    }
  }

  static Future<bool> cancelAlarm(int id) async {
    AlarmTakenConfirmGuard.suppress(id);
    await NotificationService.cancelMedicineAlarmBackup(id);
    final stopped = await Alarm.stop(id);
    await _syncAlarmGuardService();
    await syncNativeAlarmStore();
    return stopped;
  }

  static Future<void> cancelAll() async {
    await NotificationService.cancelAllMedicineAlarmBackups();
    await Alarm.stopAll();
    await _syncAlarmGuardService();
    await syncNativeAlarmStore();
  }

  static Future<bool> isAlarmRinging(int id) async {
    return await Alarm.isRinging(id);
  }

  static Future<void> _syncAlarmGuardService() async {
    if (!Platform.isAndroid) return;
    try {
      final hasAlarms = (await Alarm.getAlarms()).isNotEmpty;
      if (hasAlarms) {
        await _androidChannel.invokeMethod<void>('startAlarmGuardService');
      } else {
        await _androidChannel.invokeMethod<void>('stopAlarmGuardService');
      }
    } on PlatformException catch (e) {
      NyLogger.error('syncAlarmGuardService failed: $e');
    }
  }
}
