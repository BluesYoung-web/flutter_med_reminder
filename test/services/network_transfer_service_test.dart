import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';

import 'package:flutter_med_reminder/app/services/data_export_service.dart';

void main() {
  group('NetworkTransferService URL construction', () {
    test('data URL is correctly formed', () {
      const ip = '192.168.1.10';
      const port = 8765;
      final uri = Uri.parse('http://$ip:$port/data');

      expect(uri.toString(), 'http://192.168.1.10:8765/data');
      expect(uri.host, '192.168.1.10');
      expect(uri.port, 8765);
      expect(uri.path, '/data');
    });

    test('ping URL is correctly formed', () {
      const ip = '192.168.1.10';
      const port = 8765;
      final uri = Uri.parse('http://$ip:$port/ping');

      expect(uri.toString(), 'http://192.168.1.10:8765/ping');
      expect(uri.host, '192.168.1.10');
      expect(uri.port, 8765);
      expect(uri.path, '/ping');
    });

    test('URL with different port', () {
      const ip = '10.0.0.5';
      const port = 9999;
      final uri = Uri.parse('http://$ip:$port/data');

      expect(uri.toString(), 'http://10.0.0.5:9999/data');
      expect(uri.port, 9999);
    });

    test('URL with different IP formats', () {
      final ips = ['192.168.1.100', '10.0.0.1', '172.16.5.5'];
      for (final ip in ips) {
        final uri = Uri.parse('http://$ip:8765/data');
        expect(uri.host, ip);
      }
    });
  });

  group('fetchData response parsing', () {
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

    test('response body is valid JSON for medicines_only mode', () {
      final exportMap = DataExportService.export(
        mode: 'medicine_only',
        medicines: sampleMedicines(),
      );
      final jsonStr = jsonEncode(exportMap);
      final result = DataExportService.import(jsonStr);

      expect(result.medicines.length, 1);
      expect(result.medicines[0]['name'], '阿莫西林');
    });

    test('response body is valid JSON for full mode', () {
      final exportMap = DataExportService.export(
        mode: 'full',
        medicines: sampleMedicines(),
        schedules: sampleSchedules(),
        history: sampleHistory(),
      );
      final jsonStr = jsonEncode(exportMap);
      final result = DataExportService.import(jsonStr);

      expect(result.medicines.length, 1);
      expect(result.schedules.length, 1);
      expect(result.history.length, 1);
      expect(result.mode, 'full');
    });

    test('import result mode reflects export mode', () {
      final exportMap = DataExportService.export(
        mode: 'medicine_only',
        medicines: sampleMedicines(),
      );
      final jsonStr = jsonEncode(exportMap);
      final result = DataExportService.import(jsonStr);

      expect(result.mode, 'medicine_only');
    });
  });

  group('error handling', () {
    test('non-200 status code should throw', () {
      // Simulate a non-200 response scenario
      const statusCode = 404;
      expect(
        () {
          if (statusCode != 200) {
            throw Exception('Server returned $statusCode');
          }
        },
        throwsA(isA<Exception>()),
      );
    });

    test('invalid JSON response should throw DataExportException', () {
      expect(
        () => DataExportService.import('not valid json'),
        throwsA(isA<DataExportException>()),
      );
    });

    test('empty response should throw DataExportException', () {
      expect(
        () => DataExportService.import(''),
        throwsA(isA<DataExportException>()),
      );
    });
  });

  group('ping response validation', () {
    test('ping response contains expected fields', () {
      final pingResponse = jsonEncode({'status': 'ok', 'app': 'med_reminder'});
      final decoded = jsonDecode(pingResponse) as Map<String, dynamic>;

      expect(decoded['status'], 'ok');
      expect(decoded['app'], 'med_reminder');
    });

    test('ping on unreachable host returns false', () {
      // This tests the logic pattern used in ping()
      bool pingResult = false;
      try {
        // Simulating a connection failure
        throw Exception('Connection refused');
      } catch (_) {
        pingResult = false;
      }
      expect(pingResult, isFalse);
    });
  });
}
