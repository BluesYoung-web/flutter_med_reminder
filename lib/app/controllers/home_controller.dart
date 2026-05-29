import 'package:nylo_framework/nylo_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/models/medicine.dart';
import '/app/models/schedule.dart';
import '/app/models/schedule_group.dart';
import '/app/services/alarm_service.dart';
import '/app/services/database_service.dart';
import '/app/services/home_dose_state_machine.dart';
import '/app/services/notification_service.dart';
import '/app/services/reminder_service.dart';
import '/app/services/schedule_engine.dart';
import '/app/utils/dose_time.dart';
import 'controller.dart';

class HomeController extends Controller {
  @override
  bool get singleton => true;

  final List<ScheduleGroup> _todayGroups = [];
  List<ScheduleGroup> get todayGroups => List.unmodifiable(_todayGroups);

  List<Medicine> _allMedicines = [];
  List<Medicine> get allMedicines => List.unmodifiable(_allMedicines);

  bool _busy = false;
  bool _hasGeneratedToday = false;

  String _nickname = '';
  String get nickname => _nickname;

  Future<void> loadNickname() async {
    final prefs = await SharedPreferences.getInstance();
    _nickname = prefs.getString('user_nickname') ?? '';
  }

  String get greeting {
    final hour = DateTime.now().hour;
    String timeGreeting;
    if (hour < 6) {
      timeGreeting = '夜深了';
    } else if (hour < 11) {
      timeGreeting = '早上好';
    } else if (hour < 14) {
      timeGreeting = '中午好';
    } else if (hour < 18) {
      timeGreeting = '下午好';
    } else {
      timeGreeting = '晚上好';
    }
    if (_nickname.isNotEmpty) {
      return '$timeGreeting，$_nickname';
    }
    return timeGreeting;
  }

  int get totalMedicineCount {
    int count = 0;
    for (final g in _todayGroups) {
      count += g.schedules.length;
    }
    return count;
  }

  int get takenMedicineCount {
    int count = 0;
    for (final g in _todayGroups) {
      count += g.schedules.where((s) => s.isTaken).length;
    }
    return count;
  }

  double get progress => totalMedicineCount == 0
      ? 0.0
      : takenMedicineCount / totalMedicineCount;

  Future<void> reloadData() async {
    await loadTodaySchedules();
    refreshPage();
  }

  Future<void> loadTodaySchedules() async {
    try {
      final date = DatabaseService.todayDateString();
      final scheduleRows = await DatabaseService.getSchedulesByDate(date);
      final medicineRows = await (await DatabaseService.database)
          .query('medicines');
      _allMedicines = medicineRows.map((r) => Medicine.fromJson(r)).toList();

      if (scheduleRows.isEmpty &&
          _allMedicines.isNotEmpty &&
          !_hasGeneratedToday) {
        await _generateTodaySchedules(_allMedicines, date);
        _hasGeneratedToday = true;
        return loadTodaySchedules();
      }

      _buildGroupsFromRows(scheduleRows, _allMedicines);
      _checkSmartReminders();
    } catch (e) {
      NyLogger.error('loadTodaySchedules error: $e');
    }
  }

