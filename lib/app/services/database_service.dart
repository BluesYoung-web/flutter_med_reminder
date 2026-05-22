import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static Database? _db;

  static Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  static Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'med_reminder.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
    );
  }

  static Future<void> _createTables(Database db, int version) async {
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
  }

  static String todayDateString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  static Future<List<Map<String, dynamic>>> getTodaySchedules() async {
    final db = await database;
    final date = todayDateString();
    return db.query(
      'schedules',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'group_number ASC, scheduled_time ASC',
    );
  }

  static Future<List<Map<String, dynamic>>> getSchedulesByDate(String date) async {
    final db = await database;
    return db.query(
      'schedules',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'group_number ASC, scheduled_time ASC',
    );
  }

  static Future<void> updateScheduleStatus(
    int scheduleId,
    String status, {
    int? takenAt,
  }) async {
    final db = await database;
    final values = <String, dynamic>{
      'status': status,
    };
    if (takenAt != null) {
      values['taken_at'] = takenAt;
    }
    await db.update(
      'schedules',
      values,
      where: 'id = ?',
      whereArgs: [scheduleId],
    );
  }

  static Future<void> updateGroupStatus(
    int groupNumber,
    String date,
    String status, {
    int? takenAt,
  }) async {
    final db = await database;
    final values = <String, dynamic>{
      'status': status,
    };
    if (takenAt != null) {
      values['taken_at'] = takenAt;
    }
    await db.update(
      'schedules',
      values,
      where: 'group_number = ? AND date = ?',
      whereArgs: [groupNumber, date],
    );
  }

  static Future<void> deleteSchedulesByDate(String date) async {
    final db = await database;
    await db.delete(
      'schedules',
      where: 'date = ?',
      whereArgs: [date],
    );
  }

  static Future<void> insertSchedules(List<Map<String, dynamic>> schedules) async {
    final db = await database;
    final batch = db.batch();
    for (final s in schedules) {
      batch.insert('schedules', s);
    }
    await batch.commit(noResult: true);
  }

  static Future<List<Map<String, dynamic>>> getHistoryByDateRange(
    String startDate,
    String endDate,
  ) async {
    final db = await database;
    return db.query(
      'history',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date DESC, created_at DESC',
    );
  }

  static Future<void> insertHistory(Map<String, dynamic> record) async {
    final db = await database;
    await db.insert('history', record);
  }
}
