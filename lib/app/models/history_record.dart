import 'package:nylo_framework/nylo_framework.dart';

class HistoryRecord extends Model {
  static StorageKey key = "history_record";

  int? id;
  int medicineId = 0;
  int? groupNumber;
  String date = '';
  String status = '';
  int? takenAt;
  int? createdAt;

  HistoryRecord({
    this.id,
    this.medicineId = 0,
    this.groupNumber,
    this.date = '',
    this.status = '',
    this.takenAt,
    this.createdAt,
  }) : super(key: key);

  HistoryRecord.fromJson(data) : super(key: key) {
    id = data['id'];
    medicineId = data['medicine_id'];
    groupNumber = data['group_number'];
    date = data['date'];
    status = data['status'];
    takenAt = data['taken_at'];
    createdAt = data['created_at'];
  }

  @override
  toJson() {
    return {
      'id': id,
      'medicine_id': medicineId,
      'group_number': groupNumber,
      'date': date,
      'status': status,
      'taken_at': takenAt,
      'created_at': createdAt,
    };
  }
}
