import '/app/services/notification_service.dart';
import '/app/services/database_service.dart';
import '/app/models/medicine.dart';

class ReminderService {
  static const int _missedCheckBaseId = 800000; // Base ID for missed dose notifications
  static const int _priorityReminderBaseId = 700000; // Base ID for priority reminders

  /// Check for missed doses and send follow-up reminders
  /// Returns list of group numbers that were reminded
  static Future<List<int>> checkAndRemindMissedDoses() async {
    final now = DateTime.now();
    final date = DatabaseService.todayDateString();
    final schedules = await DatabaseService.getSchedulesByDate(date);

    if (schedules.isEmpty) return [];

    // Group schedules by group_number
    final groupMap = <int, List<Map<String, dynamic>>>{};
    for (final s in schedules) {
      final gNum = s['group_number'] as int;
      groupMap.putIfAbsent(gNum, () => []).add(s);
    }

    final remindedGroups = <int>[];

    for (final entry in groupMap.entries) {
      final groupNum = entry.key;
      final groupSchedules = entry.value;

      // Skip if all taken
      if (groupSchedules.every((s) => s['status'] == 'taken')) continue;

      // Check if scheduled time has passed
      final scheduledTime = groupSchedules.first['scheduled_time'] as String;
      final parts = scheduledTime.split(':');
      final hour = int.tryParse(parts[0]) ?? 8;
      final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
      final scheduledDateTime = DateTime(now.year, now.month, now.day, hour, minute);

      // Only remind if: time passed AND within 2 hours window (avoid reminding for yesterday's missed)
      if (now.isAfter(scheduledDateTime) &&
          now.difference(scheduledDateTime).inHours < 2) {
        // Count pending medicines
        final pendingCount = groupSchedules.where((s) => s['status'] == 'pending').length;
        if (pendingCount > 0) {
          // Get medicine names
          final db = await DatabaseService.database;
          final medicineIds = groupSchedules
              .where((s) => s['status'] == 'pending')
              .map((s) => s['medicine_id'] as int)
              .toList();

          final medicines = <String>[];
          for (final id in medicineIds) {
            final rows = await db.query('medicines', where: 'id = ?', whereArgs: [id], limit: 1);
            if (rows.isNotEmpty) {
              medicines.add(rows.first['name'] as String);
            }
          }

          final names = medicines.join('、');
          await NotificationService.showReminder(
            id: _missedCheckBaseId + groupNum,
            title: '⏰ 服药提醒（补发）',
            body: '您还有 $pendingCount 种药品未服用：$names',
          );
          remindedGroups.add(groupNum);
        }
      }
    }

    return remindedGroups;
  }

  /// Send priority-based reminders for high-priority medicines
  /// High priority (>=2) medicines get an extra reminder 15 min before scheduled time
  static Future<List<int>> sendPriorityReminders() async {
    final now = DateTime.now();
    final date = DatabaseService.todayDateString();
    final schedules = await DatabaseService.getSchedulesByDate(date);

    if (schedules.isEmpty) return [];

    // Get all medicines to check priority
    final db = await DatabaseService.database;
    final medicineRows = await db.query('medicines');
    final medicineMap = <int, Medicine>{};
    for (final row in medicineRows) {
      final m = Medicine.fromJson(row);
      if (m.id != null) medicineMap[m.id!] = m;
    }

    // Group schedules
    final groupMap = <int, List<Map<String, dynamic>>>{};
    for (final s in schedules) {
      final gNum = s['group_number'] as int;
      groupMap.putIfAbsent(gNum, () => []).add(s);
    }

    final remindedGroups = <int>[];

    for (final entry in groupMap.entries) {
      final groupNum = entry.key;
      final groupSchedules = entry.value;

      // Skip if all taken
      if (groupSchedules.every((s) => s['status'] == 'taken')) continue;

      // Check if any medicine in this group has high priority (>=2)
      final highPriorityMeds = <String>[];
      for (final s in groupSchedules) {
        if (s['status'] != 'pending') continue;
        final medId = s['medicine_id'] as int;
        final med = medicineMap[medId];
        if (med != null && med.priority >= 2) {
          highPriorityMeds.add(med.name);
        }
      }

      if (highPriorityMeds.isEmpty) continue;

      // Check if 15 minutes before scheduled time
      final scheduledTime = groupSchedules.first['scheduled_time'] as String;
      final parts = scheduledTime.split(':');
      final hour = int.tryParse(parts[0]) ?? 8;
      final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
      final scheduledDateTime = DateTime(now.year, now.month, now.day, hour, minute);
      final reminderTime = scheduledDateTime.subtract(const Duration(minutes: 15));

      // Send reminder if within 5-minute window of the 15-min-before time
      if (now.isAfter(reminderTime) &&
          now.difference(reminderTime).inMinutes < 5) {
        final names = highPriorityMeds.join('、');
        await NotificationService.showReminder(
          id: _priorityReminderBaseId + groupNum,
          title: '🔴 高优先级药品提醒',
          body: '15分钟后需要服用：$names',
        );
        remindedGroups.add(groupNum);
      }
    }

    return remindedGroups;
  }
}
