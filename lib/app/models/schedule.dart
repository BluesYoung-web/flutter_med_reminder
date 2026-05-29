import 'package:nylo_framework/nylo_framework.dart';

class Schedule extends Model {
  static StorageKey key = "schedule";

  int? id;
  int medicineId = 0;
  int groupNumber = 1;
  String scheduledTime = '';
  String date = '';
  String status = 'pending';
  int? takenAt;
  int? intervalUnlockAt;
  int sortOrder = 0;

  Schedule({
    this.id,
    this.medicineId = 0,
    this.groupNumber = 1,
    this.scheduledTime = '',
    this.date = '',
    this.status = 'pending',
    this.takenAt,
    this.intervalUnlockAt,
    this.sortOrder = 0,
  }) : super(key: key);

  bool get isPending => status == 'pending';
  bool get isTaken => status == 'taken';
  bool get isMissed => status == 'missed';

  Schedule.fromJson(data) : super(key: key) {
    id = data['id'];
    medicineId = data['medicine_id'];
    groupNumber = data['group_number'] ?? 1;
    scheduledTime = data['scheduled_time'];
    date = data['date'];
    status = data['status'] ?? 'pending';
    takenAt = data['taken_at'];
    intervalUnlockAt = data['interval_unlock_at'];
    sortOrder = data['sort_order'] ?? 0;
  }

  @override
  toJson() {
    return {
      'id': id,
      'medicine_id': medicineId,
      'group_number': groupNumber,
      'scheduled_time': scheduledTime,
      'date': date,
      'status': status,
      'taken_at': takenAt,
      'interval_unlock_at': intervalUnlockAt,
      'sort_order': sortOrder,
    };
  }
}
