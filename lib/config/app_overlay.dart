import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

/// 全局 SmartDialog 初始化与默认样式。
class AppOverlay {
  AppOverlay._();

  static void configure() {
    SmartDialog.config
      ..custom = SmartConfigCustom(
        maskColor: Colors.black.withValues(alpha: 0.45),
        useAnimation: true,
        clickMaskDismiss: false,
        backType: SmartBackType.block,
      );
  }

  static TransitionBuilder get materialBuilder => FlutterSmartDialog.init();

  static NavigatorObserver get observer => FlutterSmartDialog.observer;
}
