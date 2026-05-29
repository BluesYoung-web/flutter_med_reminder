import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '/app/controllers/controller.dart';
import '/app/services/database_service.dart';

class MineController extends Controller {
  String _nickname = '';
  String get nickname => _nickname;

  String? _avatarPath;
  String? get avatarPath => _avatarPath;

  int _streakDays = 0;
  int get streakDays => _streakDays;

  int _medicineCount = 0;
  int get medicineCount => _medicineCount;

  int _todayGroupsTaken = 0;
  int get todayGroupsTaken => _todayGroupsTaken;

  int _todayGroupsTotal = 0;
  int get todayGroupsTotal => _todayGroupsTotal;

  @override
  construct(BuildContext context) async {
    super.construct(context);
  }

  Future<void> loadSummary() async {
    final prefs = await SharedPreferences.getInstance();
    _nickname = prefs.getString('user_nickname') ?? '';
    _avatarPath = prefs.getString('user_avatar_path');
    _streakDays = await DatabaseService.getStreakDays();

    final db = await DatabaseService.database;
    _medicineCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM medicines'),
    ) ?? 0;

    final date = DatabaseService.todayDateString();
    final rows = await db.rawQuery(
      "SELECT group_number, COUNT(*) as total, "
      "SUM(CASE WHEN status = 'taken' THEN 1 ELSE 0 END) as taken "
      "FROM schedules WHERE date = ? GROUP BY group_number",
      [date],
    );

    _todayGroupsTotal = rows.length;
    _todayGroupsTaken = rows
        .where((r) => (r['taken'] as int? ?? 0) == (r['total'] as int? ?? 0))
        .length;
  }

  Future<void> loadNickname() async {
    await loadSummary();
  }
}
