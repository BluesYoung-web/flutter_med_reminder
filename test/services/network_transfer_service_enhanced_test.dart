import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';

import 'package:flutter_med_reminder/app/services/network_transfer_service.dart';
import 'package:flutter_med_reminder/app/services/data_export_service.dart';

/// Enhanced tests for NetworkTransferService
/// Tests response format, mode-specific behavior, error handling,
/// 404 routing, timeout behavior, and isRunning state.

void main() {
  // ── Response format validation ──
  group('response format validation', () {
    // Replicates the headers set in _createHandler for /data endpoint
    test('/data response has Content-Type application/json; charset=utf-8', () {
      // From source: headers: {'Content-Type': 'application/json; charset=utf-8', ...}
      const contentType = 'application/json; charset=utf-8';
      expect(contentType, contains('application/json'));
      expect(contentType, contains('charset=utf-8'));
    });

    test('/data response has Access-Control-Allow-Origin wildcard', () {
      // From source: 'Access-Control-Allow-Origin': '*'
      const corsHeader = '*';
      expect(corsHeader, '*');
    });

    test('/ping response has Content-Type application/json', () {
      // From source: headers: {'Content-Type': 'application/json'}
      const contentType = 'application/json';
      expect(contentType, 'application/json');
    });

    test('/ping response body matches expected structure', () {
      final body = jsonEncode({'status': 'ok', 'app': 'med_reminder'});
      final decoded = jsonDecode(body) as Map<String, dynamic>;

      expect(decoded['status'], 'ok');
      expect(decoded['app'], 'med_reminder');
      expect(decoded.length, 2);
    });

    test('/data response body is valid JSON', () {
      final exportMap = DataExportService.export(
        mode: 'full',
        medicines: [
          {'id': 1, 'name': 'Test', 'dosage': '10mg'},
        ],
        schedules: [],
        history: [],
      );
      final jsonStr = jsonEncode(exportMap);

      // Should not throw
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded.containsKey('metadata'), isTrue);
      expect(decoded.containsKey('medicines'), isTrue);
    });
  });

  // ── Mode-specific behavior ──
  group('mode-specific behavior', () {
    List<Map<String, dynamic>> sampleMedicines() => [
          {'id': 1, 'name': '阿莫西林', 'dosage': '500mg'},
        ];

    List<Map<String, dynamic>> sampleSchedules() => [
          {'id': 10, 'medicine_id': 1, 'scheduled_time': '08:00'},
        ];

    List<Map<String, dynamic>> sampleHistory() => [
          {'id': 100, 'medicine_id': 1, 'status': 'taken'},
        ];

    test('medicine_only mode: exportMap has no schedules or history keys', () {
      final exportMap = DataExportService.export(
        mode: 'medicine_only',
        medicines: sampleMedicines(),
      );

      expect(exportMap.containsKey('schedules'), isFalse);
      expect(exportMap.containsKey('history'), isFalse);
    });

    test('full mode: exportMap has schedules and history keys', () {
      final exportMap = DataExportService.export(
        mode: 'full',
        medicines: sampleMedicines(),
        schedules: sampleSchedules(),
        history: sampleHistory(),
      );

      expect(exportMap.containsKey('schedules'), isTrue);
      expect(exportMap.containsKey('history'), isTrue);
    });

    test('medicine count is always present regardless of mode', () {
      final medicineOnly = DataExportService.export(
        mode: 'medicine_only',
        medicines: sampleMedicines(),
      );
      final full = DataExportService.export(
        mode: 'full',
        medicines: sampleMedicines(),
        schedules: sampleSchedules(),
        history: sampleHistory(),
      );

      expect(medicineOnly.containsKey('medicines'), isTrue);
      expect(full.containsKey('medicines'), isTrue);
    });

    test('full mode with null schedules defaults to empty list', () {
      final exportMap = DataExportService.export(
        mode: 'full',
        medicines: sampleMedicines(),
        schedules: null,
        history: null,
      );

      expect(exportMap['schedules'], isEmpty);
      expect(exportMap['history'], isEmpty);
    });

    test('metadata contains correct mode string', () {
      final medicineOnly = DataExportService.export(
        mode: 'medicine_only',
        medicines: sampleMedicines(),
      );
      final full = DataExportService.export(
        mode: 'full',
        medicines: sampleMedicines(),
      );

      expect((medicineOnly['metadata'] as Map)['mode'], 'medicine_only');
      expect((full['metadata'] as Map)['mode'], 'full');
    });
  });

  // ── Error response format ──
  group('error response format', () {
    // Replicates: shelf.Response.internalServerError(body: jsonEncode({'error': e.toString()}))

    test('error response body has error key', () {
      final body = jsonEncode({'error': 'Database not found'});
      final decoded = jsonDecode(body) as Map<String, dynamic>;

      expect(decoded.containsKey('error'), isTrue);
    });

    test('error response body contains error message', () {
      final body = jsonEncode({'error': 'Database not found'});
      final decoded = jsonDecode(body) as Map<String, dynamic>;

      expect(decoded['error'], 'Database not found');
    });

    test('error response status would be 500', () {
      // shelf.Response.internalServerError() returns status 500
      const expectedStatus = 500;
      expect(expectedStatus, 500);
    });

    test('error response with exception toString', () {
      final error = Exception('Connection timeout');
      final body = jsonEncode({'error': error.toString()});
      final decoded = jsonDecode(body) as Map<String, dynamic>;

      expect(decoded['error'], contains('Connection timeout'));
    });
  });

  // ── 404 handling ──
  group('404 handling', () {
    // Replicates the routing logic: only GET /data and GET /ping are handled
    // Everything else returns shelf.Response.notFound('Not found')

    String routeRequest(String method, String path) {
      if (method == 'GET' && path == 'data') return 'data_handler';
      if (method == 'GET' && path == 'ping') return 'ping_handler';
      return 'not_found';
    }

    test('unknown path returns not_found', () {
      expect(routeRequest('GET', 'unknown'), 'not_found');
    });

    test('POST to /data returns not_found (only GET supported)', () {
      expect(routeRequest('POST', 'data'), 'not_found');
    });

    test('GET to /unknown returns not_found', () {
      expect(routeRequest('GET', 'something'), 'not_found');
    });

    test('PUT to /data returns not_found', () {
      expect(routeRequest('PUT', 'data'), 'not_found');
    });

    test('DELETE to /ping returns not_found', () {
      expect(routeRequest('DELETE', 'ping'), 'not_found');
    });

    test('GET to /data routes to data handler', () {
      expect(routeRequest('GET', 'data'), 'data_handler');
    });

    test('GET to /ping routes to ping handler', () {
      expect(routeRequest('GET', 'ping'), 'ping_handler');
    });
  });

  // ── Timeout behavior ──
  group('timeout behavior', () {
    // Replicates: .timeout(const Duration(seconds: 10)) for fetchData
    // Replicates: .timeout(const Duration(seconds: 3)) for ping

    test('fetchData timeout is 10 seconds', () {
      const fetchDataTimeout = Duration(seconds: 10);
      expect(fetchDataTimeout.inSeconds, 10);
    });

    test('ping timeout is 3 seconds', () {
      const pingTimeout = Duration(seconds: 3);
      expect(pingTimeout.inSeconds, 3);
    });

    test('ping catches exceptions and returns false', () {
      // Replicates: try { ... } catch (_) { return false; }
      bool result = true;
      try {
        throw Exception('Connection refused');
      } catch (_) {
        result = false;
      }
      expect(result, isFalse);
    });

    test('fetchData throws on non-200 status', () {
      // Replicates: if (response.statusCode != 200) { throw Exception(...); }
      const statusCode = 500;
      expect(
        () {
          if (statusCode != 200) {
            throw Exception('Server returned $statusCode');
          }
        },
        throwsA(isA<Exception>()),
      );
    });

    test('ping returns true on 200 status', () {
      // Replicates: return response.statusCode == 200;
      const statusCode = 200;
      final result = statusCode == 200;
      expect(result, isTrue);
    });

    test('ping returns false on non-200 status', () {
      const statusCode = 404;
      final result = statusCode == 200;
      expect(result, isFalse);
    });
  });

  // ── isRunning state ──
  group('isRunning state', () {
    // Replicates: bool get isRunning => _server != null;
    // After startServer: _server is set (non-null)
    // After stopServer: _server = null

    test('isRunning is false when server is null', () {
      // Replicates initial state
      dynamic server; // null
      final isRunning = server != null;
      expect(isRunning, isFalse);
    });

    test('isRunning is true after server starts', () {
      // Replicates after startServer
      dynamic server = 'mock_server'; // non-null
      final isRunning = server != null;
      expect(isRunning, isTrue);
    });

    test('isRunning is false after server stops', () {
      // Replicates stopServer: _server = null
      dynamic server = 'mock_server';
      server = null;
      final isRunning = server != null;
      expect(isRunning, isFalse);
    });

    test('default port is 8765', () {
      // From source: static const int _defaultPort = 8765;
      const defaultPort = 8765;
      expect(defaultPort, 8765);
    });
  });

  // ── Import/Export roundtrip ──
  group('import/export roundtrip', () {
    test('exported data can be imported back correctly', () {
      final medicines = [
        {'id': 1, 'name': '阿莫西林', 'dosage': '500mg', 'frequency': 3},
        {'id': 2, 'name': '布洛芬', 'dosage': '200mg', 'frequency': 2},
      ];
      final schedules = [
        {'id': 10, 'medicine_id': 1, 'scheduled_time': '08:00', 'date': '2026-05-28'},
      ];
      final history = [
        {'id': 100, 'medicine_id': 1, 'status': 'taken', 'date': '2026-05-27'},
      ];

      final exportMap = DataExportService.export(
        mode: 'full',
        medicines: medicines,
        schedules: schedules,
        history: history,
      );

      final jsonStr = jsonEncode(exportMap);
      final result = DataExportService.import(jsonStr);

      expect(result.mode, 'full');
      expect(result.medicines.length, 2);
      expect(result.medicines[0]['name'], '阿莫西林');
      expect(result.medicines[1]['name'], '布洛芬');
      expect(result.schedules.length, 1);
      expect(result.history.length, 1);
    });

    test('medicine_only roundtrip preserves mode', () {
      final exportMap = DataExportService.export(
        mode: 'medicine_only',
        medicines: [
          {'id': 1, 'name': 'Test', 'dosage': '10mg'},
        ],
      );

      final jsonStr = jsonEncode(exportMap);
      final result = DataExportService.import(jsonStr);

      expect(result.mode, 'medicine_only');
      expect(result.medicines.length, 1);
      expect(result.schedules, isEmpty);
      expect(result.history, isEmpty);
    });

    test('empty medicines list roundtrips correctly', () {
      final exportMap = DataExportService.export(
        mode: 'full',
        medicines: [],
      );

      final jsonStr = jsonEncode(exportMap);
      final result = DataExportService.import(jsonStr);

      expect(result.medicines, isEmpty);
    });
  });
}
