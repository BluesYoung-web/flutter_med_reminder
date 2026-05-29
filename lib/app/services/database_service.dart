import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '/app/utils/dose_time.dart';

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
      version: 3,
      onCreate: _createTables,
      onUpgrade: _onUpgrade,
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  static Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE schedules ADD COLUMN interval_unlock_at INTEGER',
      );
      await db.execute(
        'ALTER TABLE schedules ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS feedback (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          type TEXT NOT NULL,
          content TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )
      ''');
    }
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
        interval_unlock_at INTEGER,
        sort_order INTEGER NOT NULL DEFAULT 0,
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

    await db.execute('''
      CREATE TABLE feedback (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at INTEGER NOT NULL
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
      orderBy: 'group_number ASC, sort_order ASC, scheduled_time ASC',
    );
  }

  static Future<List<Map<String, dynamic>>> getSchedulesByDate(String date) async {
    final db = await database;
    return db.query(
      'schedules',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'group_number ASC, sort_order ASC, scheduled_time ASC',
    );
  }

  /// 指定日期的逐药服药记录（schedules + 药品信息）
  static Future<List<Map<String, dynamic>>> getDayRecords(String date) async {
    final db = await database;
    return db.rawQuery("""
      SELECT s.id as schedule_id,
             s.medicine_id,
             s.group_number,
             s.scheduled_time,
             s.status,
             s.taken_at,
             m.name as medicine_name,
             m.dosage as medicine_dosage
      FROM schedules s
      INNER JOIN medicines m ON m.id = s.medicine_id
      WHERE s.date = ?
      ORDER BY s.group_number ASC, s.sort_order ASC, s.scheduled_time ASC
    """, [date]);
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

  static Future<void> updateScheduleIntervalUnlock(
    int scheduleId,
    int? intervalUnlockAt,
  ) async {
    final db = await database;
    await db.update(
      'schedules',
      {'interval_unlock_at': intervalUnlockAt},
      where: 'id = ?',
      whereArgs: [scheduleId],
    );
  }

  static Future<void> resetScheduleTaken(int scheduleId) async {
    final db = await database;
    await db.update(
      'schedules',
      {
        'status': 'pending',
        'taken_at': null,
        'interval_unlock_at': null,
      },
      where: 'id = ?',
      whereArgs: [scheduleId],
    );
  }

  /// 重置服药时同步删除当日 history 记录
  static Future<void> deleteHistoryForSchedule({
    required int medicineId,
    required int groupNumber,
    required String date,
  }) async {
    final db = await database;
    await db.delete(
      'history',
      where: 'medicine_id = ? AND group_number = ? AND date = ?',
      whereArgs: [medicineId, groupNumber, date],
    );
  }

  /// 按 schedule id 查询药品名称与剂量（闹钟弹窗用）
  /// 今日及之后仍未服用的 schedule（含药品名，供闹钟重调度）。
  static Future<List<Map<String, dynamic>>> getPendingSchedulesFromToday() async {
    final db = await database;
    final today = todayDateString();
    return db.rawQuery('''
      SELECT s.*, m.name AS medicine_name, m.dosage AS medicine_dosage
      FROM schedules s
      INNER JOIN medicines m ON m.id = s.medicine_id
      WHERE s.status = 'pending' AND s.date >= ?
      ORDER BY s.date ASC, s.scheduled_time ASC, s.id ASC
    ''', [today]);
  }

  static Future<Map<String, dynamic>?> getScheduleRowById(int scheduleId) async {
    final db = await database;
    final rows = await db.query(
      'schedules',
      where: 'id = ?',
      whereArgs: [scheduleId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  static Future<Map<String, dynamic>?> getScheduleMedicineInfo(int scheduleId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT s.id, m.name AS medicine_name, m.dosage AS medicine_dosage
      FROM schedules s
      INNER JOIN medicines m ON m.id = s.medicine_id
      WHERE s.id = ?
      LIMIT 1
    ''', [scheduleId]);
    if (rows.isEmpty) return null;
    return rows.first;
  }

  /// 间隔锁已到期、仍未服用的 schedule id（用于后台/回前台补弹窗）。
  static Future<List<int>> getDueIntervalScheduleIds(DateTime now) async {
    final db = await database;
    final date = todayDateString();
    final minuteEpoch = DoseTime.toMinuteEpoch(now);
    final rows = await db.query(
      'schedules',
      columns: ['id'],
      where:
          "date = ? AND status = 'pending' AND interval_unlock_at IS NOT NULL AND interval_unlock_at <= ?",
      whereArgs: [date, minuteEpoch],
    );
    return rows
        .map((r) => r['id'] as int?)
        .whereType<int>()
        .toList();
  }

  static Future<void> updateScheduleSortOrder(int scheduleId, int sortOrder) async {
    final db = await database;
    await db.update(
      'schedules',
      {'sort_order': sortOrder},
      where: 'id = ?',
      whereArgs: [scheduleId],
    );
  }

  static Future<void> clearIntervalUnlockFromSchedule(int scheduleId) async {
    await updateScheduleIntervalUnlock(scheduleId, null);
  }

  /// Updates group time for today (all statuses) and future pending schedules.
  /// Returns pending schedules on or after [todayDate] for alarm rescheduling.
  static Future<List<Map<String, dynamic>>> updateGroupScheduleTime(
    int groupNumber,
    String newTime,
    String todayDate,
  ) async {
    final db = await database;
    await db.update(
      'schedules',
      {'scheduled_time': newTime},
      where: 'group_number = ? AND date = ?',
      whereArgs: [groupNumber, todayDate],
    );
    await db.update(
      'schedules',
      {'scheduled_time': newTime},
      where: 'group_number = ? AND date > ? AND status = ?',
      whereArgs: [groupNumber, todayDate, 'pending'],
    );
    return db.query(
      'schedules',
      where: 'group_number = ? AND status = ? AND date >= ?',
      whereArgs: [groupNumber, 'pending', todayDate],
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
      where: 'group_number = ? AND date = ? AND status != ?',
      whereArgs: [groupNumber, date, 'taken'],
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

  @Deprecated('Use insertHistorySafe instead — this method has no idempotency protection')
  static Future<void> insertHistory(Map<String, dynamic> record) async {
    final db = await database;
    await db.insert('history', record);
  }

  /// 幂等写入 history — 检查当日同药品同组是否已存在
  static Future<void> insertHistorySafe(Map<String, dynamic> record) async {
    final db = await database;
    final medicineId = record['medicine_id'];
    final groupNumber = record['group_number'];
    final date = record['date'];

    final existing = await db.query(
      'history',
      where: 'medicine_id = ? AND group_number = ? AND date = ?',
      whereArgs: [medicineId, groupNumber, date],
      limit: 1,
    );
    if (existing.isNotEmpty) return; // 已存在，跳过

    await db.insert('history', record);
  }

  // ── 统计查询 ──

  /// 获取指定日期的服药统计
  static Future<Map<String, dynamic>> getDayStats(String date) async {
    final db = await database;
    final total = Sqflite.firstIntValue(await db.rawQuery(
      "SELECT COUNT(*) FROM schedules WHERE date = ?", [date],
    )) ?? 0;
    final taken = Sqflite.firstIntValue(await db.rawQuery(
      "SELECT COUNT(*) FROM schedules WHERE date = ? AND status = 'taken'", [date],
    )) ?? 0;
    return {'total': total, 'taken': taken, 'date': date};
  }

  /// 获取日期范围内的每日统计（用于柱状图）
  static Future<List<Map<String, dynamic>>> getDailyStatsRange(
    String startDate, String endDate,
  ) async {
    final db = await database;
    final rows = await db.rawQuery("""
      SELECT date,
             COUNT(*) as total,
             SUM(CASE WHEN status = 'taken' THEN 1 ELSE 0 END) as taken
      FROM schedules
      WHERE date >= ? AND date <= ?
      GROUP BY date
      ORDER BY date ASC
    """, [startDate, endDate]);
    return rows;
  }

  /// 获取日期范围内的历史记录（用于时间线）
  static Future<List<Map<String, dynamic>>> getHistoryWithMedicineName(
    String startDate, String endDate,
  ) async {
    final db = await database;
    return db.rawQuery("""
      SELECT h.*, m.name as medicine_name, m.dosage as medicine_dosage
      FROM history h
      LEFT JOIN medicines m ON h.medicine_id = m.id
      WHERE h.date >= ? AND h.date <= ?
      ORDER BY h.date DESC, h.taken_at DESC
    """, [startDate, endDate]);
  }

  /// 依从率：最近 N 天
  static Future<double> getComplianceRate(int days) async {
    final db = await database;
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, now.day - days + 1);
    final start = '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
    final end = todayDateString();

    final total = Sqflite.firstIntValue(await db.rawQuery(
      "SELECT COUNT(*) FROM schedules WHERE date >= ? AND date <= ?", [start, end],
    )) ?? 0;
    if (total == 0) return 0.0;
    final taken = Sqflite.firstIntValue(await db.rawQuery(
      "SELECT COUNT(*) FROM schedules WHERE date >= ? AND date <= ? AND status = 'taken'", [start, end],
    )) ?? 0;
    return taken / total;
  }

  /// 连续服药天数（单条 SQL 优化）
  static Future<int> getStreakDays() async {
    final db = await database;
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, now.day - 365);
    final start = '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';

    // 一条 SQL 获取所有日期的 total 和 taken
    final rows = await db.rawQuery("""
      SELECT date,
             COUNT(*) as total,
             SUM(CASE WHEN status = 'taken' THEN 1 ELSE 0 END) as taken
      FROM schedules
      WHERE date >= ?
      GROUP BY date
      ORDER BY date DESC
    """, [start]);

    int streak = 0;
    // 从昨天开始计算，避免当天未完成时归零
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    String expectedDate = '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

    // 建立日期索引，方便跳过无数据的天
    final dateMap = <String, Map<String, dynamic>>{};
    for (final row in rows) {
      dateMap[row['date'] as String] = row;
    }

    // 逐天往前查找，跳过无数据的天（新用户可能中间有空天）
    for (int i = 0; i < 365; i++) {
      final row = dateMap[expectedDate];
      if (row == null) {
        // 这天没有 schedule 数据，跳过继续往前找
        final d = DateTime.parse(expectedDate).subtract(const Duration(days: 1));
        expectedDate = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        continue;
      }

      final total = row['total'] as int;
      final taken = row['taken'] as int;
      if (total == 0 || taken < total) break; // 有数据但未全部完成，中断

      streak++;
      final d = DateTime.parse(expectedDate).subtract(const Duration(days: 1));
      expectedDate = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }

    // 如果今天也全部完成，+1
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final todayRow = rows.where((r) => r['date'] == todayStr).firstOrNull;
    if (todayRow != null) {
      final total = todayRow['total'] as int;
      final taken = todayRow['taken'] as int;
      if (total > 0 && taken >= total) streak++;
    }

    return streak;
  }

  /// 获取每个药品的服药率（用于药品对比柱状图）
  static Future<void> insertFeedback({
    required String type,
    required String content,
    required int createdAt,
  }) async {
    final db = await database;
    await db.insert('feedback', {
      'type': type,
      'content': content,
      'created_at': createdAt,
    });
  }

  static Future<List<Map<String, dynamic>>> getMedicineComplianceStats() async {
    final db = await database;
    return db.rawQuery("""
      SELECT m.id, m.name,
             COUNT(s.id) as total,
             SUM(CASE WHEN s.status = 'taken' THEN 1 ELSE 0 END) as taken
      FROM medicines m
      LEFT JOIN schedules s ON m.id = s.medicine_id
      GROUP BY m.id, m.name
      HAVING total > 0
      ORDER BY CAST(taken AS REAL) / total DESC
    """);
  }
}
