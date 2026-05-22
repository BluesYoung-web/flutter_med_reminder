import 'package:alarm/alarm.dart';

class AlarmService {
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    await Alarm.init();
    _initialized = true;
  }

  static Future<void> setMedicineAlarm({
    required int id,
    required DateTime dateTime,
    required String medicineName,
    String? dosage,
    double volume = 0.8,
    bool vibrate = true,
  }) async {
    final now = DateTime.now();
    if (dateTime.isBefore(now)) {
      return;
    }

    final alarmSettings = AlarmSettings(
      id: id,
      dateTime: dateTime,
      loopAudio: true,
      vibrate: vibrate,
      warningNotificationOnKill: true,
      androidFullScreenIntent: true,
      volumeSettings: VolumeSettings.fixed(
        volume: volume,
        volumeEnforced: true,
      ),
      notificationSettings: NotificationSettings(
        title: '服药提醒',
        body: dosage != null
            ? '该服用 $medicineName ($dosage) 了'
            : '该服用 $medicineName 了',
        stopButton: '我知道了',
      ),
    );

    await Alarm.set(alarmSettings: alarmSettings);
  }

  static Future<bool> cancelAlarm(int id) async {
    return await Alarm.stop(id);
  }

  static Future<void> cancelAll() async {
    await Alarm.stopAll();
  }

  static Future<bool> isAlarmRinging(int id) async {
    return await Alarm.isRinging(id);
  }
}
