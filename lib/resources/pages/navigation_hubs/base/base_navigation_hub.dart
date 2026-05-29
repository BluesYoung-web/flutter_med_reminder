import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/bootstrap/extensions.dart';
import '/resources/pages/home_page.dart';
import '/resources/pages/mine_page.dart';
import '/resources/themes/app_colors.dart';

class BaseNavigationHub extends NyStatefulWidget with BottomNavPageControls {
  static RouteView path = ("/base", (_) => BaseNavigationHub());

  BaseNavigationHub({super.key})
      : super(
            child: () => _BaseNavigationHubState(),
            stateName: path.stateName());

  /// State actions
  static NavigationHubStateActions stateActions =
      NavigationHubStateActions(path.stateName());
}

class _BaseNavigationHubState extends NavigationHub<BaseNavigationHub> {

  /// Layout builder
  @override
  NavigationHubLayout? layout(BuildContext context) =>
      NavigationHubLayout.bottomNav(
        backgroundColor: const Color(0xFFFFFFFF),
        selectedItemColor: const Color(0xFF0D9488),
        unselectedItemColor: const Color(0xFF78716C),
      );

  /// Should the state be maintained
  @override
  bool get maintainState => true;

  /// The initial index
  @override
  int get initialIndex => 0;

  /// Navigation pages
  _BaseNavigationHubState() : super(() => {
    0: NavigationTab.tab(
      title: "首页",
      page: HomePage(),
      icon: const Icon(Icons.home_rounded),
    ),
    1: NavigationTab.tab(
      title: "我的",
      page: MinePage(),
      icon: const Icon(Icons.person_rounded),
    ),
  });

  /// Handle the tap event
  @override
  onTap(int index) {
    super.onTap(index);
  }
}
