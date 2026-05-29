import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/mine_controller.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/pages/feedback_page.dart';
import '/resources/pages/help_page.dart';
import '/resources/pages/medicine_list_page.dart';
import '/resources/pages/privacy_page.dart';
import '/resources/pages/profile_page.dart';
import '/resources/pages/receive_data_page.dart';
import '/resources/pages/send_data_page.dart';
import '/resources/pages/settings_page.dart';
import '/resources/themes/app_colors.dart';
import '/resources/widgets/od/od_profile_card.dart';
import '/resources/widgets/od/od_settings_section.dart';

class MinePage extends NyStatefulWidget<MineController> {
  static RouteView path = ("/mine", (_) => MinePage());

  MinePage({super.key}) : super(child: () => _MinePageState());
}

class _MinePageState extends NyPage<MinePage> {
  MineController get controller => widget.controller;

  @override
  bool get stateManaged => true;

  @override
  get init => () async {
    await controller.loadSummary();
  };

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.general.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(OdSpacing.page, 8, OdSpacing.page, 32),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(
                '我的',
                style: TextStyle(
                  fontSize: OdFontSize.display,
                  fontWeight: FontWeight.w700,
                  color: context.color.general.content,
                ),
              ),
            ),
            OdProfileCard(
              nickname: controller.nickname,
              streakDays: controller.streakDays,
              todayGroupsTaken: controller.todayGroupsTaken,
              todayGroupsTotal: controller.todayGroupsTotal,
              avatarPath: controller.avatarPath,
              onTap: () {
                routeTo(
                  ProfilePage.path,
                  onPop: (value) async {
                    if (value == true) {
                      await controller.loadSummary();
                      controller.refreshPage();
                    }
                  },
                );
              },
            ),
            const SizedBox(height: 20),
            OdSettingsSection(
              title: '药品管理',
              children: [
                OdSettingsTile(
                  icon: Icons.medication_outlined,
                  title: '我的药品',
                  value: '${controller.medicineCount} 种',
                  iconTone: OdSettingsIconTone.green,
                  onTap: () => routeTo(MedicineListPage.path),
                ),
              ],
            ),
            const SizedBox(height: 20),
            OdSettingsSection(
              title: '数据管理',
              children: [
                OdSettingsTile(
                  icon: Icons.download_outlined,
                  title: '导入数据',
                  iconTone: OdSettingsIconTone.blue,
                  onTap: () => routeTo(ReceiveDataPage.path),
                ),
                OdSettingsTile(
                  icon: Icons.upload_outlined,
                  title: '导出数据',
                  iconTone: OdSettingsIconTone.green,
                  showDivider: false,
                  onTap: () => routeTo(SendDataPage.path),
                ),
              ],
            ),
            const SizedBox(height: 20),
            OdSettingsSection(
              title: '高级设置',
              children: [
                OdSettingsTile(
                  icon: Icons.settings_outlined,
                  title: '设置',
                  value: '通知、主题',
                  iconTone: OdSettingsIconTone.blue,
                  showDivider: false,
                  onTap: () => routeTo(SettingsPage.path),
                ),
              ],
            ),
            const SizedBox(height: 20),
            OdSettingsSection(
              title: '关于',
              children: [
                OdSettingsTile(
                  icon: Icons.help_outline,
                  title: '使用帮助',
                  iconTone: OdSettingsIconTone.green,
                  onTap: () => routeTo(HelpPage.path),
                ),
                OdSettingsTile(
                  icon: Icons.feedback_outlined,
                  title: '意见反馈',
                  iconTone: OdSettingsIconTone.blue,
                  onTap: () => routeTo(FeedbackPage.path),
                ),
                OdSettingsTile(
                  icon: Icons.shield_outlined,
                  title: '隐私政策',
                  iconTone: OdSettingsIconTone.red,
                  showDivider: false,
                  onTap: () => routeTo(PrivacyPage.path),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                '康服药 v1.0.0',
                style: TextStyle(fontSize: OdFontSize.caption, color: context.color.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
