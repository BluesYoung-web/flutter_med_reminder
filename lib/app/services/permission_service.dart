import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_permission/smart_permission.dart';
import '/resources/widgets/od/od_permission_dialog.dart';

class PermissionService {
  static const _androidChannel = MethodChannel('nylo.dev/android');
  static const _batteryDismissKey = 'battery_optimization_dismissed';

  static bool _configured = false;
  static bool _inPermissionFlow = false;

  /// Gate 页引导权限时为 true，避免切到系统设置时触发闹钟重登记/弹窗。
  static bool get isInPermissionFlow => _inPermissionFlow;

  static const _denyLabel = '稍后再说';
  static const _allowLabel = '去开启';
  static const _settingsLabel = '去设置';

  static void configure() {
    if (_configured) return;
    _configured = true;

    SmartPermission.config
      ..primaryColor = const Color(0xFF0891B2)
      ..customDialogBuilder = odPermissionDialogBuilder
      ..titleProvider = (permission) {
        return switch (permission) {
          Permission.notification => '通知权限',
          Permission.scheduleExactAlarm => '精确闹钟权限',
          Permission.camera => '相机权限',
          Permission.photos => '相册权限',
          _ => null,
        };
      }
      ..descriptionProvider = (permission) {
        return switch (permission) {
          Permission.notification =>
            '开启后可在服药时间准时收到提醒，帮助您按时完成每日用药。',
          Permission.scheduleExactAlarm =>
            '开启后闹钟可在锁屏时准时响起，确保您不会错过服药时间。',
          Permission.camera =>
            '用于拍摄药品包装，自动识别药品名称与剂量，减少手动输入。',
          Permission.photos =>
            '用于从相册选择药品图片或更换个人头像。',
          _ => null,
        };
      };
  }

  static Future<bool> requestNotificationPermission(BuildContext context) async {
    configure();
    if (!Platform.isAndroid && !Platform.isIOS) return true;
    return _requestNotification(context);
  }

  static Future<bool> requestExactAlarmPermission(BuildContext context) async {
    configure();
    if (!Platform.isAndroid) return true;
    return _requestExactAlarm(context);
  }

  static Future<bool> requestCameraPermission(BuildContext context) async {
    configure();
    return _runInPermissionFlow(() => SmartPermission.request(
      context,
      permission: Permission.camera,
      style: PermissionDialogStyle.adaptive,
      description: '用于拍摄药品包装，自动识别药品名称与剂量，减少手动输入。',
      okButtonText: _allowLabel,
      denyButtonText: _denyLabel,
      settingsButtonText: _settingsLabel,
    ));
  }

  static Future<bool> requestPhotosPermission(BuildContext context) async {
    configure();
    return _runInPermissionFlow(() => SmartPermission.request(
      context,
      permission: Permission.photos,
      style: PermissionDialogStyle.adaptive,
      description: '用于从相册选择药品图片或更换个人头像。',
      okButtonText: _allowLabel,
      denyButtonText: _denyLabel,
      settingsButtonText: _settingsLabel,
    ));
  }

  static Future<T> _runInPermissionFlow<T>(Future<T> Function() action) async {
    if (_inPermissionFlow) return action();
    _inPermissionFlow = true;
    try {
      return await action();
    } finally {
      _inPermissionFlow = false;
    }
  }

  /// 启动时申请闹钟与通知等核心权限（在 Gate 页引导）。
  static Future<void> requestEssentialPermissions(BuildContext context) async {
    configure();
    _inPermissionFlow = true;
    try {
      if (Platform.isAndroid) {
        await _requestNotification(context);
        if (!context.mounted) return;
        await _requestExactAlarm(context);
        if (!context.mounted) return;
        await requestFullScreenIntentPermission(context);
        if (!context.mounted) return;
        await requestBatteryOptimizationPermission(context);
        return;
      }
      if (Platform.isIOS) {
        await _requestNotification(context);
      }
    } finally {
      _inPermissionFlow = false;
    }
  }

  /// 等待用户从系统设置页返回。所有「跳转设置」类权限共用此逻辑。
  static Future<void> waitForReturnFromExternalApp({
    Duration timeout = const Duration(seconds: 20),
    Future<bool> Function()? permissionGranted,
  }) =>
      _awaitSettingsReturn(
        timeout: timeout,
        permissionGranted: permissionGranted,
      );

  static Future<void> _openSettingsAndAwaitReturn({
    required Future<void> Function() open,
    Future<bool> Function()? permissionGranted,
  }) async {
    await open();
    await _awaitSettingsReturn(permissionGranted: permissionGranted);
  }

