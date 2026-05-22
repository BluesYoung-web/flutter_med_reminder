/*
 * @Author: zhangyang
 * @Date: 2026-05-18 12:15:25
 * @LastEditTime: 2026-05-19 09:43:02
 * @Description: 
 */
import 'package:flutter/material.dart';
import '/bootstrap/env.g.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'bootstrap/boot.dart';
import '/app/services/alarm_service.dart';
import '/app/services/notification_service.dart';

/// Nylo - Framework for Flutter Developers
/// Docs: https://nylo.dev/docs/7.x

/// Main entry point for the application.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AlarmService.init();
  await NotificationService.init();

  await Nylo.init(
    env: Env.get,
    setup: Boot.nylo(),
    appLifecycle: {
      AppLifecycleState.resumed: () {
        print("App resumed");
      },
      AppLifecycleState.paused: () {
        print("App paused");
      },
    },
  );
}
