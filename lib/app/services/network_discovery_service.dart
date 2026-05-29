import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// UDP-based device discovery on local network
class NetworkDiscoveryService {
  static const int _discoveryPort = 45678;
  static const String _magicPrefix = 'MED_REMINDER_DISCOVERY';
  static const Duration _broadcastInterval = Duration(seconds: 3);

  RawDatagramSocket? _socket;
  Timer? _broadcastTimer;
  final _deviceController = StreamController<DeviceInfo>.broadcast();

  Stream<DeviceInfo> get discoveredDevices => _deviceController.stream;

  /// Start broadcasting this device's presence
  Future<void> startBroadcasting(String deviceName) async {
    _socket ??= await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      _discoveryPort,
      reuseAddress: true,
    );
    _socket!.broadcastEnabled = true;

    // Also listen for other devices
    _socket!.listen((event) {
      if (event == RawSocketEvent.read) {
        final datagram = _socket!.receive();
        if (datagram != null) {
          _handleDatagram(datagram, deviceName);
        }
      }
    });

    // Broadcast immediately then every 3 seconds
    _broadcast(deviceName);
    _broadcastTimer = Timer.periodic(_broadcastInterval, (_) {
      _broadcast(deviceName);
    });
  }

  /// Start listening for other devices (without broadcasting)
  Future<void> startListening() async {
    _socket ??= await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      _discoveryPort,
      reuseAddress: true,
    );
    _socket!.broadcastEnabled = true;

    _socket!.listen((event) {
      if (event == RawSocketEvent.read) {
        final datagram = _socket!.receive();
        if (datagram != null) {
          _handleDatagram(datagram, null);
        }
      }
    });
  }

  void _broadcast(String deviceName) {
    final interfaces = NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLinkLocal: false,
    );
    interfaces.then((interfaces) {
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          final message = jsonEncode({
            'prefix': _magicPrefix,
            'device': deviceName,
            'ip': addr.address,
            'port': 8765, // HTTP server port
            'timestamp': DateTime.now().millisecondsSinceEpoch,
          });
          try {
            _socket!.send(
              utf8.encode(message),
              InternetAddress('255.255.255.255'),
              _discoveryPort,
            );
          } catch (_) {}
        }
      }
    });
  }

  void _handleDatagram(Datagram datagram, String? ownName) {
    try {
      final json =
          jsonDecode(utf8.decode(datagram.data)) as Map<String, dynamic>;
      if (json['prefix'] != _magicPrefix) return;
      final deviceName = json['device'] as String? ?? 'Unknown';
      final ip = json['ip'] as String?;
      final port = json['port'] as int? ?? 8765;

      // Ignore own broadcasts
      if (ownName != null && deviceName == ownName) return;

      if (ip != null) {
        _deviceController.add(DeviceInfo(
          name: deviceName,
          ip: ip,
          port: port,
        ));
      }
    } catch (_) {}
  }

  Future<void> stop() async {
    _broadcastTimer?.cancel();
    _broadcastTimer = null;
    _socket?.close();
    _socket = null;
  }

  void dispose() {
    stop();
    _deviceController.close();
  }
}

class DeviceInfo {
  final String name;
  final String ip;
  final int port;
  DateTime lastSeen;

  DeviceInfo({
    required this.name,
    required this.ip,
    required this.port,
    DateTime? lastSeen,
  }) : lastSeen = lastSeen ?? DateTime.now();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviceInfo && ip == other.ip && port == other.port;

  @override
  int get hashCode => ip.hashCode ^ port.hashCode;
}
