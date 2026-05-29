import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';

class HelpPage extends NyStatefulWidget {
  static RouteView path = ("/help", (_) => HelpPage());

  HelpPage({super.key}) : super(child: () => _HelpPageState());
}

class _HelpPageState extends NyPage<HelpPage> {
  @override
  Widget view(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: const Text('使用帮助').titleLarge(color: context.color.general.content),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildFaqItem(context, '如何添加药品？', '点击首页右上角的「+」按钮，或进入「我的 → 药品管理 → 添加药品」。支持拍照自动识别和手动输入两种方式。'),
          _buildFaqItem(context, '如何设置服药提醒？', '添加药品时设置每日服药次数，系统会自动生成服药组和闹钟提醒。闹钟会在设定时间强制响铃并唤醒屏幕。'),
          _buildFaqItem(context, '什么是服药组？', '服药组是将同一时间段需要服用的药品归为一组。例如「第一组：早上 8:00」包含阿司匹林和维生素C。完成一组后自动解锁下一组。'),
          _buildFaqItem(context, '如何查看服药记录？', '进入「我的 → 用药记录」，可以查看依从率、最近7天柱状图、月度热力图和详细时间线。'),
          _buildFaqItem(context, '如何导出/导入数据？', '进入「我的 → 导出数据」可将数据备份为文件。导入数据功能支持从文件恢复。'),
          _buildFaqItem(context, '闹钟不响怎么办？', '请检查：1) 系统设置中是否允许康服药发送通知；2) 是否开启了精确闹钟权限；3) 手机是否开启了勿扰模式。'),
          _buildFaqItem(context, '数据安全吗？', '所有数据存储在您的手机本地，不会上传到任何服务器。您可以通过导出功能自行备份。'),
        ],
      ),
    );
  }

  Widget _buildFaqItem(BuildContext context, String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.color.general.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.color.border),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        shape: const Border(),
        title: Text(
          question,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.color.general.content),
        ),
        iconColor: context.color.general.primaryAccent,
        collapsedIconColor: context.color.muted,
        children: [
          Text(
            answer,
            style: TextStyle(fontSize: 14, color: context.color.muted, height: 1.6),
          ),
        ],
      ),
    );
  }
}