  static Future<void> _awaitSettingsReturn({
    Duration timeout = const Duration(seconds: 20),
    Duration overlayFallback = const Duration(seconds: 3),
    Future<bool> Function()? permissionGranted,
  }) async {
    var leftApp = false;
    var returned = false;
    late final AppLifecycleListener listener;
    listener = AppLifecycleListener(
      onPause: () => leftApp = true,
      onResume: () {
        if (leftApp) returned = true;
      },
    );
    final started = DateTime.now();
    try {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final deadline = started.add(timeout);
      while (DateTime.now().isBefore(deadline)) {
        if (permissionGranted != null && await permissionGranted()) {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return;
        }
        if (returned) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          return;
        }
        // 部分机型设置以浮层打开、不触发 pause
        if (!leftApp && DateTime.now().difference(started) > overlayFallback) {
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    } finally {
      listener.dispose();
    }
  }

  static Future<bool> _requestNotification(BuildContext context) async {
    if ((await Permission.notification.status).isGranted) return true;

    // 部分机型（含小米）首次 request 无弹窗，先尝试一次
    var status = await Permission.notification.request();
    if (status.isGranted) return true;
    if (!context.mounted) return false;

    final go = await showOdPermissionDialog(
      context: context,
      title: '通知权限',
      message:
          '将跳转到系统设置，请开启「允许通知」。小米/红米手机请在应用信息里打开通知开关。',
      primaryText: _allowLabel,
      secondaryText: _denyLabel,
    );
    if (go != true || !context.mounted) return false;

    if (Platform.isAndroid) {
      await _openSettingsAndAwaitReturn(
        open: openNotificationSettings,
        permissionGranted: () async =>
            (await Permission.notification.status).isGranted,
      );
      return (await Permission.notification.status).isGranted;
    }

    status = await Permission.notification.request();
    return status.isGranted;
  }

  static Future<bool> _requestExactAlarm(BuildContext context) async {
    if (await canScheduleExactAlarms()) return true;
    if (!context.mounted) return false;

    final go = await showOdPermissionDialog(
      context: context,
      title: '精确闹钟权限',
      message:
          '将跳转到系统设置，请允许「闹钟和提醒」。小米/红米若找不到该选项，请在应用信息中开启相关权限。',
      primaryText: _allowLabel,
      secondaryText: _denyLabel,
    );
    if (go != true || !context.mounted) return false;

    await _openSettingsAndAwaitReturn(
      open: openExactAlarmSettings,
      permissionGranted: canScheduleExactAlarms,
    );
    return canScheduleExactAlarms();
  }

  static Future<bool> ensureCameraAccess(BuildContext context) async {
    configure();
    return requestCameraPermission(context);
  }

  static Future<bool> ensurePhotosAccess(BuildContext context) async {
    configure();
    return requestPhotosPermission(context);
  }

  static Future<bool> checkExactAlarmPermission() async {
    if (Platform.isAndroid) {
      return (await Permission.scheduleExactAlarm.status).isGranted;
    }
    return true;
  }

  static Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    try {
      final allowed =
          await _androidChannel.invokeMethod<bool>('canScheduleExactAlarms');
      return allowed ?? true;
    } on PlatformException {
      return await checkExactAlarmPermission();
    }
  }

  static Future<void> openNotificationSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod<void>('openNotificationSettings');
    } on PlatformException {
      await openAppDetailsSettings();
    }
  }

  static Future<void> openExactAlarmSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod<void>('openExactAlarmSettings');
    } on PlatformException {
      await openAppDetailsSettings();
    }
  }

  static Future<void> openAppDetailsSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod<void>('openAppDetailsSettings');
    } on PlatformException {
      await openAppSettings();
    }
  }

  static Future<bool> checkNotificationPermission() async {
    return (await Permission.notification.status).isGranted;
  }

  static Future<bool> checkFullScreenIntentPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      final granted =
          await _androidChannel.invokeMethod<bool>('canUseFullScreenIntent');
      return granted ?? true;
    } on PlatformException {
      return true;
    }
  }

  static Future<void> openFullScreenIntentSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod<void>('openFullScreenIntentSettings');
    } on PlatformException {
      await openNotificationSettings();
    }
  }

  static Future<bool> requestFullScreenIntentPermission(
    BuildContext context,
  ) async {
    configure();
    if (!Platform.isAndroid) return true;
    if (await checkFullScreenIntentPermission()) return true;
    if (!context.mounted) return false;

    final goSettings = await showOdPermissionDialog(
      context: context,
      title: '锁屏提醒权限',
      message:
          '将跳转到系统设置，请允许「全屏通知」或「全屏 Intent」，以便锁屏时弹出服药提醒。',
      primaryText: _allowLabel,
      secondaryText: _denyLabel,
    );
    if (goSettings == true) {
      await _openSettingsAndAwaitReturn(
        open: openFullScreenIntentSettings,
        permissionGranted: checkFullScreenIntentPermission,
      );
    }
    return await checkFullScreenIntentPermission();
  }

  static Future<void> openBatteryOptimizationSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _androidChannel.invokeMethod<void>('openBatteryOptimizationSettings');
    } on PlatformException {
      await openAppDetailsSettings();
    }
  }

  static Future<bool> checkBatteryOptimizationIgnored() async {
    if (!Platform.isAndroid) return true;
    try {
      final ignored = await _androidChannel.invokeMethod<bool>(
        'isIgnoringBatteryOptimizations',
      );
      if (ignored == true) return true;
    } on PlatformException {
      // fall through
    }
    return (await Permission.ignoreBatteryOptimizations.status).isGranted;
  }

  static Future<bool> requestBatteryOptimizationPermission(
    BuildContext context,
  ) async {
    configure();
    if (!Platform.isAndroid) return true;
    if (await checkBatteryOptimizationIgnored()) return true;

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_batteryDismissKey) == true) return false;

    if (!context.mounted) return false;

    final goSettings = await showOdPermissionDialog(
      context: context,
      title: '后台运行权限',
      message:
          '小米等手机划掉应用后可能不响铃。请在下一页选择「无限制」或允许忽略电池优化；并在自启动管理中允许本应用自启动。',
      primaryText: _allowLabel,
      secondaryText: _denyLabel,
    );
    if (goSettings != true) {
      await prefs.setBool(_batteryDismissKey, true);
      return false;
    }

    await _openSettingsAndAwaitReturn(
      open: openBatteryOptimizationSettings,
      permissionGranted: checkBatteryOptimizationIgnored,
    );
    if (await checkBatteryOptimizationIgnored()) {
      await prefs.remove(_batteryDismissKey);
      return true;
    }
    return false;
  }
}
