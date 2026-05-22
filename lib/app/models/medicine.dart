import 'package:nylo_framework/nylo_framework.dart';

class Medicine extends Model {
  static StorageKey key = "medicine";

  int? id;
  String name = '';
  String? dosage;
  int frequency = 1;
  int priority = 0;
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
  }) : super(key: key);

  Medicine.fromJson(data) : super(key: key) {
    id = data['id'];
    name = data['name'];
    dosage = data['dosage'];
    frequency = data['frequency'] ?? 1;
    priority = data['priority'] ?? 0;
    imagePath = data['image_path'];
    createdAt = data['created_at'];
    updatedAt = data['updated_at'];
  }

  @override
  toJson() {
    return {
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
}
