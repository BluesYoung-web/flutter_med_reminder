import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/controllers/settings_controller.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';
import '/resources/pages/group_management_page.dart';
import '/resources/pages/privacy_page.dart';

class SettingsPage extends NyStatefulWidget<SettingsController> {
  static RouteView path = ("/settings", (_) => SettingsPage());

  SettingsPage({super.key}) : super(child: () => _SettingsPageState());
}

class _SettingsPageState extends NyPage<SettingsPage> {
  SettingsController get controller => widget.controller;

  bool _notificationsEnabled = true;
  bool _alarmEnabled = true;
  String _themeMode = 'system';

  @override
  bool get stateManaged => true;

  @override
  get init => () async {
    final prefs = await SharedPreferences.getInstance();
    _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
    _alarmEnabled = prefs.getBool('alarm_enabled') ?? true;
    _themeMode = prefs.getString('theme_mode') ?? 'system';
  };

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: const Text('设置').titleLarge(color: context.color.general.content),
        elevation: 0,
      ),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          _buildSection(context, '通知', [
            _buildSwitchTile(context, Icons.notifications_outlined, '服药提醒', '到时间提醒服药', _notificationsEnabled, (v) async {
              setState(() => _notificationsEnabled = v);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('notifications_enabled', v);
            }),
            _buildSwitchTile(context, Icons.alarm_outlined, '闹钟模式', '强制音量 + 唤醒屏幕', _alarmEnabled, (v) async {
              setState(() => _alarmEnabled = v);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('alarm_enabled', v);
            }),
          ]),
          _buildSection(context, '显示', [
            _buildThemeTile(context),
          ]),
          _buildSection(context, '管理', [
            _buildMenuItem(context, Icons.folder_outlined, '服药组管理', '编辑服药计划分组', () {
              routeTo(GroupManagementPage.path);
            }),
          ]),
          _buildSection(context, '数据', [
            _buildInfoTile(context, '请前往「我的 → 数据管理」'),
          ]),
          _buildSection(context, '关于', [
            _buildMenuItem(context, Icons.info_outline, '关于康服药', 'v1.0.0', () {}),
            _buildMenuItem(context, Icons.shield_outlined, '隐私政策', '', () {
              routeTo(PrivacyPage.path);
            }),
            _buildMenuItem(context, Icons.description_outlined, '开源许可', '', () {}),
          ]),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.color.muted)),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: context.color.general.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.color.border),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSwitchTile(BuildContext context, IconData icon, String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return ListTile(
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: context.color.general.primaryAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: context.color.general.primaryAccent),
      ),
      title: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.color.general.content)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: context.color.muted)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: context.color.general.primaryAccent,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }

  Widget _buildInfoTile(BuildContext context, String message) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: context.color.general.primaryAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(Icons.info_outline, size: 20, color: context.color.general.primaryAccent),
      ),
      title: Text(message, style: TextStyle(fontSize: 14, color: context.color.muted)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }

  Widget _buildThemeTile(BuildContext context) {
    final labels = {'system': '跟随系统', 'light': '浅色', 'dark': '深色'};
    return ListTile(
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: context.color.general.primaryAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(Icons.palette_outlined, size: 20, color: context.color.general.primaryAccent),
      ),
      title: Text('主题', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.color.general.content)),
      subtitle: Text(labels[_themeMode] ?? '跟随系统', style: TextStyle(fontSize: 12, color: context.color.muted)),
      trailing: Icon(Icons.chevron_right, size: 20, color: context.color.muted),
      onTap: () => _showThemePicker(context),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }

  void _showThemePicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.color.general.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Text('选择主题', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: context.color.general.content)),
            const SizedBox(height: 16),
            _buildThemeOption(ctx, 'system', '跟随系统', Icons.brightness_auto),
            _buildThemeOption(ctx, 'light', '浅色模式', Icons.light_mode),
            _buildThemeOption(ctx, 'dark', '深色模式', Icons.dark_mode),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeOption(BuildContext context, String value, String label, IconData icon) {
    final isSelected = _themeMode == value;
    return ListTile(
      leading: Icon(icon, color: isSelected ? context.color.general.primaryAccent : context.color.muted),
      title: Text(label, style: TextStyle(
        fontSize: 16,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        color: isSelected ? context.color.general.primaryAccent : context.color.general.content,
      )),
      trailing: isSelected ? Icon(Icons.check, color: context.color.general.primaryAccent) : null,
      onTap: () async {
        setState(() => _themeMode = value);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('theme_mode', value);
        if (context.mounted) {
          controller.applyTheme(context, value);
          Navigator.pop(context);
        }
      },
    );
  }

  Widget _buildMenuItem(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap) {
    return ListTile(
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: context.color.general.primaryAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: context.color.general.primaryAccent),
      ),
      title: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.color.general.content)),
      subtitle: subtitle.isNotEmpty ? Text(subtitle, style: TextStyle(fontSize: 12, color: context.color.muted)) : null,
      trailing: Icon(Icons.chevron_right, size: 20, color: context.color.muted),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }
}
