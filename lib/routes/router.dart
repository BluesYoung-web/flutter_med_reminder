/*
 * @Author: zhangyang
 * @Date: 2026-05-20 13:07:17
 * @LastEditTime: 2026-05-28 19:00:00
 * @Description: App Router
 */
import '/resources/pages/not_found_page.dart';
import '/resources/pages/gate_page.dart';
import '/resources/pages/home_page.dart';
import '/resources/pages/medicine_list_page.dart';
import '/resources/pages/add_medicine_page.dart';
import '/resources/pages/history_page.dart';
import '/resources/pages/mine_page.dart';
import '/resources/pages/onboarding_page.dart';
import '/resources/pages/group_management_page.dart';
import '/resources/pages/settings_page.dart';
import '/resources/pages/send_data_page.dart';
import '/resources/pages/receive_data_page.dart';
import '/resources/pages/profile_page.dart';
import '/resources/pages/help_page.dart';
import '/resources/pages/feedback_page.dart';
import '/resources/pages/privacy_page.dart';
import '/resources/pages/navigation_hubs/base/base_navigation_hub.dart';
import 'package:nylo_framework/nylo_framework.dart';

/* App Router
|--------------------------------------------------------------------------
| * [Tip] Create pages faster 🚀
| Terminal: "dart run nylo_framework:main make:page <name>"
|
| Learn more https://nylo.dev/docs/7.x/router
|-------------------------------------------------------------------------- */

appRouter() => nyRoutes((router) {
  router.add(GatePage.path).initialRoute();
  router.add(BaseNavigationHub.path);
  router.add(HomePage.path);
  router.add(OnboardingPage.path);
  router.add(MedicineListPage.path);
  router.add(AddMedicinePage.path);
  router.add(HistoryPage.path);
  router.add(MinePage.path);
  router.add(GroupManagementPage.path);
  router.add(SettingsPage.path);
  router.add(SendDataPage.path);
  router.add(ReceiveDataPage.path);
  router.add(ProfilePage.path);
  router.add(HelpPage.path);
  router.add(FeedbackPage.path);
  router.add(PrivacyPage.path);

  router.add(NotFoundPage.path).unknownRoute();
});
