import 'package:nylo_framework/nylo_framework.dart';
import '/app/models/medicine.dart';
import '/app/services/database_service.dart';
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
    refreshPage();
  }

  Future<void> updateMedicine(Medicine medicine) async {
    final db = await DatabaseService.database;
    medicine.updatedAt = DateTime.now().millisecondsSinceEpoch;
    await db.update(
      'medicines',
      medicine.toJson(),
      where: 'id = ?',
      whereArgs: [medicine.id],
    );
    final index = _medicines.indexWhere((m) => m.id == medicine.id);
    if (index >= 0) {
      _medicines[index] = medicine;
      refreshPage();
    }
  }

  Future<void> deleteMedicine(int id) async {
    final db = await DatabaseService.database;
    await db.delete('medicines', where: 'id = ?', whereArgs: [id]);
    _medicines.removeWhere((m) => m.id == id);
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

    final defaultTimes = ['08:00', '12:00', '18:00', '21:00', '22:00', '23:00'];
    final schedules = <Map<String, dynamic>>[];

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

    await DatabaseService.insertSchedules(schedules);
  }
}
