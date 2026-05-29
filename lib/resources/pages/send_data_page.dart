import 'package:flutter/material.dart';
import 'dart:io';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/services/network_discovery_service.dart';
import '/app/services/network_transfer_service.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';

class SendDataPage extends NyStatefulWidget {
  static RouteView path = ("/send-data", (_) => SendDataPage());

  SendDataPage({super.key}) : super(child: () => _SendDataPageState());
}

class _SendDataPageState extends NyPage<SendDataPage> {
  final NetworkDiscoveryService _discovery = NetworkDiscoveryService();
  final NetworkTransferService _transfer = NetworkTransferService();

  String _mode = 'full';
  bool _isSharing = false;
  String? _serverIp;
  int _transferCount = 0;

  @override
  void dispose() {
    _discovery.dispose();
    _transfer.stopServer();
    super.dispose();
  }

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title:
            const Text('发送数据').titleLarge(color: context.color.general.content),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mode selection
            Text('选择发送模式',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: context.color.general.content)),
            const SizedBox(height: 12),
            _buildModeCard(context, 'medicine_only', '仅药品', '只发送药品信息',
                Icons.medication_outlined),
            const SizedBox(height: 8),
            _buildModeCard(context, 'full', '全量备份', '药品 + 日程 + 历史记录',
                Icons.backup_outlined),
            const SizedBox(height: 32),

            // Status area
            if (_isSharing) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: context.color.general.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.color.border),
                ),
                child: Column(
                  children: [
                    Icon(Icons.wifi,
                        size: 48,
                        color: context.color.general.primaryAccent),
                    const SizedBox(height: 16),
                    Text('等待接收方连接...',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: context.color.general.content)),
                    const SizedBox(height: 8),
                    if (_serverIp != null)
                      Text('IP: $_serverIp:8765',
                          style: TextStyle(
                              fontSize: 14,
                              color: context.color.muted,
                              fontFamily: 'monospace')),
                    const SizedBox(height: 16),
                    if (_transferCount > 0)
                      Text('已传输 $_transferCount 次',
                          style: TextStyle(
                              fontSize: 14, color: context.color.success)),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _stopSharing,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.color.danger,
                          foregroundColor: Colors.white,
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('停止发送'),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _startSharing,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.color.general.primaryAccent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    textStyle: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('开始发送'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildModeCard(BuildContext context, String value, String title,
      String subtitle, IconData icon) {
    final isSelected = _mode == value;
    return GestureDetector(
      onTap: () => setState(() => _mode = value),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? context.color.general.primaryAccent.withValues(alpha: 0.08)
              : context.color.general.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? context.color.general.primaryAccent
                : context.color.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: isSelected
                    ? context.color.general.primaryAccent
                    : context.color.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: context.color.general.content)),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 12, color: context.color.muted)),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle,
                  color: context.color.general.primaryAccent),
          ],
        ),
      ),
    );
  }

  Future<void> _startSharing() async {
    try {
      // Start HTTP server
      await _transfer.startServer(mode: _mode);

      // Get local IP
      final interfaces = await NetworkInterface.list(
          type: InternetAddressType.IPv4, includeLinkLocal: false);
      String? localIp;
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          if (!addr.address.startsWith('127.')) {
            localIp = addr.address;
            break;
          }
        }
        if (localIp != null) break;
      }

      setState(() {
        _isSharing = true;
        _serverIp = localIp ?? '未知';
      });

      // Start broadcasting
      await _discovery.startBroadcasting('发送方设备');

      showToastSuccess(description: '已开始发送，等待接收方...');
    } catch (e) {
      showToastWarning(description: '启动失败: $e');
    }
  }

  Future<void> _stopSharing() async {
    await _transfer.stopServer();
    await _discovery.stop();
    setState(() {
      _isSharing = false;
      _serverIp = null;
    });
  }
}
