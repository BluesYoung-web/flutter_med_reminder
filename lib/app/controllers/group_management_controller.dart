import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/controllers/controller.dart';
import '/app/models/medicine.dart';
import '/app/services/alarm_service.dart';
import '/app/services/database_service.dart';
import '/app/services/schedule_engine.dart';
import '/app/utils/dose_time.dart';

class GroupManagementController extends Controller {
  List<Medicine> _allMedicines = [];
  final Map<int, List<Medicine>> _groupMap = {};
  final Map<int, String> _groupTimes = {};

  List<MapEntry<int, List<Medicine>>> get sortedGroups {
    final entries = _groupMap.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return entries;
  }

  String timeForGroup(int groupNum) => _groupTimes[groupNum] ?? '08:00';

  @override
  construct(BuildContext context) async {
    super.construct(context);
  }

  Future<void> loadData() async {
    final db = await DatabaseService.database;
    final rows = await db.query('medicines', orderBy: 'priority DESC');
    _allMedicines = rows.map((r) => Medicine.fromJson(r)).toList();

    final date = DatabaseService.todayDateString();
    final scheduleRows = await DatabaseService.getSchedulesByDate(date);
    final timeMap = <int, String>{};
    for (final row in scheduleRows) {
      final groupNum = row['group_number'] as int;
      timeMap.putIfAbsent(groupNum, () => row['scheduled_time'] as String);
    }

    _groupMap.clear();
    _groupTimes.clear();
    const defaultTimes = ['08:00', '12:00', '18:00', '21:00', '22:00', '23:00'];

    for (final m in _allMedicines) {
      for (int i = 0; i < m.frequency; i++) {
        final groupNum = i + 1;
        _groupMap.putIfAbsent(groupNum, () => []).add(m);
        _groupTimes.putIfAbsent(
          groupNum,
          () => timeMap[groupNum] ?? defaultTimes[i % defaultTimes.length],
        );
      }
    }
  }

  Future<void> updateGroupTime(int groupNum, TimeOfDay picked) async {
    final newTime =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    _groupTimes[groupNum] = newTime;

    final date = DatabaseService.todayDateString();
    final affected = await DatabaseService.updateGroupScheduleTime(
      groupNum,
      newTime,
      date,
    );

    final prefs = await SharedPreferences.getInstance();
    final alarmEnabled = prefs.getBool('alarm_enabled') ?? true;
    final now = DateTime.now();

    for (final row in affected) {
      final scheduleId = row['id'] as int?;
      if (scheduleId == null) continue;

      await AlarmService.cancelAlarm(scheduleId);
      if (!alarmEnabled) continue;

      final scheduleDate = row['date'] as String;
      final intervalUnlock = row['interval_unlock_at'] as int?;
      final DateTime triggerAt;
      if (intervalUnlock != null &&
          DoseTime.isMinuteLocked(intervalUnlock, now)) {
        triggerAt = DateTime.fromMillisecondsSinceEpoch(intervalUnlock);
      } else {
        triggerAt = ScheduleEngine.parseTime(
          newTime,
          DateTime.parse(scheduleDate),
        );
      }

      final medicineId = row['medicine_id'] as int;
      final med = _allMedicines.where((m) => m.id == medicineId).firstOrNull;

      await AlarmService.setMedicineAlarm(
        id: scheduleId,
        dateTime: triggerAt,
        medicineName: med?.name ?? '服药提醒',
        dosage: med?.dosage,
      );
    }
  }
}
