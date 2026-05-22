import 'package:nylo_framework/nylo_framework.dart';
import '/app/models/medicine.dart';
import '/app/models/schedule.dart';
import '/app/models/schedule_group.dart';
import '/app/services/alarm_service.dart';
import '/app/services/database_service.dart';
import '/app/services/notification_service.dart';
import 'controller.dart';

class HomeController extends Controller {
  final List<ScheduleGroup> _todayGroups = [];
  List<ScheduleGroup> get todayGroups => List.unmodifiable(_todayGroups);

  bool _hasGeneratedToday = false;

  Future<void> loadTodaySchedules() async {
    try {
      final date = DatabaseService.todayDateString();
      final scheduleRows = await DatabaseService.getSchedulesByDate(date);
      final medicineRows = await (await DatabaseService.database)
          .query('medicines');
      final medicines = medicineRows.map((r) => Medicine.fromJson(r)).toList();

      if (scheduleRows.isEmpty && medicines.isNotEmpty && !_hasGeneratedToday) {
        await _generateTodaySchedules(medicines, date);
        _hasGeneratedToday = true;
        return loadTodaySchedules();
      }

      final scheduleMap = <int, List<Schedule>>{};
      for (final row in scheduleRows) {
        final s = Schedule.fromJson(row);
        scheduleMap.putIfAbsent(s.groupNumber, () => []).add(s);
      }

      _todayGroups.clear();
      for (final entry in scheduleMap.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key))) {
        final groupNum = entry.key;
        final schedules = entry.value;
        final groupMedicines = <Medicine>[];
        for (final s in schedules) {
          final m = medicines.where((med) => med.id == s.medicineId).firstOrNull;
          if (m != null) groupMedicines.add(m);
        }

        _todayGroups.add(ScheduleGroup(
          groupNumber: groupNum,
          scheduledTime: schedules.first.scheduledTime,
          schedules: schedules,
          medicines: groupMedicines,
        ));
      }
    } catch (e) {
      NyLogger.error('loadTodaySchedules error: $e');
    }
  }

  Future<void> _generateTodaySchedules(
    List<Medicine> medicines,
    String date,
  ) async {
    final defaultTimes = ['08:00', '12:00', '18:00', '21:00', '22:00', '23:00'];
    final schedules = <Map<String, dynamic>>[];

    for (final medicine in medicines) {
      for (int i = 0; i < medicine.frequency; i++) {
        final groupNum = i + 1;
        final time = defaultTimes[i % defaultTimes.length];
        schedules.add({
          'medicine_id': medicine.id,
          'group_number': groupNum,
          'scheduled_time': time,
          'date': date,
          'status': 'pending',
        });
      }
    }

    await DatabaseService.insertSchedules(schedules);
  }

  Future<void> markGroupAsTaken(int groupNumber, String date) async {
    final now = DateTime.now();
    final takenAt = now.millisecondsSinceEpoch;
    await DatabaseService.updateGroupStatus(
      groupNumber,
      date,
      'taken',
      takenAt: takenAt,
    );

    final group = _todayGroups.firstWhere((g) => g.groupNumber == groupNumber);
    for (final s in group.schedules) {
      if (s.id != null) {
        await AlarmService.cancelAlarm(s.id!);
        await DatabaseService.insertHistory({
          'medicine_id': s.medicineId,
          'group_number': groupNumber,
          'date': date,
          'status': 'taken',
          'taken_at': takenAt,
          'created_at': takenAt,
        });
      }
    }

    final nextGroup = _todayGroups
        .where((g) => g.groupNumber > groupNumber)
        .firstOrNull;
    if (nextGroup != null) {
      await _setAlarmForGroup(nextGroup);
    } else {
      await NotificationService.showEncouragement(
        title: '今日服药完成！',
        body: '太棒了，所有药品都已按时服用',
      );
    }

    await loadTodaySchedules();
    refreshPage();
  }

  Future<void> setAlarmsForPendingGroups() async {
    final activeGroup = _findActiveGroup();
    if (activeGroup != null) {
      await _setAlarmForGroup(activeGroup);
    }
  }

  ScheduleGroup? _findActiveGroup() {
    for (final group in _todayGroups) {
      if (group.isAnyPending) return group;
    }
    return null;
  }

  Future<void> _setAlarmForGroup(ScheduleGroup group) async {
    final parts = group.scheduledTime.split(':');
    final now = DateTime.now();
    var alarmTime = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    if (alarmTime.isBefore(now)) {
      alarmTime = alarmTime.add(const Duration(minutes: 1));
    }

    final medicineNames =
        group.medicines.map((m) => m.name).join(', ');
    final scheduleId = group.schedules.firstWhere((s) => s.id != null).id ??
        (group.groupNumber * 10000 + now.day * 100 + now.month);

    await AlarmService.setMedicineAlarm(
      id: scheduleId,
      dateTime: alarmTime,
      medicineName: medicineNames,
      dosage: group.medicines.length > 1 ? '共${group.medicines.length}种药品' : null,
    );
  }

  int get completedCount =>
      _todayGroups.where((g) => g.isAllTaken).length;

  int get totalGroupCount => _todayGroups.length;

  double get progress => totalGroupCount == 0
      ? 0.0
      : completedCount / totalGroupCount;
}
