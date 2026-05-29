import 'dart:convert';

class DataExportException implements Exception {
  final String message;
  DataExportException(this.message);

  @override
  String toString() => 'DataExportException: $message';
}

class ImportResult {
  final Map<String, dynamic> metadata;
  final List<Map<String, dynamic>> medicines;
  final List<Map<String, dynamic>> schedules;
  final List<Map<String, dynamic>> history;

  ImportResult({
    required this.metadata,
    required this.medicines,
    required this.schedules,
    required this.history,
  });

  String get mode => metadata['mode'] as String? ?? 'unknown';
}

class DataExportService {
  static const int currentVersion = 1;

  static Map<String, dynamic> export({
    required String mode,
    required List<Map<String, dynamic>> medicines,
    List<Map<String, dynamic>>? schedules,
    List<Map<String, dynamic>>? history,
  }) {
    final result = <String, dynamic>{
      'metadata': {
        'version': currentVersion,
        'export_date': DateTime.now().toIso8601String(),
        'mode': mode,
      },
      'medicines': medicines,
    };

    if (mode == 'full') {
      result['schedules'] = schedules ?? [];
      result['history'] = history ?? [];
    }

    return result;
  }

  static ImportResult import(String jsonStr) {
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (_) {
      throw DataExportException('Invalid JSON format');
    }

    final metadata = data['metadata'] as Map<String, dynamic>?;
    if (metadata == null) {
      throw DataExportException('Missing metadata');
    }

    final rawMedicines = data['medicines'] as List<dynamic>?;
    if (rawMedicines == null) {
      throw DataExportException('Missing medicines list');
    }

    final medicines = rawMedicines
        .map((e) => _normalizeMedicine(e as Map<String, dynamic>))
        .toList();

    final rawSchedules = data['schedules'] as List<dynamic>? ?? [];
    final schedules = rawSchedules
        .map((e) => _normalizeSchedule(e as Map<String, dynamic>))
        .toList();

    final rawHistory = data['history'] as List<dynamic>? ?? [];
    final history = rawHistory
        .map((e) => _normalizeHistory(e as Map<String, dynamic>))
        .toList();

    return ImportResult(
      metadata: metadata,
      medicines: medicines,
      schedules: schedules,
      history: history,
    );
  }

  static Map<String, dynamic> _normalizeMedicine(Map<String, dynamic> raw) {
    return {
      'id': raw['id'],
      'name': raw['name'],
      'dosage': raw['dosage'],
      'frequency': raw['frequency'] ?? 1,
      'priority': raw['priority'] ?? 0,
      'image_path': raw['image_path'],
      'created_at': raw['created_at'],
      'updated_at': raw['updated_at'],
    };
  }

  static Map<String, dynamic> _normalizeSchedule(Map<String, dynamic> raw) {
    return {
      'id': raw['id'],
      'medicine_id': raw['medicine_id'],
      'group_number': raw['group_number'] ?? 1,
      'scheduled_time': raw['scheduled_time'],
      'date': raw['date'],
      'status': raw['status'] ?? 'pending',
      'taken_at': raw['taken_at'],
    };
  }

  static Map<String, dynamic> _normalizeHistory(Map<String, dynamic> raw) {
    return {
      'id': raw['id'],
      'medicine_id': raw['medicine_id'],
      'group_number': raw['group_number'],
      'date': raw['date'],
      'status': raw['status'],
      'taken_at': raw['taken_at'],
      'created_at': raw['created_at'],
    };
  }
}
