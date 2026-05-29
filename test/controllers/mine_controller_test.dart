import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:flutter_med_reminder/app/controllers/mine_controller.dart';
import 'package:flutter_med_reminder/app/services/database_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'user_nickname': '测试用户'});
    final db = await DatabaseService.database;
    await db.delete('schedules');
    await db.delete('medicines');
    await db.delete('history');
  });

  test('loadSummary reads nickname from prefs', () async {
    final controller = MineController();
    await controller.loadSummary();
    expect(controller.nickname, '测试用户');
  });

  test('loadSummary counts medicines and today groups', () async {
    final db = await DatabaseService.database;
    final medId = await db.insert('medicines', {
      'name': '药A',
      'frequency': 2,
      'priority': 1,
      'created_at': 1,
      'updated_at': 1,
    });
    final date = DatabaseService.todayDateString();
    await db.insert('schedules', {
      'medicine_id': medId,
      'group_number': 1,
      'scheduled_time': '08:00',
      'date': date,
      'status': 'taken',
    });
    await db.insert('schedules', {
      'medicine_id': medId,
      'group_number': 2,
      'scheduled_time': '18:00',
      'date': date,
      'status': 'pending',
    });

    final controller = MineController();
    await controller.loadSummary();
    expect(controller.medicineCount, 1);
    expect(controller.todayGroupsTotal, 2);
    expect(controller.todayGroupsTaken, 1);
  });
}
