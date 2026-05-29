import 'dart:math' as math;
import '/app/models/medicine.dart';
import '/app/models/schedule.dart';

class ScheduleBlueprint {
  final int groupNumber;
  final List<Medicine> medicines;
  final String scheduledTime;

  ScheduleBlueprint({
    required this.groupNumber,
    required this.medicines,
    required this.scheduledTime,
  });
}

class ScheduleEngine {
  static List<ScheduleBlueprint> generateDailySchedule(List<Medicine> medicines) {
    if (medicines.isEmpty) return [];

    final sorted = List<Medicine>.from(medicines)
      ..sort((a, b) => b.priority.compareTo(a.priority));

    final maxFrequency = sorted.map((m) => m.frequency).reduce(math.max);
    final groups = List<List<Medicine>>.generate(maxFrequency, (_) => []);

    for (final medicine in sorted) {
      final freq = medicine.frequency;

      if (freq == 1) {
        groups[0].add(medicine);
      } else if (freq == 2) {
        groups[0].add(medicine);
        groups[maxFrequency - 1].add(medicine);
      } else {
        final interval = maxFrequency ~/ freq;
        for (int i = 0; i < freq; i++) {
          final groupIndex = math.min(i * interval, maxFrequency - 1);
          groups[groupIndex].add(medicine);
        }
      }
    }

    final nonEmptyGroups = groups.where((g) => g.isNotEmpty).toList();
    return nonEmptyGroups.asMap().entries.map((entry) {
      final index = entry.key;
      final meds = entry.value;
      return ScheduleBlueprint(
        groupNumber: index + 1,
        medicines: meds,
        scheduledTime: _calculateDefaultTime(index, nonEmptyGroups.length),
      );
    }).toList();
  }

  static String _calculateDefaultTime(int index, int totalGroups) {
    const startHour = 7;
    const endHour = 21;
    final interval = totalGroups > 1
        ? (endHour - startHour) / (totalGroups - 1)
        : 0.0;
    final hour = (startHour + index * interval).round();
    return '${hour.toString().padLeft(2, '0')}:00';
  }

  static DateTime parseTime(String timeStr, DateTime date) {
    final parts = timeStr.split(':');
    final hour = int.parse(parts[0]);
    final minute = parts.length > 1 ? int.parse(parts[1]) : 0;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  static bool canStartGroup(int groupNumber, List<Schedule> todaySchedules) {
    if (groupNumber == 1) return true;
    final prevGroup = todaySchedules.where(
      (s) => s.groupNumber == groupNumber - 1,
    );
    if (prevGroup.isEmpty) return true;
    return prevGroup.every((s) => s.isTaken);
  }
}
