import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:flutter_med_reminder/app/services/database_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    final db = await DatabaseService.database;
    await db.delete('schedules');
    await db.delete('medicines');
  });

  group('updateGroupScheduleTime', () {
    late int medicineId;
    late String today;

    setUp(() async {
      today = DatabaseService.todayDateString();
      final db = await DatabaseService.database;
      medicineId = await db.insert('medicines', {
        'name': '测试药',
        'frequency': 2,
        'priority': 1,
      });
    });

    Future<int> insertSchedule({
      required int groupNumber,
      required String date,
      required String time,
      required String status,
    }) async {
      final db = await DatabaseService.database;
      return db.insert('schedules', {
        'medicine_id': medicineId,
        'group_number': groupNumber,
        'scheduled_time': time,
        'date': date,
        'status': status,
      });
    }

    String tomorrow() {
      final d = DateTime.parse(today).add(const Duration(days: 1));
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }

    test('updates today all statuses and future pending only', () async {
      await insertSchedule(
        groupNumber: 1,
        date: today,
        time: '08:00',
        status: 'taken',
      );
      final todayPendingId = await insertSchedule(
        groupNumber: 1,
        date: today,
        time: '08:00',
        status: 'pending',
      );
      await insertSchedule(
        groupNumber: 1,
        date: tomorrow(),
        time: '08:00',
        status: 'pending',
      );
      await insertSchedule(
        groupNumber: 1,
        date: tomorrow(),
        time: '08:00',
        status: 'taken',
      );
      await insertSchedule(
        groupNumber: 2,
        date: tomorrow(),
        time: '12:00',
        status: 'pending',
      );

      final affected = await DatabaseService.updateGroupScheduleTime(
        1,
        '09:30',
        today,
      );

      final db = await DatabaseService.database;
      final todayTaken = await db.query(
        'schedules',
        where: 'group_number = ? AND date = ? AND status = ?',
        whereArgs: [1, today, 'taken'],
      );
      final todayPending = await db.query(
        'schedules',
        where: 'group_number = ? AND date = ? AND status = ?',
        whereArgs: [1, today, 'pending'],
      );
      final futurePending = await db.query(
        'schedules',
        where: 'group_number = ? AND date = ? AND status = ?',
        whereArgs: [1, tomorrow(), 'pending'],
      );
      final futureTaken = await db.query(
        'schedules',
        where: 'group_number = ? AND date = ? AND status = ?',
        whereArgs: [1, tomorrow(), 'taken'],
      );

      expect(todayTaken.single['scheduled_time'], '09:30');
      expect(todayPending.single['scheduled_time'], '09:30');
      expect(futurePending.single['scheduled_time'], '09:30');
      expect(futureTaken.single['scheduled_time'], '08:00');

      final group2Rows = await db.query(
        'schedules',
        where: 'group_number = ?',
        whereArgs: [2],
      );
      expect(group2Rows.single['scheduled_time'], '12:00');

      expect(affected.length, 2);
      expect(
        affected.map((r) => r['id']).toSet(),
        {todayPendingId, futurePending.single['id']},
      );
    });
  });
}
