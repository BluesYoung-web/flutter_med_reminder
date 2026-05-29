/*
 * @Author: zhangyang
 * @Date: 2026-05-18 12:15:25
 * @LastEditTime: 2026-05-19 09:43:02
 * @Description: 
 */
import 'dart:async';

import 'package:flutter/material.dart';
import '/bootstrap/env.g.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'bootstrap/boot.dart';
import '/app/services/alarm_service.dart';
import '/app/services/home_refresh_service.dart';
import '/app/services/medicine_alarm_coordinator.dart';
import '/app/services/notification_service.dart';
import '/app/services/permission_service.dart';
import '/config/app_overlay.dart';

/// Nylo - Framework for Flutter Developers
/// Docs: https://nylo.dev/docs/7.x

/// Main entry point for the application.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppOverlay.configure();
  PermissionService.configure();
  await AlarmService.init();
  await NotificationService.init(
    onNotificationResponse: MedicineAlarmCoordinator.handleNotificationResponse,
  );

  await Nylo.init(
    env: Env.get,
    setup: Boot.nylo(),
    appLifecycle: {
      AppLifecycleState.paused: () {
        if (PermissionService.isInPermissionFlow) return;
        unawaited(AlarmService.rescheduleAllPendingFromDatabase());
      },
      AppLifecycleState.resumed: () {
        unawaited(MedicineAlarmCoordinator.processPendingActions());
        if (PermissionService.isInPermissionFlow) return;
        unawaited(HomeRefreshService.refreshTodaySchedules());
        unawaited(MedicineAlarmCoordinator.syncRingingAlarms());
      },
    },
  );
}
