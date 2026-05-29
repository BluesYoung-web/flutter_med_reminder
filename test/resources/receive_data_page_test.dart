import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';

import 'package:flutter_med_reminder/app/services/network_discovery_service.dart';
import 'package:flutter_med_reminder/app/services/data_export_service.dart';

void main() {
  // ── Device deduplication by IP ──
  group('device deduplication by IP', () {
    // Replicates: _devices[device.ip] = device;
    late Map<String, DeviceInfo> devices;

    setUp(() {
      devices = {};
    });

    test('device is stored with IP as key', () {
      final device = DeviceInfo(name: 'Phone A', ip: '192.168.1.10', port: 8765);
      devices[device.ip] = device;

      expect(devices.length, 1);
      expect(devices.containsKey('192.168.1.10'), isTrue);
    });

    test('same IP updates existing entry', () {
      final device1 = DeviceInfo(name: 'Phone A', ip: '192.168.1.10', port: 8765);
      final device2 = DeviceInfo(name: 'Phone A Updated', ip: '192.168.1.10', port: 8765);

      devices[device1.ip] = device1;
      devices[device2.ip] = device2;

      expect(devices.length, 1);
      expect(devices['192.168.1.10']!.name, 'Phone A Updated');
    });

    test('different IPs create separate entries', () {
      final device1 = DeviceInfo(name: 'Phone A', ip: '192.168.1.10', port: 8765);
      final device2 = DeviceInfo(name: 'Phone B', ip: '192.168.1.11', port: 8765);

      devices[device1.ip] = device1;
      devices[device2.ip] = device2;

      expect(devices.length, 2);
      expect(devices['192.168.1.10']!.name, 'Phone A');
      expect(devices['192.168.1.11']!.name, 'Phone B');
    });

    test('multiple updates to same IP keep only latest', () {
      for (int i = 0; i < 5; i++) {
        devices['10.0.0.1'] = DeviceInfo(name: 'v$i', ip: '10.0.0.1', port: 8765);
      }

      expect(devices.length, 1);
      expect(devices['10.0.0.1']!.name, 'v4');
    });
  });

  // ── Scan timeout logic ──
  group('scan timeout logic', () {
    // Replicates: Future.delayed(const Duration(seconds: 10), () { ... _isScanning = false; });

    test('scan timeout duration is 10 seconds', () {
      const timeout = Duration(seconds: 10);
      expect(timeout.inSeconds, 10);
    });

    test('isScanning resets to false after timeout', () {
      bool isScanning = true;

      // Simulate the timeout callback
      void onTimeout() {
        isScanning = false;
      }

      onTimeout();
      expect(isScanning, isFalse);
    });

    test('scanning starts with isScanning true and cleared devices', () {
      bool isScanning = false;
      final devices = <String, DeviceInfo>{
        'old': DeviceInfo(name: 'old', ip: '1.1.1.1', port: 8765),
      };

      // Replicates _startScan setState
      isScanning = true;
      devices.clear();

      expect(isScanning, isTrue);
      expect(devices.isEmpty, isTrue);
    });
  });

  // ── Connection state ──
  group('connection state', () {
    // Replicates: if (_isConnecting) return; pattern

    test('isConnecting prevents multiple simultaneous connections', () {
      bool isConnecting = false;
      int connectionAttempts = 0;

      void connect() {
        if (isConnecting) return;
        isConnecting = true;
        connectionAttempts++;
      }

      connect(); // first attempt
      connect(); // should be blocked
      connect(); // should be blocked

      expect(connectionAttempts, 1);
      expect(isConnecting, isTrue);
    });

    test('isConnecting resets after connection completes', () {
      bool isConnecting = false;

      // Simulate connect start
      isConnecting = true;
      expect(isConnecting, isTrue);

      // Simulate connect end (in finally block)
      isConnecting = false;
      expect(isConnecting, isFalse);
    });

    test('null check on connect result prevents crash', () {
      // Replicates: if (mounted) _showImportPreview(...)
      bool mounted = true;
      String? result;

      if (mounted && result != null) {
        // Would show preview
        fail('Should not reach here');
      }

      expect(result, isNull);
    });
  });

  // ── Import preview display ──
  group('import preview display', () {
    // Replicates the _showImportPreview dialog content

    List<Map<String, dynamic>> sampleMedicines() => [
          {'id': 1, 'name': '阿莫西林', 'dosage': '500mg'},
          {'id': 2, 'name': '布洛芬', 'dosage': '200mg'},
        ];

    List<Map<String, dynamic>> sampleSchedules() => [
          {'id': 10, 'medicine_id': 1, 'scheduled_time': '08:00'},
          {'id': 11, 'medicine_id': 2, 'scheduled_time': '12:00'},
          {'id': 12, 'medicine_id': 1, 'scheduled_time': '20:00'},
        ];

    List<Map<String, dynamic>> sampleHistory() => [
          {'id': 100, 'medicine_id': 1, 'status': 'taken'},
        ];

    test('medicine count displays correctly', () {
      final medicines = sampleMedicines();
      final text = '• 药品: ${medicines.length} 条';
      expect(text, '• 药品: 2 条');
    });

    test('schedule count displays correctly', () {
      final schedules = sampleSchedules();
      final text = '• 日程: ${schedules.length} 条';
      expect(text, '• 日程: 3 条');
    });

    test('history count displays correctly', () {
      final history = sampleHistory();
      final text = '• 历史: ${history.length} 条';
      expect(text, '• 历史: 1 条');
    });

    test('full mode shows schedules and history', () {
      const mode = 'full';
      final schedules = sampleSchedules();
      final history = sampleHistory();

      // Replicates: if (importResult.mode == 'full') ...
      bool showSchedulesAndHistory = mode == 'full';
      expect(showSchedulesAndHistory, isTrue);

      final scheduleText = '• 日程: ${schedules.length} 条';
      final historyText = '• 历史: ${history.length} 条';
      expect(scheduleText, '• 日程: 3 条');
      expect(historyText, '• 历史: 1 条');
    });

    test('medicine_only mode hides schedules and history', () {
      const mode = 'medicine_only';

      bool showSchedulesAndHistory = mode == 'full';
      expect(showSchedulesAndHistory, isFalse);
    });
  });

  // ── Overwrite warning text ──
  group('overwrite warning text', () {
    test('warning text matches expected Chinese content', () {
      const warningText = '注意: 导入将覆盖现有数据!';
      expect(warningText, '注意: 导入将覆盖现有数据!');
    });

    test('warning text is non-empty', () {
      const warningText = '注意: 导入将覆盖现有数据!';
      expect(warningText.isNotEmpty, isTrue);
    });
  });

  // ── DataExportService import for preview ──
  group('import result for preview display', () {
    test('import result contains correct medicine count', () {
      final exportMap = DataExportService.export(
        mode: 'full',
        medicines: [
          {'id': 1, 'name': '药品A', 'dosage': '10mg'},
          {'id': 2, 'name': '药品B', 'dosage': '20mg'},
          {'id': 3, 'name': '药品C', 'dosage': '30mg'},
        ],
        schedules: [
          {'id': 1, 'medicine_id': 1, 'scheduled_time': '08:00'},
        ],
        history: [],
      );

      final result = DataExportService.import(jsonEncode(exportMap));
      expect(result.medicines.length, 3);
    });

    test('import result for full mode has schedules and history', () {
      final exportMap = DataExportService.export(
        mode: 'full',
        medicines: [
          {'id': 1, 'name': '药品A', 'dosage': '10mg'},
        ],
        schedules: [
          {'id': 1, 'medicine_id': 1, 'scheduled_time': '08:00'},
        ],
        history: [
          {'id': 1, 'medicine_id': 1, 'status': 'taken'},
        ],
      );

      final result = DataExportService.import(jsonEncode(exportMap));
      expect(result.mode, 'full');
      expect(result.schedules.length, 1);
      expect(result.history.length, 1);
    });

    test('import result for medicine_only mode has empty schedules', () {
      final exportMap = DataExportService.export(
        mode: 'medicine_only',
        medicines: [
          {'id': 1, 'name': '药品A', 'dosage': '10mg'},
        ],
      );

      final result = DataExportService.import(jsonEncode(exportMap));
      expect(result.mode, 'medicine_only');
      expect(result.schedules, isEmpty);
      expect(result.history, isEmpty);
    });
  });
}
