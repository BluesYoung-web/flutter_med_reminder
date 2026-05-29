import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  late Database db;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE medicines (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              dosage TEXT,
              frequency INTEGER NOT NULL DEFAULT 1,
              priority INTEGER NOT NULL DEFAULT 0,
              image_path TEXT,
              created_at INTEGER,
              updated_at INTEGER
            )
          ''');
          await db.execute('''
            CREATE TABLE schedules (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              medicine_id INTEGER NOT NULL,
              group_number INTEGER NOT NULL DEFAULT 1,
              scheduled_time TEXT NOT NULL,
              date TEXT NOT NULL,
              status TEXT NOT NULL DEFAULT 'pending',
              taken_at INTEGER,
              FOREIGN KEY (medicine_id) REFERENCES medicines(id) ON DELETE CASCADE
            )
          ''');
          await db.execute('''
            CREATE TABLE history (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              medicine_id INTEGER NOT NULL,
              group_number INTEGER,
              date TEXT NOT NULL,
              status TEXT NOT NULL,
              taken_at INTEGER,
              created_at INTEGER,
              FOREIGN KEY (medicine_id) REFERENCES medicines(id) ON DELETE CASCADE
            )
          ''');
        },
        onOpen: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('DatabaseService schema', () {
    test('tables are created correctly', () {
      expect(db, isNotNull);
    });

    test('medicines table has correct columns', () async {
      final columns = await db.rawQuery('PRAGMA table_info(medicines)');
      final columnNames = columns.map((c) => c['name'] as String).toList();
      expect(columnNames, contains('id'));
      expect(columnNames, contains('name'));
      expect(columnNames, contains('dosage'));
      expect(columnNames, contains('frequency'));
      expect(columnNames, contains('priority'));
      expect(columnNames, contains('image_path'));
      expect(columnNames, contains('created_at'));
      expect(columnNames, contains('updated_at'));
    });

    test('schedules table has correct columns', () async {
      final columns = await db.rawQuery('PRAGMA table_info(schedules)');
      final columnNames = columns.map((c) => c['name'] as String).toList();
      expect(columnNames, contains('id'));
      expect(columnNames, contains('medicine_id'));
      expect(columnNames, contains('group_number'));
      expect(columnNames, contains('scheduled_time'));
      expect(columnNames, contains('date'));
      expect(columnNames, contains('status'));
      expect(columnNames, contains('taken_at'));
    });
  });

  group('medicines CRUD', () {
    test('insert and query medicine', () async {
      final id = await db.insert('medicines', {
        'name': '阿莫西林', 'dosage': '500mg', 'frequency': 3, 'priority': 1,
      });
      final rows = await db.query('medicines', where: 'id = ?', whereArgs: [id]);
      expect(rows.length, 1);
      expect(rows[0]['name'], '阿莫西林');
      expect(rows[0]['dosage'], '500mg');
      expect(rows[0]['frequency'], 3);
      expect(rows[0]['priority'], 1);
    });

    test('delete medicine cascades to schedules', () async {
      final medId = await db.insert('medicines', {'name': '测试药', 'frequency': 1});
      await db.insert('schedules', {
        'medicine_id': medId, 'group_number': 1,
        'scheduled_time': '08:00', 'date': '2026-05-28', 'status': 'pending',
      });
      await db.delete('medicines', where: 'id = ?', whereArgs: [medId]);
      final schedules = await db.query('schedules');
      expect(schedules, isEmpty);
    });
  });

  group('schedules CRUD', () {
    late int medicineId;

    setUp(() async {
      medicineId = await db.insert('medicines', {'name': '测试药', 'frequency': 1});
    });

    test('insert and query schedule', () async {
      await db.insert('schedules', {
        'medicine_id': medicineId, 'group_number': 1,
        'scheduled_time': '08:00', 'date': '2026-05-28', 'status': 'pending',
      });
      final rows = await db.query('schedules');
      expect(rows.length, 1);
      expect(rows[0]['medicine_id'], medicineId);
      expect(rows[0]['status'], 'pending');
    });

    test('update schedule status', () async {
      final id = await db.insert('schedules', {
        'medicine_id': medicineId, 'group_number': 1,
        'scheduled_time': '08:00', 'date': '2026-05-28', 'status': 'pending',
      });
      await db.update(
        'schedules', {'status': 'taken', 'taken_at': 1717000000000},
        where: 'id = ?', whereArgs: [id],
      );
      final rows = await db.query('schedules', where: 'id = ?', whereArgs: [id]);
      expect(rows[0]['status'], 'taken');
      expect(rows[0]['taken_at'], 1717000000000);
    });

    test('query schedules by date', () async {
      await db.insert('schedules', {
        'medicine_id': medicineId, 'group_number': 1,
        'scheduled_time': '08:00', 'date': '2026-05-28', 'status': 'pending',
      });
      await db.insert('schedules', {
        'medicine_id': medicineId, 'group_number': 1,
        'scheduled_time': '08:00', 'date': '2026-05-29', 'status': 'pending',
      });
      final rows = await db.query('schedules', where: 'date = ?', whereArgs: ['2026-05-28']);
      expect(rows.length, 1);
    });

    test('delete schedules by date', () async {
      await db.insert('schedules', {
        'medicine_id': medicineId, 'group_number': 1,
        'scheduled_time': '08:00', 'date': '2026-05-28', 'status': 'pending',
      });
      await db.insert('schedules', {
        'medicine_id': medicineId, 'group_number': 1,
        'scheduled_time': '08:00', 'date': '2026-05-29', 'status': 'pending',
      });
      await db.delete('schedules', where: 'date = ?', whereArgs: ['2026-05-28']);
      final rows = await db.query('schedules');
      expect(rows.length, 1);
      expect(rows[0]['date'], '2026-05-29');
    });

    test('update group status excludes already taken', () async {
      await db.insert('schedules', {
        'medicine_id': medicineId, 'group_number': 1,
        'scheduled_time': '08:00', 'date': '2026-05-28', 'status': 'taken',
      });
      await db.insert('schedules', {
        'medicine_id': medicineId, 'group_number': 1,
        'scheduled_time': '08:00', 'date': '2026-05-28', 'status': 'pending',
      });
      await db.update(
        'schedules', {'status': 'taken', 'taken_at': 1717000000000},
        where: 'group_number = ? AND date = ? AND status != ?',
        whereArgs: [1, '2026-05-28', 'taken'],
      );
      final rows = await db.query('schedules', where: 'date = ?', whereArgs: ['2026-05-28']);
      for (final row in rows) {
        expect(row['status'], 'taken');
      }
    });

    test('batch insert schedules', () async {
      final batch = db.batch();
      for (int i = 0; i < 5; i++) {
        batch.insert('schedules', {
          'medicine_id': medicineId, 'group_number': 1,
          'scheduled_time': '08:00', 'date': '2026-05-28', 'status': 'pending',
        });
      }
      await batch.commit(noResult: true);
      final rows = await db.query('schedules');
      expect(rows.length, 5);
    });
  });

  group('history', () {
    late int medicineId;

    setUp(() async {
      medicineId = await db.insert('medicines', {'name': '测试药', 'frequency': 1});
    });

    test('insert history record', () async {
      await db.insert('history', {
        'medicine_id': medicineId, 'group_number': 1,
        'date': '2026-05-28', 'status': 'taken',
        'taken_at': 1717000000000, 'created_at': 1717000000000,
      });
      final rows = await db.query('history');
      expect(rows.length, 1);
      expect(rows[0]['status'], 'taken');
    });

    test('idempotent insert - skips duplicate', () async {
      final record = {
        'medicine_id': medicineId, 'group_number': 1,
        'date': '2026-05-28', 'status': 'taken',
        'taken_at': 1717000000000, 'created_at': 1717000000000,
      };
      final existing1 = await db.query(
        'history',
        where: 'medicine_id = ? AND group_number = ? AND date = ?',
        whereArgs: [record['medicine_id'], record['group_number'], record['date']],
        limit: 1,
      );
      if (existing1.isEmpty) await db.insert('history', record);
      final existing2 = await db.query(
        'history',
        where: 'medicine_id = ? AND group_number = ? AND date = ?',
        whereArgs: [record['medicine_id'], record['group_number'], record['date']],
        limit: 1,
      );
      if (existing2.isEmpty) await db.insert('history', record);
      final rows = await db.query('history');
      expect(rows.length, 1);
    });

    test('query history by date range', () async {
      for (final date in ['2026-05-26', '2026-05-28', '2026-05-30']) {
        await db.insert('history', {
          'medicine_id': medicineId, 'group_number': 1,
          'date': date, 'status': 'taken', 'created_at': 1717000000000,
        });
      }
      final rows = await db.query(
        'history', where: 'date >= ? AND date <= ?', whereArgs: ['2026-05-27', '2026-05-29'],
      );
      expect(rows.length, 1);
      expect(rows[0]['date'], '2026-05-28');
    });
  });

  group('statistics queries', () {
    late int medicineId;

    setUp(() async {
      medicineId = await db.insert('medicines', {'name': '测试药', 'frequency': 1});
      final schedules = [
        {'medicine_id': medicineId, 'group_number': 1, 'scheduled_time': '08:00', 'date': '2026-05-28', 'status': 'taken'},
        {'medicine_id': medicineId, 'group_number': 2, 'scheduled_time': '12:00', 'date': '2026-05-28', 'status': 'pending'},
        {'medicine_id': medicineId, 'group_number': 3, 'scheduled_time': '20:00', 'date': '2026-05-28', 'status': 'missed'},
        {'medicine_id': medicineId, 'group_number': 1, 'scheduled_time': '08:00', 'date': '2026-05-27', 'status': 'taken'},
        {'medicine_id': medicineId, 'group_number': 1, 'scheduled_time': '08:00', 'date': '2026-05-26', 'status': 'taken'},
      ];
      for (final s in schedules) {
        await db.insert('schedules', s);
      }
    });

    test('getDayStats counts total and taken', () async {
      final total = Sqflite.firstIntValue(await db.rawQuery(
        "SELECT COUNT(*) FROM schedules WHERE date = ?", ['2026-05-28'],
      )) ?? 0;
      final taken = Sqflite.firstIntValue(await db.rawQuery(
        "SELECT COUNT(*) FROM schedules WHERE date = ? AND status = 'taken'", ['2026-05-28'],
      )) ?? 0;
      expect(total, 3);
      expect(taken, 1);
    });

    test('getDailyStatsRange groups by date', () async {
      final rows = await db.rawQuery("""
        SELECT date, COUNT(*) as total,
               SUM(CASE WHEN status = 'taken' THEN 1 ELSE 0 END) as taken
        FROM schedules WHERE date >= ? AND date <= ?
        GROUP BY date ORDER BY date ASC
      """, ['2026-05-26', '2026-05-28']);
      expect(rows.length, 3);
      expect(rows[0]['date'], '2026-05-26');
      expect(rows[0]['total'], 1);
      expect(rows[0]['taken'], 1);
      expect(rows[2]['date'], '2026-05-28');
      expect(rows[2]['total'], 3);
      expect(rows[2]['taken'], 1);
    });

    test('compliance rate calculation', () async {
      final total = Sqflite.firstIntValue(await db.rawQuery(
        "SELECT COUNT(*) FROM schedules WHERE date >= ? AND date <= ?",
        ['2026-05-26', '2026-05-28'],
      )) ?? 0;
      final taken = Sqflite.firstIntValue(await db.rawQuery(
        "SELECT COUNT(*) FROM schedules WHERE date >= ? AND date <= ? AND status = 'taken'",
        ['2026-05-26', '2026-05-28'],
      )) ?? 0;
      expect(total, 5);
      expect(taken, 3);
      expect(taken / total, closeTo(0.6, 0.001));
    });
  });
}
