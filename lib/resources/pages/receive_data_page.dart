import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/services/network_discovery_service.dart';
import '/app/services/network_transfer_service.dart';
import '/app/controllers/settings_controller.dart';
import '/app/services/data_export_service.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';

class ReceiveDataPage extends NyStatefulWidget {
  static RouteView path = ("/receive-data", (_) => ReceiveDataPage());

  ReceiveDataPage({super.key}) : super(child: () => _ReceiveDataPageState());
}

class _ReceiveDataPageState extends NyPage<ReceiveDataPage> {
  final NetworkDiscoveryService _discovery = NetworkDiscoveryService();
  final Map<String, DeviceInfo> _devices = {};
  bool _isScanning = false;
  bool _isConnecting = false;

  @override
  void dispose() {
    _discovery.dispose();
    super.dispose();
  }

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: const Text('接收数据')
            .titleLarge(color: context.color.general.content),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Scan button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isScanning ? null : _startScan,
                icon: Icon(
                    _isScanning ? Icons.hourglass_top : Icons.search,
                    color: Colors.white),
                label:
                    Text(_isScanning ? '扫描中...' : '扫描附近设备'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.color.general.primaryAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Device list
            Text('发现的设备',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: context.color.general.content)),
            const SizedBox(height: 12),

            Expanded(
              child: _devices.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.devices_other,
                              size: 48, color: context.color.muted),
                          const SizedBox(height: 12),
                          Text(
                            _isScanning
                                ? '正在搜索附近设备...'
                                : '点击上方按钮开始扫描',
                            style: TextStyle(
                                fontSize: 14, color: context.color.muted),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _devices.length,
                      itemBuilder: (context, index) {
                        final device = _devices.values.elementAt(index);
                        return _buildDeviceCard(context, device);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceCard(BuildContext context, DeviceInfo device) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: context.color.general.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: _isConnecting ? null : () => _connectToDevice(device),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.color.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.color.general.primaryAccent
                        .withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.phone_android,
                      color: context.color.general.primaryAccent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(device.name,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: context.color.general.content)),
                      Text(device.ip,
                          style: TextStyle(
                              fontSize: 12,
                              color: context.color.muted,
                              fontFamily: 'monospace')),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: context.color.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _devices.clear();
    });

    _discovery.discoveredDevices.listen((device) {
      setState(() {
        _devices[device.ip] = device;
      });
    });

    await _discovery.startListening();

    // Stop scanning after 10 seconds
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted) {
        setState(() => _isScanning = false);
        _discovery.stop();
      }
    });
  }

  Future<void> _connectToDevice(DeviceInfo device) async {
    setState(() => _isConnecting = true);

    try {
      // Ping first
      final reachable = await NetworkTransferService.ping(device.ip,
          port: device.port);
      if (!reachable) {
        if (mounted) showToastWarning(description: '设备不可达');
        return;
      }

      // Fetch data
      final importResult = await NetworkTransferService.fetchData(device.ip,
          port: device.port);

      if (mounted) {
        _showImportPreview(context, importResult);
      }
    } catch (e) {
      if (mounted) showToastWarning(description: '连接失败: $e');
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  void _showImportPreview(BuildContext context, ImportResult importResult) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.color.general.surface,
        title: Text('确认导入',
            style: TextStyle(color: context.color.general.content)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('将导入以下数据:',
                style: TextStyle(color: context.color.general.content)),
            const SizedBox(height: 8),
            Text('• 药品: ${importResult.medicines.length} 条',
                style: TextStyle(color: context.color.general.content)),
            if (importResult.mode == 'full') ...[
              Text('• 日程: ${importResult.schedules.length} 条',
                  style: TextStyle(color: context.color.general.content)),
              Text('• 历史: ${importResult.history.length} 条',
                  style: TextStyle(color: context.color.general.content)),
            ],
            const SizedBox(height: 12),
            Text('注意: 导入将覆盖现有数据!',
                style: TextStyle(
                    color: context.color.warning,
                    fontWeight: FontWeight.w600)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text('取消', style: TextStyle(color: context.color.muted)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _performImport(context, importResult);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: context.color.general.primaryAccent),
            child: const Text('确认导入'),
          ),
        ],
      ),
    );
  }

  Future<void> _performImport(
      BuildContext context, ImportResult importResult) async {
    try {
      final controller = SettingsController();
      await controller.performImport(importResult);
      if (mounted) {
        showToastSuccess(description: '导入成功');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showToastWarning(description: '导入失败: $e');
    }
  }
}
