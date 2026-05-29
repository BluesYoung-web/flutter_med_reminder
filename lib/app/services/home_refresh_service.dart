import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/home_controller.dart';
import '/resources/pages/home_page.dart';

/// 药品/日程变更后刷新首页今日用药数据。
class HomeRefreshService {
  HomeRefreshService._();

  static Future<void> refreshTodaySchedules() async {
    final controller =
        Nylo.instance.getController(HomeController) as HomeController?;
    if (controller != null) {
      await controller.loadTodaySchedules();
    }
    // 通过 RouteView 广播刷新，避免 controller.state 未绑定时 refreshPage 无效。
    StateAction.refreshPage(HomePage.path);
  }
}
