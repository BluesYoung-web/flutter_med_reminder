import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';

class PrivacyPage extends NyStatefulWidget {
  static RouteView path = ("/privacy", (_) => PrivacyPage());

  PrivacyPage({super.key}) : super(child: () => _PrivacyPageState());
}

class _PrivacyPageState extends NyPage<PrivacyPage> {
  @override
  Widget view(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: const Text('隐私政策').titleLarge(color: context.color.general.content),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '康服药 — 隐私政策',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: context.color.general.content),
            ),
            const SizedBox(height: 8),
            Text(
              '最后更新：2026年5月',
              style: TextStyle(fontSize: 13, color: context.color.muted),
            ),
            const SizedBox(height: 24),
            _buildSection(context, '1. 信息收集', '康服药是一款本地优先的应用。我们不会收集、存储或传输您的个人信息到任何外部服务器。所有数据（包括药品信息、服药记录、个人设置）均存储在您的设备本地。'),
            _buildSection(context, '2. 权限使用', '• 相机权限：仅用于拍照识别药品包装\n• 通知权限：仅用于发送服药提醒\n• 闹钟权限：仅用于设置精确闹钟提醒\n• 存储权限：仅用于保存药品图片和导出数据\n\n所有权限均为可选，您可以随时在系统设置中关闭。'),
            _buildSection(context, '3. 数据存储', '所有数据使用 SQLite 数据库存储在应用私有目录中。其他应用无法访问这些数据。您可以随时通过「导出数据」功能备份数据，或通过「删除数据」功能清除所有数据。'),
            _buildSection(context, '4. 数据安全', '我们重视您的数据安全。由于所有数据存储在本地，不存在数据泄露的风险。建议您定期备份数据以防设备丢失或损坏。'),
            _buildSection(context, '5. 第三方服务', '康服药不集成任何第三方分析、广告或追踪服务。OCR 文字识别功能在设备本地运行，不会将图片上传到云端。'),
            _buildSection(context, '6. 儿童隐私', '康服药不面向 13 岁以下儿童。我们不会故意收集儿童的个人信息。'),
            _buildSection(context, '7. 政策更新', '我们可能会不时更新本隐私政策。更新后的政策将在应用内发布。继续使用康服药即表示您同意更新后的政策。'),
            _buildSection(context, '8. 联系我们', '如果您对本隐私政策有任何疑问，请通过「意见反馈」功能联系我们。'),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.color.general.content),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(fontSize: 14, color: context.color.muted, height: 1.7),
          ),
        ],
      ),
    );
  }
}