  void _buildGroupsFromRows(List<Map<String, dynamic>> rows, List<Medicine> medicines) {
    final scheduleMap = <int, List<Schedule>>{};
    for (final row in rows) {
      final s = Schedule.fromJson(row);
      scheduleMap.putIfAbsent(s.groupNumber, () => []).add(s);
    }

    _todayGroups.clear();
    for (final entry in scheduleMap.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key))) {
      final groupNum = entry.key;
      final schedules = entry.value
        ..sort((a, b) {
          final cmp = a.sortOrder.compareTo(b.sortOrder);
          if (cmp != 0) return cmp;
          return (a.id ?? 0).compareTo(b.id ?? 0);
        });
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

    for (int i = 0; i < _todayGroups.length; i++) {
      final g = _todayGroups[i];
      if (g.groupNumber > 1) {
        final prev = _todayGroups.where((x) => x.groupNumber == g.groupNumber - 1).firstOrNull;
        g.previousGroupCompleted = prev?.isAllTaken ?? false;
      }
    }
  }

  Future<void> _generateTodaySchedules(
    List<Medicine> medicines,
    String date,
  ) async {
    final blueprints = ScheduleEngine.generateDailySchedule(medicines);
    final schedules = <Map<String, dynamic>>[];

    for (final bp in blueprints) {
      for (final medicine in bp.medicines) {
        schedules.add({
          'medicine_id': medicine.id,
          'group_number': bp.groupNumber,
          'scheduled_time': bp.scheduledTime,
          'date': date,
          'status': 'pending',
          'sort_order': 0,
        });
      }
    }

    await DatabaseService.insertSchedules(schedules);
  }

  ScheduleGroup? groupForSchedule(int scheduleId) {
    for (final g in _todayGroups) {
      if (g.schedules.any((s) => s.id == scheduleId)) return g;
    }
    return null;
  }

  Schedule? _findSchedule(int scheduleId) {
    for (final g in _todayGroups) {
      final schedule = g.schedules.where((s) => s.id == scheduleId).firstOrNull;
      if (schedule != null) return schedule;
    }
    return null;
  }

  Medicine? medicineForSchedule(Schedule schedule, ScheduleGroup group) {
    return group.medicines.where((m) => m.id == schedule.medicineId).firstOrNull;
  }

  Future<TakeMedicineResult> markMedicineAsTaken(
    int scheduleId, {
    bool forceEarly = false,
  }) async {
    if (_busy) {
      return const TakeMedicineResult(outcome: TakeMedicineOutcome.refreshed);
    }
    _busy = true;
    try {
      return await _doMarkMedicineAsTaken(scheduleId, forceEarly: forceEarly);
    } finally {
      _busy = false;
    }
  }

  Future<TakeMedicineResult> _doMarkMedicineAsTaken(
    int scheduleId, {
    bool forceEarly = false,
  }) async {
    final now = DateTime.now();
    var targetSchedule = _findSchedule(scheduleId);
    var group = groupForSchedule(scheduleId);
    if (targetSchedule == null || group == null) {
      await loadTodaySchedules();
      targetSchedule = _findSchedule(scheduleId);
      group = groupForSchedule(scheduleId);
    }
    if (targetSchedule == null || group == null) {
      return const TakeMedicineResult(outcome: TakeMedicineOutcome.refreshed);
    }
    if (targetSchedule.isTaken) {
      return const TakeMedicineResult(outcome: TakeMedicineOutcome.refreshed);
    }

    final state = HomeDoseStateMachine.pillState(
      targetSchedule,
      group,
      _todayGroups,
      now,
    );
    if (!forceEarly) {
      if (state == PillInteractState.alarmLocked) {
        return const TakeMedicineResult(outcome: TakeMedicineOutcome.refreshed);
      }
      if (state != PillInteractState.available) {
        return const TakeMedicineResult(outcome: TakeMedicineOutcome.refreshed);
      }
    }

    final takenAt = now.millisecondsSinceEpoch;
    final date = DatabaseService.todayDateString();
    final groupNumber = group.groupNumber;

    await DatabaseService.updateScheduleStatus(scheduleId, 'taken', takenAt: takenAt);
    await DatabaseService.clearIntervalUnlockFromSchedule(scheduleId);
    await AlarmService.cancelAlarm(scheduleId);

    await DatabaseService.insertHistorySafe({
      'medicine_id': targetSchedule.medicineId,
      'group_number': groupNumber,
      'date': date,
      'status': 'taken',
      'taken_at': takenAt,
      'created_at': takenAt,
    });

    await loadTodaySchedules();

    final refreshedGroup = _todayGroups
        .where((g) => g.groupNumber == groupNumber)
        .firstOrNull;
    if (refreshedGroup == null) {
      return const TakeMedicineResult(outcome: TakeMedicineOutcome.refreshed);
    }

    if (refreshedGroup.isAllTaken) {
      if (_todayGroups.every((g) => g.isAllTaken)) {
        await NotificationService.showEncouragement(
          title: '今日服药完成！',
          body: '太棒了，所有药品都已按时服用 🎉',
        );
        return TakeMedicineResult(
          outcome: TakeMedicineOutcome.dayCompleted,
          completedGroupNumber: groupNumber,
        );
      }
      return TakeMedicineResult(
        outcome: TakeMedicineOutcome.groupCompleted,
        completedGroupNumber: groupNumber,
      );
    }

    final next = HomeDoseStateMachine.nextForInterval(refreshedGroup, now);
    if (next != null) {
      final med = medicineForSchedule(next, refreshedGroup);
      return TakeMedicineResult(
        outcome: TakeMedicineOutcome.needsInterval,
        nextScheduleId: next.id,
        nextMedicineName: med?.name ?? '下一粒药',
      );
    }

    refreshPage();
    return const TakeMedicineResult(outcome: TakeMedicineOutcome.refreshed);
  }

  Future<void> applyIntervalToSchedule(int scheduleId, int minutes) async {
    final unlockAt = DoseTime.toMinuteEpoch(
      DateTime.now().add(Duration(minutes: minutes)),
    );
    await DatabaseService.updateScheduleIntervalUnlock(scheduleId, unlockAt);

    final group = groupForSchedule(scheduleId);
    final schedule = group?.schedules.where((s) => s.id == scheduleId).firstOrNull;
    final med = schedule != null && group != null
        ? medicineForSchedule(schedule, group)
        : null;

    await AlarmService.setMedicineAlarm(
      id: scheduleId,
      dateTime: DateTime.fromMillisecondsSinceEpoch(unlockAt),
      medicineName: med?.name ?? '服药提醒',
      dosage: med?.dosage,
    );

    await loadTodaySchedules();
    refreshPage();
  }

  Future<void> resetMedicineTaken(int scheduleId) async {
    if (_busy) return;
    _busy = true;
    try {
      await loadTodaySchedules();
      final group = groupForSchedule(scheduleId);
      if (group == null) return;

      final schedule = _findSchedule(scheduleId);
      if (schedule == null ||
          !HomeDoseStateMachine.canResetTaken(
            schedule,
            group,
            _todayGroups,
          )) {
        return;
      }

      final ordered = HomeDoseStateMachine.orderedSchedules(group);
      final idx = ordered.indexWhere((s) => s.id == scheduleId);
      if (idx < 0) return;

      final date = DatabaseService.todayDateString();
      final groupNumber = group.groupNumber;

      await _resetScheduleWithHistory(
        scheduleId: scheduleId,
        medicineId: ordered[idx].medicineId,
        groupNumber: groupNumber,
        date: date,
      );

      for (int i = idx + 1; i < ordered.length; i++) {
        final s = ordered[i];
        if (s.id != null) {
          await DatabaseService.clearIntervalUnlockFromSchedule(s.id!);
          await AlarmService.cancelAlarm(s.id!);
        }
      }

      await loadTodaySchedules();
      await setAlarmsForPendingGroups();
      refreshPage();
    } finally {
      _busy = false;
    }
  }

  Future<void> reorderActiveGroup(
    int groupNumber,
    int oldIndex,
    int newIndex,
  ) async {
    final group = _todayGroups.where((g) => g.groupNumber == groupNumber).firstOrNull;
    if (group == null) return;
    if (HomeDoseStateMachine.activeGroupNumber(_todayGroups) != groupNumber) {
      return;
    }

    final ordered = HomeDoseStateMachine.orderedSchedules(group);
    if (oldIndex < newIndex) newIndex -= 1;
    if (oldIndex < 0 || oldIndex >= ordered.length || newIndex < 0 || newIndex >= ordered.length) {
      return;
    }

    final item = ordered.removeAt(oldIndex);
    ordered.insert(newIndex, item);

    for (int i = 0; i < ordered.length; i++) {
      final id = ordered[i].id;
      if (id != null) {
        await DatabaseService.updateScheduleSortOrder(id, i);
      }
    }

    await loadTodaySchedules();
    refreshPage();
  }

  Future<void> setAlarmsForPendingGroups() async {
    await AlarmService.rescheduleAllPendingFromDatabase();
  }

  Future<void> _checkSmartReminders() async {
    try {
      await ReminderService.checkAndRemindMissedDoses();
      await ReminderService.sendPriorityReminders();
    } catch (e) {
      NyLogger.error('Smart reminder check failed: $e');
    }
  }

  Future<void> _resetScheduleWithHistory({
    required int scheduleId,
    required int medicineId,
    required int groupNumber,
    required String date,
  }) async {
    await DatabaseService.resetScheduleTaken(scheduleId);
    await DatabaseService.deleteHistoryForSchedule(
      medicineId: medicineId,
      groupNumber: groupNumber,
      date: date,
    );
    await AlarmService.cancelAlarm(scheduleId);
  }
}
