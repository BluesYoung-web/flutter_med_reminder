import 'dart:async';
import 'dart:io';

import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/controllers/home_controller.dart';
import '/app/services/alarm_service.dart';
import '/app/services/database_service.dart';
import '/app/services/alarm_taken_confirm_guard.dart';
import '/app/services/home_dose_actions.dart';
import '/app/services/home_refresh_service.dart';
import '/app/services/medicine_dose_action_service.dart';
import '/app/services/notification_service.dart';
import '/app/services/permission_service.dart';
import '/resources/widgets/od/od_medicine_alarm_dialog.dart';

/// 监听闹钟响铃，通过全局 SmartDialog 弹出服药确认。
class MedicineAlarmCoordinator {
  MedicineAlarmCoordinator._();

  static const _androidChannel = MethodChannel('nylo.dev/android');
  static const _dialogTag = 'medicine_alarm';
  static const _syncDebounceMs = 1500;
  static const _ringingPersistKey = 'ringing_schedule_id';
  static const _ringingPersistAtKey = 'ringing_schedule_at';

  static StreamSubscription<AlarmSet>? _ringingSubscription;
  static StreamSubscription<int>? _stoppedSubscription;
  static bool _dialogOpen = false;
  static bool _syncing = false;
  static int _lastSyncMs = 0;

  /// 本会话已处理过的 schedule id，避免响铃流短暂为空时重复弹窗。
  static final Set<int> _handledRingIds = {};
  static final Set<int> _skipStoppedConfirm = {};
  /// 正在响铃的 schedule id，用于区分用户点「已服用」与程序化 stop/set。
  static final Set<int> _activelyRingingIds = {};
  static bool _uiReady = false;

  static void markUiReady() => _uiReady = true;

  static bool get _canPresentAlarmUi =>
      _uiReady && !PermissionService.isInPermissionFlow;

  static void attach(GlobalKey<NavigatorState>? navigatorKey) {
    _ringingSubscription ??= Alarm.ringing.listen((alarmSet) {
      for (final alarm in alarmSet.alarms) {
        _activelyRingingIds.add(alarm.id);
        unawaited(_persistRingingSchedule(alarm.id));
      }
      unawaited(syncRingingAlarms());
    });
    // ignore: deprecated_member_use
    _stoppedSubscription ??= Alarm.updateStream.stream.listen((scheduleId) {
      unawaited(_onAlarmUpdateStream(scheduleId));
    });
    unawaited(processPendingActions());
    unawaited(syncRingingAlarms());
  }

  static void detach() {
    _ringingSubscription?.cancel();
    _ringingSubscription = null;
    _stoppedSubscription?.cancel();
    _stoppedSubscription = null;
    _dialogOpen = false;
    _syncing = false;
    _handledRingIds.clear();
    _skipStoppedConfirm.clear();
    _activelyRingingIds.clear();
  }

  /// updateStream 在 set/stop 时都会触发，只有本会话曾响铃的闹钟被用户停止才算确认服用。
  static Future<void> _onAlarmUpdateStream(int scheduleId) async {
    if (AlarmService.isRescheduling) return;
    if (AlarmTakenConfirmGuard.shouldIgnore(scheduleId)) return;
    if (_skipStoppedConfirm.remove(scheduleId)) return;
    if (_dialogOpen) return;

    final wasRinging = _activelyRingingIds.remove(scheduleId);
    final hadPersistedRinging = !wasRinging && await _consumePersistedRinging(scheduleId);
    final hadNativeRinging = !wasRinging &&
        !hadPersistedRinging &&
        await _wasNativeRinging(scheduleId);
    if (!wasRinging && !hadPersistedRinging && !hadNativeRinging) return;

    await confirmTakenAndRefresh(scheduleId, promptInterval: false);
  }

  /// 处理原生通知「已服用」或冷启动遗留的待确认记录。
  static Future<void> processPendingActions() async {
    if (!Platform.isAndroid) return;
    try {
      final pendingId = await _androidChannel.invokeMethod<int>(
        'consumePendingTakenScheduleId',
      );
      if (pendingId != null) {
        await confirmTakenAndRefresh(pendingId, promptInterval: false);
      }
    } on PlatformException {
      // ignore
    }
  }

  static Future<void> handleNotificationResponse(
    NotificationResponse response,
  ) async {
    final scheduleId = _parseScheduleId(response);
    if (scheduleId == null) return;

    if (response.actionId == 'taken') {
      await confirmTakenAndRefresh(scheduleId, promptInterval: false);
      return;
    }

    await AlarmService.wakeScreenForAlarm();
    await syncRingingAlarms(force: true);
  }

  static int? _parseScheduleId(NotificationResponse response) {
    if (response.actionId == 'taken') {
      final payloadId = _scheduleIdFromPayload(response.payload);
      if (payloadId != null) return payloadId;
    }
    final payloadId = _scheduleIdFromPayload(response.payload);
    return payloadId;
  }

  static int? _scheduleIdFromPayload(String? payload) {
    if (payload == null) return null;
    for (final prefix in ['medicine_alarm_taken:', 'medicine_alarm:']) {
      if (payload.startsWith(prefix)) {
        return int.tryParse(payload.substring(prefix.length));
      }
    }
    return null;
  }

