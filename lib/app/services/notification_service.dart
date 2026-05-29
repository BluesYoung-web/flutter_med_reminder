import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

typedef NotificationResponseHandler = void Function(NotificationResponse response);

class NotificationService {
  static const _alarmChannelId = 'medicine_alarm_channel';
  static const _alarmChannelName = '服药闹钟';

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> init({
    NotificationResponseHandler? onNotificationResponse,
  }) async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      final timeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.local);
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _notifications.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse:
          onNotificationResponse ?? _onNotificationResponse,
    );

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _alarmChannelId,
          _alarmChannelName,
          description: '服药时间到达时的闹钟提醒',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
    }

    await _dispatchLaunchNotificationResponse(onNotificationResponse);

    _initialized = true;
  }

  /// 冷启动时用户点击了通知操作按钮，需主动读取启动详情。
  static Future<void> _dispatchLaunchNotificationResponse(
    NotificationResponseHandler? onNotificationResponse,
  ) async {
    if (onNotificationResponse == null) return;
    try {
      final launchDetails =
          await _notifications.getNotificationAppLaunchDetails();
      final response = launchDetails?.notificationResponse;
      if (launchDetails?.didNotificationLaunchApp == true && response != null) {
        onNotificationResponse(response);
      }
    } catch (_) {
      // ignore
    }
  }

  static void _onNotificationResponse(NotificationResponse response) {
    // 默认无操作；main.dart 注入时会覆盖为亮屏 + 同步闹钟。
  }

  static NotificationDetails _alarmDetails({required int scheduleId}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _alarmChannelId,
        _alarmChannelName,
        channelDescription: '服药时间到达时的闹钟提醒',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        visibility: NotificationVisibility.public,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            'taken',
            '已服用',
            showsUserInterface: true,
            cancelNotification: true,
          ),
        ],
      ),
      iOS: const DarwinNotificationDetails(
        presentSound: true,
        presentAlert: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
    );
  }

  /// 原生 alarm 插件在后台失败时的备份：由系统 AlarmManager 在后台响铃/通知。
  static Future<void> scheduleMedicineAlarmBackup({
    required int id,
    required DateTime dateTime,
    required String title,
    required String body,
  }) async {
    if (!_initialized) return;
    if (dateTime.isBefore(DateTime.now())) return;

    await _notifications.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(dateTime, tz.local),
      title: title,
      body: body,
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      notificationDetails: _alarmDetails(scheduleId: id),
      payload: 'medicine_alarm_taken:$id',
    );
  }

  static Future<void> cancelMedicineAlarmBackup(int id) async {
    if (!_initialized) return;
    await _notifications.cancel(id: id);
  }

  static Future<void> cancelAllMedicineAlarmBackups() async {
    if (!_initialized) return;
    await _notifications.cancelAll();
  }

  static Future<void> showReminder({
    required int id,
    required String title,
    required String body,
  }) async {
    await _notifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'med_reminder_channel',
          '服药提醒',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  static Future<void> showEncouragement({
    required String title,
    required String body,
  }) async {
    await _notifications.show(
      id: 999999,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'med_reminder_encouragement',
          '鼓励提示',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
