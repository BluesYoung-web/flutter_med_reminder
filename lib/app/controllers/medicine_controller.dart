import 'package:nylo_framework/nylo_framework.dart';
import '/app/models/medicine.dart';
import '/app/services/alarm_service.dart';
import '/app/services/database_service.dart';
import '/app/services/home_refresh_service.dart';
import 'controller.dart';

class MedicineController extends Controller {
  final List<Medicine> _medicines = [];

  List<Medicine> get medicines => List.unmodifiable(_medicines);

  Future<void> loadMedicines() async {
    try {
      final db = await DatabaseService.database;
      final rows = await db.query('medicines', orderBy: 'priority DESC, created_at DESC');
      _medicines.clear();
      _medicines.addAll(rows.map((r) => Medicine.fromJson(r)));
    } catch (e) {
      NyLogger.error('loadMedicines error: $e');
    }
  }

  Future<void> addMedicine(Medicine medicine) async {
    final db = await DatabaseService.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    medicine.createdAt = now;
    medicine.updatedAt = now;
    final id = await db.insert('medicines', medicine.toJson());
    medicine.id = id;
    _medicines.add(medicine);
    _medicines.sort((a, b) => b.priority.compareTo(a.priority));
    await _generateSchedulesForMedicine(medicine);
    await HomeRefreshService.refreshTodaySchedules();
    refreshPage();
  }

  Future<void> updateMedicine(Medicine medicine) async {
    final db = await DatabaseService.database;

    // 检查频率是否变化
    int? oldFrequency;
    final index = _medicines.indexWhere((m) => m.id == medicine.id);
    if (index >= 0) {
      oldFrequency = _medicines[index].frequency;
    }

    medicine.updatedAt = DateTime.now().millisecondsSinceEpoch;
    await db.update(
      'medicines',
      medicine.toJson(),
      where: 'id = ?',
      whereArgs: [medicine.id],
    );

    if (index >= 0) {
      _medicines[index] = medicine;
    }

    // 频率变了：删除今天所有 pending schedules 并重新生成
    if (oldFrequency != null && oldFrequency != medicine.frequency) {
      final date = DatabaseService.todayDateString();
      final pendingSchedules = await db.query(
        'schedules',
        where: 'medicine_id = ? AND date = ? AND status = ?',
        whereArgs: [medicine.id, date, 'pending'],
      );
      for (final s in pendingSchedules) {
        final scheduleId = s['id'] as int?;
        if (scheduleId != null) {
          await AlarmService.cancelAlarm(scheduleId);
        }
      }
      await db.delete(
        'schedules',
        where: 'medicine_id = ? AND date = ? AND status = ?',
        whereArgs: [medicine.id, date, 'pending'],
      );
      await _generateSchedulesForMedicine(medicine);
    }

    await HomeRefreshService.refreshTodaySchedules();
    refreshPage();
  }

  Future<void> deleteMedicine(int id) async {
    final db = await DatabaseService.database;

    // 取消该药品所有日期的 pending 闹钟
    final schedules = await db.query(
      'schedules',
      where: 'medicine_id = ? AND status = ?',
      whereArgs: [id, 'pending'],
    );
    for (final s in schedules) {
      final scheduleId = s['id'] as int?;
      if (scheduleId != null) {
        await AlarmService.cancelAlarm(scheduleId);
      }
    }

    await db.delete('medicines', where: 'id = ?', whereArgs: [id]);
    _medicines.removeWhere((m) => m.id == id);
    await HomeRefreshService.refreshTodaySchedules();
    refreshPage();
  }

  Future<void> setAsPriority(int id) async {
    if (_medicines.isEmpty) return;
    final maxPriority = _medicines.map((m) => m.priority).fold<int>(0, (a, b) => a > b ? a : b);
    final db = await DatabaseService.database;
    await db.update('medicines', {'priority': maxPriority + 1}, where: 'id = ?', whereArgs: [id]);
    await loadMedicines();
    refreshPage();
  }

  Future<void> reorderMedicines(List<Medicine> newOrder) async {
    final db = await DatabaseService.database;
    for (int i = 0; i < newOrder.length; i++) {
      newOrder[i].priority = newOrder.length - i;
      await db.update(
        'medicines',
        {'priority': newOrder[i].priority},
        where: 'id = ?',
        whereArgs: [newOrder[i].id],
      );
    }
    _medicines.clear();
    _medicines.addAll(newOrder);
    refreshPage();
  }

  Future<Medicine?> getMedicineById(int id) async {
    final existing = _medicines.where((m) => m.id == id).firstOrNull;
    if (existing != null) return existing;

    final db = await DatabaseService.database;
    final rows = await db.query('medicines', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Medicine.fromJson(rows.first);
  }

  Future<void> _generateSchedulesForMedicine(Medicine medicine) async {
    final date = DatabaseService.todayDateString();
    final times = _defaultTimesForFrequency(medicine.frequency);
    final schedules = <Map<String, dynamic>>[];

    for (int i = 0; i < medicine.frequency; i++) {
      schedules.add({
        'medicine_id': medicine.id,
        'group_number': i + 1,
        'scheduled_time': times[i],
        'date': date,
        'status': 'pending',
        'sort_order': 0,
      });
    }

    await DatabaseService.insertSchedules(schedules);
  }

  List<String> _defaultTimesForFrequency(int frequency) {
    const startHour = 7;
    const endHour = 21;
    if (frequency == 1) return ['08:00'];
    final interval = (endHour - startHour) / (frequency - 1);
    return List.generate(frequency, (i) {
      final hour = (startHour + i * interval).round();
      return '${hour.toString().padLeft(2, '0')}:00';
    });
  }
}
