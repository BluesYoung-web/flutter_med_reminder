/// Nylo-free stubs of Medicine, Schedule, ScheduleGroup, and ScheduleEngine
/// for use in unit tests that cannot import the real models (Nylo compilation failure).

import 'dart:math' as math;

// ---------------------------------------------------------------------------
// Medicine
// ---------------------------------------------------------------------------

class Medicine {
  int? id;
  String name;
  String? dosage;
  int frequency;
  int priority;
  String? imagePath;
  int? createdAt;
  int? updatedAt;

  Medicine({
    this.id,
    required this.name,
    this.dosage,
    this.frequency = 1,
    this.priority = 0,
    this.imagePath,
    this.createdAt,
    this.updatedAt,
  });

  Medicine.fromJson(Map<String, dynamic> data)
      : id = data['id'],
        name = data['name'],
        dosage = data['dosage'],
        frequency = data['frequency'] ?? 1,
        priority = data['priority'] ?? 0,
        imagePath = data['image_path'],
        createdAt = data['created_at'],
        updatedAt = data['updated_at'];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dosage': dosage,
        'frequency': frequency,
        'priority': priority,
        'image_path': imagePath,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

// ---------------------------------------------------------------------------
// Schedule
// ---------------------------------------------------------------------------

class Schedule {
  int? id;
  int medicineId;
  int groupNumber;
  String scheduledTime;
  String date;
  String status;
  int? takenAt;

  Schedule({
    this.id,
    this.medicineId = 0,
    this.groupNumber = 1,
    this.scheduledTime = '',
    this.date = '',
    this.status = 'pending',
    this.takenAt,
  });

  bool get isPending => status == 'pending';
  bool get isTaken => status == 'taken';
  bool get isMissed => status == 'missed';

  Schedule.fromJson(Map<String, dynamic> data)
      : id = data['id'],
        medicineId = data['medicine_id'],
        groupNumber = data['group_number'] ?? 1,
        scheduledTime = data['scheduled_time'],
        date = data['date'],
        status = data['status'] ?? 'pending',
        takenAt = data['taken_at'];

  Map<String, dynamic> toJson() => {
        'id': id,
        'medicine_id': medicineId,
        'group_number': groupNumber,
        'scheduled_time': scheduledTime,
        'date': date,
        'status': status,
        'taken_at': takenAt,
      };
}

// ---------------------------------------------------------------------------
// ScheduleGroup
// ---------------------------------------------------------------------------

class ScheduleGroup {
  final int groupNumber;
  final String scheduledTime;
  final List<Schedule> schedules;
  final List<Medicine> medicines;

  ScheduleGroup({
    required this.groupNumber,
    required this.scheduledTime,
    required this.schedules,
    required this.medicines,
  });

  bool get isAllTaken => schedules.every((s) => s.isTaken);
  bool get isAnyPending => schedules.any((s) => s.isPending);
  bool get isLocked {
    if (groupNumber <= 1) return false;
    return !isAllTaken && !isAnyPending;
  }

  bool _previousGroupCompleted = false;
  set previousGroupCompleted(bool value) => _previousGroupCompleted = value;
  bool get isLockedByPrevious => groupNumber > 1 && !_previousGroupCompleted;

  int get pendingCount => schedules.where((s) => s.isPending).length;
  int get totalCount => schedules.length;
}

// ---------------------------------------------------------------------------
// ScheduleBlueprint & ScheduleEngine
// ---------------------------------------------------------------------------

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
