import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:flutter_med_reminder/app/controllers/history_controller.dart';
import 'package:flutter_med_reminder/app/services/database_service.dart';

class _TestHistoryController extends HistoryController {
  @override
  void refreshPage() {}
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    final db = await DatabaseService.database;
    await db.delete('schedules');
    await db.delete('medicines');
    await db.delete('history');
  });

  group('resolveDayRecordStatus', () {
    final now = DateTime(2026, 5, 29, 10, 0);

    test('taken schedule returns taken', () {
      expect(
        resolveDayRecordStatus('taken', DateTime(2026, 5, 28), now),
        DayRecordStatus.taken,
      );
    });

    test('missed schedule returns missed', () {
      expect(
        resolveDayRecordStatus('missed', DateTime(2026, 5, 28), now),
        DayRecordStatus.missed,
      );
    });

    test('past pending returns missed', () {
      expect(
        resolveDayRecordStatus('pending', DateTime(2026, 5, 28), now),
        DayRecordStatus.missed,
      );
    });

    test('today pending returns pending', () {
      expect(
        resolveDayRecordStatus('pending', DateTime(2026, 5, 29), now),
        DayRecordStatus.pending,
      );
    });
  });

  group('HistoryController.selectDay', () {
    test('rejects future dates', () async {
      final controller = _TestHistoryController();
      final today = DateTime.now();
      final todayOnly = DateTime(today.year, today.month, today.day);

      expect(controller.selectedDay, todayOnly);

      await controller.selectDay(todayOnly.add(const Duration(days: 1)));

      expect(controller.selectedDay, todayOnly);
    });

    test('loads day records with resolved status', () async {
      final db = await DatabaseService.database;
      final medId = await db.insert('medicines', {
        'name': '药A',
        'frequency': 1,
        'priority': 1,
        'created_at': 1,
        'updated_at': 1,
      });

      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));
      final dateStr =
          '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

      await db.insert('schedules', {
        'medicine_id': medId,
        'group_number': 1,
        'scheduled_time': '08:00',
        'date': dateStr,
        'status': 'taken',
        'taken_at': DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          8,
          30,
        ).millisecondsSinceEpoch,
      });
      await db.insert('schedules', {
        'medicine_id': medId,
        'group_number': 2,
        'scheduled_time': '18:00',
        'date': dateStr,
        'status': 'pending',
      });

      final controller = _TestHistoryController();
      await controller.selectDay(yesterday);

      expect(
        controller.selectedDay,
        DateTime(yesterday.year, yesterday.month, yesterday.day),
      );
      expect(controller.selectedDayRecords.length, 2);
      expect(controller.selectedDayRecords[0].status, DayRecordStatus.taken);
      expect(controller.selectedDayRecords[1].status, DayRecordStatus.missed);
    });
  });
}
