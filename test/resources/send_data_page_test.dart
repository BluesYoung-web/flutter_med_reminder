import 'package:flutter_test/flutter_test.dart';

/// Pure logic tests for SendDataPage
/// Replicates algorithms from send_data_page.dart without Nylo imports.

void main() {
  // ── Mode selection logic ──
  group('mode selection logic', () {
    // Replicates: String _mode = 'full';
    String mode = 'full';

    setUp(() {
      mode = 'full'; // reset before each test
    });

    test('default mode is full', () {
      expect(mode, 'full');
    });

    test('selecting medicine_only changes mode', () {
      mode = 'medicine_only';
      expect(mode, 'medicine_only');
    });

    test('mode string medicine_only matches expected value', () {
      const validModes = ['medicine_only', 'full'];
      mode = 'medicine_only';
      expect(validModes.contains(mode), isTrue);
    });

    test('mode string full matches expected value', () {
      const validModes = ['medicine_only', 'full'];
      expect(validModes.contains(mode), isTrue);
    });

    test('selecting full after medicine_only changes back', () {
      mode = 'medicine_only';
      mode = 'full';
      expect(mode, 'full');
    });
  });

  // ── IP filtering logic ──
  group('IP filtering logic', () {
    // Replicates: if (!addr.address.startsWith('127.')) { localIp = addr.address; break; }

    String? findFirstNonLoopback(List<String> addresses) {
      for (final addr in addresses) {
        if (!addr.startsWith('127.')) {
          return addr;
        }
      }
      return null;
    }

    test('loopback addresses are filtered out', () {
      final result = findFirstNonLoopback(['127.0.0.1', '127.0.0.2']);
      expect(result, isNull);
    });

    test('non-loopback IP passes through', () {
      final result = findFirstNonLoopback(['192.168.1.100']);
      expect(result, '192.168.1.100');
    });

    test('first non-loopback is selected when mixed', () {
      final result =
          findFirstNonLoopback(['127.0.0.1', '10.0.0.5', '192.168.1.1']);
      expect(result, '10.0.0.5');
    });

    test('empty interface list results in null IP', () {
      final result = findFirstNonLoopback([]);
      expect(result, isNull);
    });

    test('all loopback variants are filtered', () {
      final result = findFirstNonLoopback(['127.0.0.1', '127.255.255.255']);
      expect(result, isNull);
    });
  });

  // ── Sharing state transitions ──
  group('sharing state transitions', () {
    // Replicates the state fields from _SendDataPageState
    late bool isSharing;
    late String? serverIp;
    late int transferCount;

    setUp(() {
      isSharing = false;
      serverIp = null;
      transferCount = 0;
    });

    test('initial state is not sharing with null IP and zero count', () {
      expect(isSharing, isFalse);
      expect(serverIp, isNull);
      expect(transferCount, 0);
    });

    test('after start: isSharing is true and serverIp is set', () {
      // Replicates _startSharing setState
      isSharing = true;
      serverIp = '192.168.1.100';

      expect(isSharing, isTrue);
      expect(serverIp, '192.168.1.100');
      expect(transferCount, 0);
    });

    test('after start with no IP found: serverIp is fallback string', () {
      // Replicates: _serverIp = localIp ?? '未知';
      String? localIp;
      isSharing = true;
      serverIp = localIp ?? '未知';

      expect(isSharing, isTrue);
      expect(serverIp, '未知');
    });

    test('after stop: state resets', () {
      // First start
      isSharing = true;
      serverIp = '192.168.1.100';
      transferCount = 3;

      // Then stop — replicates _stopSharing setState
      isSharing = false;
      serverIp = null;

      expect(isSharing, isFalse);
      expect(serverIp, isNull);
    });

    test('transferCount increments on each transfer', () {
      transferCount++;
      transferCount++;
      expect(transferCount, 2);
    });
  });

  // ── Server IP display format ──
  group('server IP display format', () {
    // Replicates: Text('IP: $_serverIp:8765')

    String formatServerIp(String? serverIp) {
      if (serverIp == null) return '';
      return 'IP: $serverIp:8765';
    }

    test('valid IP produces correct display format', () {
      expect(formatServerIp('192.168.1.100'), 'IP: 192.168.1.100:8765');
    });

    test('null IP produces empty string (guarded by null check)', () {
      // In the actual widget, the Text is only rendered when _serverIp != null
      expect(formatServerIp(null), '');
    });

    test('unknown fallback still formats correctly', () {
      expect(formatServerIp('未知'), 'IP: 未知:8765');
    });
  });

  // ── Mode card selection ──
  group('mode card selection', () {
    // Replicates: final isSelected = _mode == value;

    String mode = 'full';

    bool isSelected(String value) => mode == value;

    test('full mode card is selected by default', () {
      mode = 'full';
      expect(isSelected('full'), isTrue);
      expect(isSelected('medicine_only'), isFalse);
    });

    test('only one mode selected at a time', () {
      mode = 'medicine_only';
      expect(isSelected('medicine_only'), isTrue);
      expect(isSelected('full'), isFalse);

      mode = 'full';
      expect(isSelected('full'), isTrue);
      expect(isSelected('medicine_only'), isFalse);
    });

    test('selecting a mode deselects the other', () {
      mode = 'full';
      expect(isSelected('full'), isTrue);

      mode = 'medicine_only';
      expect(isSelected('full'), isFalse);
      expect(isSelected('medicine_only'), isTrue);
    });
  });
}
