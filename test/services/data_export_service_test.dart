import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';

import 'package:flutter_med_reminder/app/services/data_export_service.dart';

void main() {
  // ── Test fixtures ──

  List<Map<String, dynamic>> sampleMedicines() => [
        {
          'id': 1,
          'name': '阿莫西林',
          'dosage': '500mg',
          'frequency': 3,
          'priority': 1,
          'image_path': '/img/amox.jpg',
          'created_at': 1700000000,
          'updated_at': 1700000100,
        },
        {
          'id': 2,
          'name': '布洛芬',
          'dosage': '200mg',
          'frequency': 2,
          'priority': 0,
          'image_path': null,
          'created_at': 1700000200,
          'updated_at': null,
        },
      ];

  List<Map<String, dynamic>> sampleSchedules() => [
        {
          'id': 10,
          'medicine_id': 1,
          'group_number': 1,
          'scheduled_time': '08:00',
          'date': '2026-05-28',
          'status': 'taken',
          'taken_at': 1700001000,
        },
        {
          'id': 11,
          'medicine_id': 2,
          'group_number': 1,
          'scheduled_time': '08:00',
          'date': '2026-05-28',
          'status': 'pending',
          'taken_at': null,
        },
      ];

  List<Map<String, dynamic>> sampleHistory() => [
        {
          'id': 100,
          'medicine_id': 1,
          'group_number': 1,
          'date': '2026-05-27',
          'status': 'taken',
          'taken_at': 1700001000,
          'created_at': 1700001100,
        },
      ];

  // ── Export: medicines_only mode ──

  group('export medicines_only', () {
    test('produces correct JSON structure', () {
      final result = DataExportService.export(
        mode: 'medicines_only',
        medicines: sampleMedicines(),
      );

      expect(result, isA<Map<String, dynamic>>());
      expect(result['medicines'], isA<List>());
      expect(result['medicines'].length, 2);
      expect(result['medicines'][0]['name'], '阿莫西林');
    });

    test('does not include schedules or history', () {
      final result = DataExportService.export(
        mode: 'medicines_only',
        medicines: sampleMedicines(),
      );

      expect(result.containsKey('schedules'), isFalse);
      expect(result.containsKey('history'), isFalse);
    });
  });

  // ── Export: full mode ──

  group('export full', () {
    test('includes all three tables', () {
      final result = DataExportService.export(
        mode: 'full',
        medicines: sampleMedicines(),
        schedules: sampleSchedules(),
        history: sampleHistory(),
      );

      expect(result['medicines'].length, 2);
      expect(result['schedules'].length, 2);
      expect(result['history'].length, 1);
    });

    test('preserves data field values exactly', () {
      final result = DataExportService.export(
        mode: 'full',
        medicines: sampleMedicines(),
        schedules: sampleSchedules(),
        history: sampleHistory(),
      );

      final schedule = result['schedules'][0] as Map<String, dynamic>;
      expect(schedule['id'], 10);
      expect(schedule['medicine_id'], 1);
      expect(schedule['scheduled_time'], '08:00');
      expect(schedule['status'], 'taken');

      final history = result['history'][0] as Map<String, dynamic>;
      expect(history['id'], 100);
      expect(history['status'], 'taken');
    });
  });

  // ── Export: metadata ──

  group('export metadata', () {
    test('contains version, export date, and mode', () {
      final result = DataExportService.export(
        mode: 'medicines_only',
        medicines: sampleMedicines(),
      );

      final meta = result['metadata'] as Map<String, dynamic>;
      expect(meta, isNotNull);
      expect(meta['version'], isA<int>());
      expect(meta['version'], greaterThanOrEqualTo(1));
      expect(meta['export_date'], isA<String>());
      expect(meta['mode'], 'medicines_only');
    });

    test('full mode metadata reflects mode', () {
      final result = DataExportService.export(
        mode: 'full',
        medicines: sampleMedicines(),
        schedules: sampleSchedules(),
        history: sampleHistory(),
      );

      expect(result['metadata']['mode'], 'full');
    });
  });

  // ── Export: serialization ──

  group('export serialization', () {
    test('result is JSON-encodable (roundtrip through jsonEncode/jsonDecode)', () {
      final result = DataExportService.export(
        mode: 'full',
        medicines: sampleMedicines(),
        schedules: sampleSchedules(),
        history: sampleHistory(),
      );

      final jsonStr = jsonEncode(result);
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded['medicines'].length, 2);
      expect(decoded['metadata']['mode'], 'full');
    });
  });

  // ── Import: valid medicines_only ──

  group('import medicines_only', () {
    test('parses valid medicines-only JSON', () {
      final json = jsonEncode({
        'metadata': {
          'version': 1,
          'export_date': '2026-05-28T12:00:00',
          'mode': 'medicines_only',
        },
        'medicines': sampleMedicines(),
      });

      final result = DataExportService.import(json);

      expect(result.medicines.length, 2);
      expect(result.medicines[0]['name'], '阿莫西林');
      expect(result.schedules, isEmpty);
      expect(result.history, isEmpty);
    });
  });

  // ── Import: valid full ──

  group('import full', () {
    test('parses valid full JSON with all three tables', () {
      final json = jsonEncode({
        'metadata': {
          'version': 1,
          'export_date': '2026-05-28T12:00:00',
          'mode': 'full',
        },
        'medicines': sampleMedicines(),
        'schedules': sampleSchedules(),
        'history': sampleHistory(),
      });

      final result = DataExportService.import(json);

      expect(result.medicines.length, 2);
      expect(result.schedules.length, 2);
      expect(result.history.length, 1);
      expect(result.mode, 'full');
    });
  });

  // ── Import: malformed JSON ──

  group('import rejects malformed input', () {
    test('throws on invalid JSON string', () {
      expect(
        () => DataExportService.import('not json at all'),
        throwsA(isA<DataExportException>()),
      );
    });

    test('throws when metadata is missing', () {
      final json = jsonEncode({
        'medicines': sampleMedicines(),
      });

      expect(
        () => DataExportService.import(json),
        throwsA(isA<DataExportException>()),
      );
    });

    test('throws when medicines list is missing', () {
      final json = jsonEncode({
        'metadata': {
          'version': 1,
          'export_date': '2026-05-28T12:00:00',
          'mode': 'full',
        },
      });

      expect(
        () => DataExportService.import(json),
        throwsA(isA<DataExportException>()),
      );
    });
  });

  // ── Import: missing optional fields ──

  group('import handles missing optional fields', () {
    test('medicine with missing optional fields gets defaults', () {
      final json = jsonEncode({
        'metadata': {
          'version': 1,
          'export_date': '2026-05-28T12:00:00',
          'mode': 'medicines_only',
        },
        'medicines': [
          {'name': '维生素C'},
        ],
      });

      final result = DataExportService.import(json);
      final med = result.medicines[0];

      expect(med['name'], '维生素C');
      expect(med['dosage'], isNull);
      expect(med['frequency'], 1);
      expect(med['priority'], 0);
    });

    test('schedule with missing optional fields gets defaults', () {
      final json = jsonEncode({
        'metadata': {
          'version': 1,
          'export_date': '2026-05-28T12:00:00',
          'mode': 'full',
        },
        'medicines': [
          {'id': 1, 'name': '阿莫西林'},
        ],
        'schedules': [
          {
            'id': 1,
            'medicine_id': 1,
            'scheduled_time': '08:00',
            'date': '2026-05-28',
          },
        ],
        'history': [],
      });

      final result = DataExportService.import(json);
      final sched = result.schedules[0];

      expect(sched['group_number'], 1);
      expect(sched['status'], 'pending');
      expect(sched['taken_at'], isNull);
    });
  });

  // ── Import: unknown fields ──

  group('import handles unknown fields', () {
    test('ignores unknown fields without error', () {
      final json = jsonEncode({
        'metadata': {
          'version': 1,
          'export_date': '2026-05-28T12:00:00',
          'mode': 'medicines_only',
        },
        'medicines': [
          {
            'name': '阿莫西林',
            'dosage': '500mg',
            'unknown_field': 'should be ignored',
            'another_extra': 42,
          },
        ],
      });

      final result = DataExportService.import(json);
      expect(result.medicines.length, 1);
      expect(result.medicines[0]['name'], '阿莫西林');
    });
  });

  // ── Import: version compatibility ──

  group('import version compatibility', () {
    test('accepts version 1', () {
      final json = jsonEncode({
        'metadata': {
          'version': 1,
          'export_date': '2026-05-28T12:00:00',
          'mode': 'medicines_only',
        },
        'medicines': sampleMedicines(),
      });

      final result = DataExportService.import(json);
      expect(result.metadata['version'], 1);
    });

    test('accepts future version (forward-compatible)', () {
      final json = jsonEncode({
        'metadata': {
          'version': 99,
          'export_date': '2026-05-28T12:00:00',
          'mode': 'full',
        },
        'medicines': sampleMedicines(),
        'schedules': sampleSchedules(),
        'history': sampleHistory(),
      });

      // Should not throw — future versions are accepted
      final result = DataExportService.import(json);
      expect(result.metadata['version'], 99);
    });
  });

  // ── Roundtrip: export → import ──

  group('roundtrip: export → import preserves data', () {
    test('medicines_only roundtrip', () {
      final medicines = sampleMedicines();

      final exported = DataExportService.export(
        mode: 'medicines_only',
        medicines: medicines,
      );
      final jsonStr = jsonEncode(exported);
      final imported = DataExportService.import(jsonStr);

      expect(imported.medicines.length, medicines.length);
      for (var i = 0; i < medicines.length; i++) {
        expect(imported.medicines[i]['name'], medicines[i]['name']);
        expect(imported.medicines[i]['dosage'], medicines[i]['dosage']);
        expect(imported.medicines[i]['frequency'], medicines[i]['frequency']);
      }
    });

    test('full roundtrip', () {
      final medicines = sampleMedicines();
      final schedules = sampleSchedules();
      final history = sampleHistory();

      final exported = DataExportService.export(
        mode: 'full',
        medicines: medicines,
        schedules: schedules,
        history: history,
      );
      final jsonStr = jsonEncode(exported);
      final imported = DataExportService.import(jsonStr);

      expect(imported.medicines.length, medicines.length);
      expect(imported.schedules.length, schedules.length);
      expect(imported.history.length, history.length);

      // Verify schedule fields
      expect(imported.schedules[0]['scheduled_time'], '08:00');
      expect(imported.schedules[0]['status'], 'taken');
      expect(imported.schedules[1]['status'], 'pending');

      // Verify history fields
      expect(imported.history[0]['date'], '2026-05-27');
      expect(imported.history[0]['status'], 'taken');
    });

    test('full roundtrip preserves null values', () {
      final medicines = sampleMedicines();

      final exported = DataExportService.export(
        mode: 'full',
        medicines: medicines,
        schedules: [],
        history: [],
      );
      final jsonStr = jsonEncode(exported);
      final imported = DataExportService.import(jsonStr);

      // Second medicine has null image_path and null updated_at
      expect(imported.medicines[1]['image_path'], isNull);
      expect(imported.medicines[1]['updated_at'], isNull);
    });
  });
}
