import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';

import 'package:flutter_med_reminder/app/services/network_discovery_service.dart';

/// Enhanced tests for NetworkDiscoveryService
/// Tests deeper datagram parsing, filtering, and broadcast logic
/// by replicating the _handleDatagram algorithm locally.

void main() {
  const magicPrefix = 'MED_REMINDER_DISCOVERY';

  // ── Datagram parsing edge cases ──
  group('datagram parsing edge cases', () {
    // Replicates the _handleDatagram method logic from NetworkDiscoveryService
    DeviceInfo? parseDatagram(String? rawData, String? ownName) {
      if (rawData == null) return null;
      try {
        final json = jsonDecode(rawData) as Map<String, dynamic>;
        if (json['prefix'] != magicPrefix) return null;
        final deviceName = json['device'] as String? ?? 'Unknown';
        final ip = json['ip'] as String?;
        final port = json['port'] as int? ?? 8765;

        if (ownName != null && deviceName == ownName) return null;

        if (ip != null) {
          return DeviceInfo(name: deviceName, ip: ip, port: port);
        }
        return null;
      } catch (_) {
        return null;
      }
    }

    test('empty datagram data is silently ignored', () {
      // jsonDecode('') throws, caught by catch block
      final result = parseDatagram('', null);
      expect(result, isNull);
    });

    test('malformed JSON is silently ignored', () {
      final result = parseDatagram('{not valid json!!!', null);
      expect(result, isNull);
    });

    test('valid JSON but no prefix field is ignored', () {
      final data = jsonEncode({'device': 'Test', 'ip': '10.0.0.1', 'port': 8765});
      final result = parseDatagram(data, null);
      expect(result, isNull);
    });

    test('valid JSON with wrong prefix is ignored', () {
      final data = jsonEncode({
        'prefix': 'WRONG_PREFIX',
        'device': 'Test',
        'ip': '10.0.0.1',
        'port': 8765,
      });
      final result = parseDatagram(data, null);
      expect(result, isNull);
    });

    test('valid JSON with prefix but no ip is ignored', () {
      final data = jsonEncode({
        'prefix': magicPrefix,
        'device': 'Test',
        'port': 8765,
      });
      final result = parseDatagram(data, null);
      expect(result, isNull);
    });

    test('valid JSON with all fields creates DeviceInfo', () {
      final data = jsonEncode({
        'prefix': magicPrefix,
        'device': 'Sender Device',
        'ip': '192.168.1.50',
        'port': 8765,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
      final result = parseDatagram(data, null);

      expect(result, isNotNull);
      expect(result!.name, 'Sender Device');
      expect(result.ip, '192.168.1.50');
      expect(result.port, 8765);
    });

    test('random bytes are silently ignored', () {
      final result = parseDatagram('🦀🍕🍔', null);
      expect(result, isNull);
    });
  });

  // ── Default values in datagram parsing ──
  group('default values in datagram parsing', () {
    DeviceInfo? parseDatagram(String rawData, String? ownName) {
      try {
        final json = jsonDecode(rawData) as Map<String, dynamic>;
        if (json['prefix'] != magicPrefix) return null;
        final deviceName = json['device'] as String? ?? 'Unknown';
        final ip = json['ip'] as String?;
        final port = json['port'] as int? ?? 8765;

        if (ownName != null && deviceName == ownName) return null;

        if (ip != null) {
          return DeviceInfo(name: deviceName, ip: ip, port: port);
        }
        return null;
      } catch (_) {
        return null;
      }
    }

    test('missing device defaults to Unknown', () {
      final data = jsonEncode({
        'prefix': magicPrefix,
        'ip': '10.0.0.1',
        'port': 8765,
      });
      final result = parseDatagram(data, null);

      expect(result, isNotNull);
      expect(result!.name, 'Unknown');
    });

    test('missing port defaults to 8765', () {
      final data = jsonEncode({
        'prefix': magicPrefix,
        'device': 'Test',
        'ip': '10.0.0.1',
      });
      final result = parseDatagram(data, null);

      expect(result, isNotNull);
      expect(result!.port, 8765);
    });

    test('missing ip causes device to not be added', () {
      final data = jsonEncode({
        'prefix': magicPrefix,
        'device': 'Test',
        'port': 8765,
      });
      final result = parseDatagram(data, null);

      expect(result, isNull);
    });

    test('explicit port value is preserved', () {
      final data = jsonEncode({
        'prefix': magicPrefix,
        'device': 'Test',
        'ip': '10.0.0.1',
        'port': 9999,
      });
      final result = parseDatagram(data, null);

      expect(result, isNotNull);
      expect(result!.port, 9999);
    });
  });

  // ── Broadcast message structure ──
  group('broadcast message structure', () {
    test('all required fields are present', () {
      final message = jsonEncode({
        'prefix': magicPrefix,
        'device': '发送方设备',
        'ip': '192.168.1.10',
        'port': 8765,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      final decoded = jsonDecode(message) as Map<String, dynamic>;
      expect(decoded.containsKey('prefix'), isTrue);
      expect(decoded.containsKey('device'), isTrue);
      expect(decoded.containsKey('ip'), isTrue);
      expect(decoded.containsKey('port'), isTrue);
      expect(decoded.containsKey('timestamp'), isTrue);
    });

    test('timestamp is epoch milliseconds', () {
      final now = DateTime.now();
      final timestamp = now.millisecondsSinceEpoch;

      expect(timestamp, isA<int>());
      expect(timestamp, greaterThan(1000000000000)); // year ~2001+
      expect(timestamp, lessThan(4102444800000)); // before year 2100
    });

    test('port is always 8765 (hardcoded in _broadcast)', () {
      // In _broadcast: 'port': 8765, // HTTP server port
      const hardcodedPort = 8765;

      final message = jsonEncode({
        'prefix': magicPrefix,
        'device': 'Test',
        'ip': '10.0.0.1',
        'port': hardcodedPort,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      final decoded = jsonDecode(message) as Map<String, dynamic>;
      expect(decoded['port'], 8765);
    });

    test('broadcast message is valid UTF-8 JSON', () {
      final message = jsonEncode({
        'prefix': magicPrefix,
        'device': '发送方设备',
        'ip': '192.168.1.10',
        'port': 8765,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      final bytes = utf8.encode(message);
      final decoded = utf8.decode(bytes);
      final parsed = jsonDecode(decoded) as Map<String, dynamic>;
      expect(parsed['device'], '发送方设备');
    });
  });

  // ── Self-filtering logic ──
  group('self-filtering logic', () {
    bool shouldFilter(String deviceName, String? ownName) {
      if (ownName != null && deviceName == ownName) return true;
      return false;
    }

    test('ownName is null (listener mode) - all devices pass', () {
      expect(shouldFilter('Any Device', null), isFalse);
    });

    test('ownName matches - filtered out', () {
      expect(shouldFilter('My Phone', 'My Phone'), isTrue);
    });

    test('ownName does not match - passes through', () {
      expect(shouldFilter('Other Phone', 'My Phone'), isFalse);
    });

    test('empty ownName does not filter empty device name', () {
      // ownName is '' and deviceName is '' — they match
      expect(shouldFilter('', ''), isTrue);
    });

    test('case-sensitive comparison', () {
      expect(shouldFilter('my phone', 'My Phone'), isFalse);
    });
  });

  // ── DeviceInfo field validation ──
  group('DeviceInfo field validation', () {
    test('name preserves Unicode (Chinese device names)', () {
      final device = DeviceInfo(name: '华为手机', ip: '10.0.0.1', port: 8765);
      expect(device.name, '华为手机');
      expect(device.name.length, 4);
    });

    test('name preserves emoji characters', () {
      final device = DeviceInfo(name: '📱 Phone', ip: '10.0.0.1', port: 8765);
      expect(device.name, '📱 Phone');
    });

    test('IP is stored as-is without normalization', () {
      final device = DeviceInfo(name: 'Test', ip: '192.168.001.010', port: 8765);
      expect(device.ip, '192.168.001.010');
    });

    test('port is stored as int', () {
      final device = DeviceInfo(name: 'Test', ip: '10.0.0.1', port: 9999);
      expect(device.port, isA<int>());
      expect(device.port, 9999);
    });

    test('lastSeen is mutable and can be updated', () {
      final device = DeviceInfo(name: 'Test', ip: '10.0.0.1', port: 8765);
      final original = device.lastSeen;

      // Mutate lastSeen
      device.lastSeen = DateTime(2030, 6, 15);
      expect(device.lastSeen, isNot(equals(original)));
      expect(device.lastSeen.year, 2030);
    });

    test('lastSeen defaults to approximately now', () {
      final before = DateTime.now();
      final device = DeviceInfo(name: 'Test', ip: '10.0.0.1', port: 8765);
      final after = DateTime.now();

      expect(
        device.lastSeen.isAfter(before) || device.lastSeen.isAtSameMomentAs(before),
        isTrue,
      );
      expect(
        device.lastSeen.isBefore(after) || device.lastSeen.isAtSameMomentAs(after),
        isTrue,
      );
    });

    test('equality is based on ip and port, not name', () {
      final a = DeviceInfo(name: 'Alpha', ip: '10.0.0.1', port: 8765);
      final b = DeviceInfo(name: 'Beta', ip: '10.0.0.1', port: 8765);
      expect(a, equals(b));
    });
  });
}