  /// 应用从后台恢复或冷启动后，补检已在响铃的闹钟（流可能已错过事件）。
  static Future<void> syncRingingAlarms({bool force = false}) async {
    if (!_canPresentAlarmUi) return;
    if (_syncing) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (!force && nowMs - _lastSyncMs < _syncDebounceMs) return;
    _lastSyncMs = nowMs;
    _syncing = true;

    try {
      for (final alarm in Alarm.ringing.value.alarms) {
        _activelyRingingIds.add(alarm.id);
      }
      await processPendingActions();
      while (!_dialogOpen) {
        final scheduleId = await _nextScheduleToPresent();
        if (scheduleId == null) break;
        await _presentForSchedule(scheduleId);
      }
    } finally {
      _syncing = false;
    }
  }

  static Future<void> confirmTakenAndRefresh(
    int scheduleId, {
    bool promptInterval = true,
  }) async {
    await _stopRingingForSchedule(scheduleId);

    final controller =
        Nylo.instance.getController(HomeController) as HomeController?;
    if (controller != null) {
      final row = await DatabaseService.getScheduleRowById(scheduleId);
      if (row?['status'] == 'taken') {
        await HomeRefreshService.refreshTodaySchedules();
        _handledRingIds.add(scheduleId);
        return;
      }

      _handledRingIds.add(scheduleId);
      final group = controller.groupForSchedule(scheduleId);
      final groupNumber = group?.groupNumber ??
          (row?['group_number'] as int?) ??
          1;
      await controller.loadTodaySchedules();
      final result = await controller.markMedicineAsTaken(
        scheduleId,
        forceEarly: true,
      );
      await HomeDoseActions.presentTakeResult(
        controller,
        result,
        groupNumber,
        promptInterval: promptInterval,
      );
    } else {
      _handledRingIds.add(scheduleId);
      await MedicineDoseActionService.confirmTakenFromAlarm(scheduleId);
    }

    final rowAfter = await DatabaseService.getScheduleRowById(scheduleId);
    if (rowAfter?['status'] != 'taken') {
      await MedicineDoseActionService.confirmTakenFromAlarm(scheduleId);
    }
    await HomeRefreshService.refreshTodaySchedules();
  }

  static Future<void> _stopRingingForSchedule(int scheduleId) async {
    _skipStoppedConfirm.add(scheduleId);
    await _clearPersistedRinging();
    if (Platform.isAndroid) {
      try {
        await _androidChannel.invokeMethod<void>(
          'clearNativeRingingScheduleId',
        );
      } on PlatformException {
        // ignore
      }
    }
    await NotificationService.cancelMedicineAlarmBackup(scheduleId);
    await AlarmService.cancelAlarm(scheduleId);
    if (!Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod<void>(
        'stopNativeRingingService',
        scheduleId,
      );
    } on PlatformException {
      // ignore
    }
  }

  static Future<void> _persistRingingSchedule(int scheduleId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_ringingPersistKey, scheduleId);
    await prefs.setInt(
      _ringingPersistAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  static Future<bool> _consumePersistedRinging(int scheduleId) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getInt(_ringingPersistKey) != scheduleId) return false;
    final at = prefs.getInt(_ringingPersistAtKey) ?? 0;
    final ageMs = DateTime.now().millisecondsSinceEpoch - at;
    if (ageMs > const Duration(minutes: 30).inMilliseconds) {
      await _clearPersistedRinging();
      return false;
    }
    await _clearPersistedRinging();
    return true;
  }

  static Future<void> _clearPersistedRinging() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_ringingPersistKey);
    await prefs.remove(_ringingPersistAtKey);
  }

  static Future<bool> _wasNativeRinging(int scheduleId) async {
    if (!Platform.isAndroid) return false;
    try {
      final wasRinging = await _androidChannel.invokeMethod<bool>(
        'consumeNativeRingingScheduleId',
        scheduleId,
      );
      return wasRinging ?? false;
    } on PlatformException {
      return false;
    }
  }

  static Future<int?> _nextScheduleToPresent() async {
    for (final alarm in Alarm.ringing.value.alarms) {
      if (!_handledRingIds.contains(alarm.id)) return alarm.id;
    }

    if (!Alarm.android) return null;

    final now = DateTime.now();
    final alarms = await Alarm.getAlarms();
    for (final alarm in alarms) {
      if (alarm.dateTime.isAfter(now)) continue;
      if (_handledRingIds.contains(alarm.id)) continue;
      if (await Alarm.isRinging(alarm.id)) return alarm.id;
    }

    return null;
  }

  static Future<void> _presentForSchedule(int scheduleId) async {
    if (!_canPresentAlarmUi) return;
    if (_dialogOpen || _handledRingIds.contains(scheduleId)) return;
    if (SmartDialog.checkExist(tag: _dialogTag)) return;

    final info = await DatabaseService.getScheduleMedicineInfo(scheduleId);
    if (info == null) {
      _handledRingIds.add(scheduleId);
      _skipStoppedConfirm.add(scheduleId);
      await AlarmService.cancelAlarm(scheduleId);
      return;
    }

    final medicineName = info['medicine_name'] as String? ?? '药品';
    final dosage = info['medicine_dosage'] as String?;

    _dialogOpen = true;

    await NotificationService.cancelMedicineAlarmBackup(scheduleId);
    await AlarmService.wakeScreenForAlarm();

    final taken = await showOdMedicineAlarmDialog(
      medicineName: medicineName,
      dosage: dosage,
    );

    _dialogOpen = false;

    if (taken == true) {
      await confirmTakenAndRefresh(scheduleId);
      return;
    }

    _handledRingIds.add(scheduleId);
    _skipStoppedConfirm.add(scheduleId);
    await AlarmService.cancelAlarm(scheduleId);
  }
}
