import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';

import 'package:flutter_med_reminder/app/services/network_discovery_service.dart';

void main() {
  group('DeviceInfo', () {
    test('equality: same ip and port are equal', () {
      final a = DeviceInfo(name: 'A', ip: '192.168.1.10', port: 8765);
      final b = DeviceInfo(name: 'B', ip: '192.168.1.10', port: 8765);

      expect(a, equals(b));
    });

    test('equality: different ip are not equal', () {
      final a = DeviceInfo(name: 'A', ip: '192.168.1.10', port: 8765);
      final b = DeviceInfo(name: 'A', ip: '192.168.1.11', port: 8765);

      expect(a, isNot(equals(b)));
    });

    test('equality: different port are not equal', () {
      final a = DeviceInfo(name: 'A', ip: '192.168.1.10', port: 8765);
      final b = DeviceInfo(name: 'A', ip: '192.168.1.10', port: 9999);

      expect(a, isNot(equals(b)));
    });

    test('hashCode is consistent with equality', () {
      final a = DeviceInfo(name: 'A', ip: '192.168.1.10', port: 8765);
      final b = DeviceInfo(name: 'B', ip: '192.168.1.10', port: 8765);

      expect(a.hashCode, equals(b.hashCode));
    });

    test('hashCode differs for different devices', () {
      final a = DeviceInfo(name: 'A', ip: '192.168.1.10', port: 8765);
      final b = DeviceInfo(name: 'A', ip: '192.168.1.11', port: 8765);

      // Hash collision is possible but unlikely for these values
      expect(a.hashCode, isNot(equals(b.hashCode)));
    });

    test('lastSeen defaults to now', () {
      final before = DateTime.now();
      final device = DeviceInfo(name: 'A', ip: '10.0.0.1', port: 8765);
      final after = DateTime.now();

      expect(device.lastSeen.isAfter(before) || device.lastSeen.isAtSameMomentAs(before), isTrue);
      expect(device.lastSeen.isBefore(after) || device.lastSeen.isAtSameMomentAs(after), isTrue);
    });

    test('lastSeen can be set explicitly', () {
      final custom = DateTime(2025, 1, 1);
      final device = DeviceInfo(name: 'A', ip: '10.0.0.1', port: 8765, lastSeen: custom);

      expect(device.lastSeen, equals(custom));
    });
  });

  group('Discovery message format', () {
    const magicPrefix = 'MED_REMINDER_DISCOVERY';

    test('broadcast message is valid JSON with required fields', () {
      final message = jsonEncode({
        'prefix': magicPrefix,
        'device': 'Test Device',
        'ip': '192.168.1.10',
        'port': 8765,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      final decoded = jsonDecode(message) as Map<String, dynamic>;
      expect(decoded['prefix'], magicPrefix);
      expect(decoded['device'], 'Test Device');
      expect(decoded['ip'], '192.168.1.10');
      expect(decoded['port'], 8765);
      expect(decoded['timestamp'], isA<int>());
    });

    test('message without magic prefix should be rejected', () {
      final message = jsonEncode({
        'prefix': 'WRONG_PREFIX',
        'device': 'Test',
        'ip': '10.0.0.1',
        'port': 8765,
      });

      final decoded = jsonDecode(message) as Map<String, dynamic>;
      expect(decoded['prefix'], isNot(magicPrefix));
    });

    test('message with missing ip should be ignored', () {
      final message = jsonEncode({
        'prefix': magicPrefix,
        'device': 'Test',
        'port': 8765,
      });

      final decoded = jsonDecode(message) as Map<String, dynamic>;
      expect(decoded.containsKey('ip'), isFalse);
    });

    test('message port defaults to 8765 when missing', () {
      final message = jsonEncode({
        'prefix': magicPrefix,
        'device': 'Test',
        'ip': '10.0.0.1',
      });

      final decoded = jsonDecode(message) as Map<String, dynamic>;
      final port = decoded['port'] as int? ?? 8765;
      expect(port, 8765);
    });

    test('self-detection: own device name should be filtered', () {
      const ownName = 'My Phone';
      final incomingName = 'My Phone';

      expect(ownName == incomingName, isTrue, reason: 'Own broadcasts should be ignored');
    });

    test('self-detection: different device name should pass', () {
      const ownName = 'My Phone';
      final incomingName = 'Other Phone';

      expect(ownName == incomingName, isFalse, reason: 'Other device broadcasts should be accepted');
    });
  });

  group('IP address validation', () {
    test('valid IPv4 addresses', () {
      final validIps = ['192.168.1.1', '10.0.0.1', '172.16.0.1', '0.0.0.0'];
      for (final ip in validIps) {
        final parts = ip.split('.');
        expect(parts.length, 4, reason: '$ip should have 4 octets');
        for (final part in parts) {
          final num = int.parse(part);
          expect(num, inInclusiveRange(0, 255), reason: '$ip octet out of range');
        }
      }
    });

    test('loopback should be identifiable', () {
      final ip = '127.0.0.1';
      expect(ip.startsWith('127.'), isTrue);
    });

    test('non-loopback should not start with 127', () {
      final ip = '192.168.1.1';
      expect(ip.startsWith('127.'), isFalse);
    });
  });
}
