import 'package:flutter/material.dart';
import 'package:smart_permission/smart_permission.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

/// 权限说明弹窗（使用页面 [context]，确保「去授权」后能继续调起系统权限或设置页）。
Future<bool?> showOdPermissionDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String primaryText,
  required String secondaryText,
  bool settingsAction = false,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (dialogContext) => OdPermissionDialog(
      title: title,
      message: message,
      primaryText: primaryText,
      secondaryText: secondaryText,
      settingsAction: settingsAction,
    ),
  );
}

Future<bool?> odPermissionDialogBuilder(
  BuildContext context, {
  required PermissionDialogStyle style,
  required String title,
  required String message,
  required String primaryText,
  required String secondaryText,
}) {
  final settingsAction =
      primaryText.contains('设置') || primaryText == 'Open Settings';
  return showOdPermissionDialog(
    context: context,
    title: title,
    message: message,
    primaryText: primaryText,
    secondaryText: secondaryText,
    settingsAction: settingsAction,
  );
}

class OdPermissionDialog extends StatelessWidget {
  const OdPermissionDialog({
    super.key,
    required this.title,
    required this.message,
    required this.primaryText,
    required this.secondaryText,
    this.settingsAction = false,
  });

  final String title;
  final String message;
  final String primaryText;
  final String secondaryText;
  final bool settingsAction;

  @override
  Widget build(BuildContext context) {
    final visual = _OdPermissionVisual.forTitle(title);
    final accent = visual.accent(context);
    final primaryBg =
        settingsAction ? context.color.info : context.color.success;

    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: context.color.general.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  visual.icon,
                  size: 34,
                  color: accent,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: OdFontSize.title,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: context.color.general.content,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: OdFontSize.body,
                  height: 1.6,
                  color: context.color.muted,
                ),
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () =>
                          Navigator.of(context, rootNavigator: true).pop(false),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(OdRadius.button),
                        ),
                      ),
                      child: Text(
                        secondaryText,
                        style: TextStyle(
                          fontSize: OdFontSize.body,
                          fontWeight: FontWeight.w600,
                          color: context.color.muted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.of(context, rootNavigator: true).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBg,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(OdRadius.button),
                        ),
                      ),
                      child: Text(
                        primaryText,
                        style: const TextStyle(
                          fontSize: OdFontSize.body,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OdPermissionVisual {
  const _OdPermissionVisual(this.icon, this._lightAccent, this._darkAccent);

  final IconData icon;
  final Color _lightAccent;
  final Color _darkAccent;

  Color accent(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? _darkAccent
          : _lightAccent;

  static const _OdPermissionVisual _fallback = _OdPermissionVisual(
    Icons.verified_user_outlined,
    Color(0xFF0891B2),
    Color(0xFF22D3EE),
  );

  static _OdPermissionVisual forTitle(String title) {
    return switch (title) {
      '通知权限' => const _OdPermissionVisual(
          Icons.notifications_active_outlined,
          Color(0xFF0891B2),
          Color(0xFF22D3EE),
        ),
      '精确闹钟权限' => const _OdPermissionVisual(
          Icons.alarm_rounded,
          Color(0xFF059669),
          Color(0xFF34D399),
        ),
      '锁屏提醒权限' => const _OdPermissionVisual(
          Icons.phonelink_lock_outlined,
          Color(0xFF0891B2),
          Color(0xFF38BDF8),
        ),
      '相机权限' => const _OdPermissionVisual(
          Icons.photo_camera_outlined,
          Color(0xFF0891B2),
          Color(0xFF22D3EE),
        ),
      '相册权限' => const _OdPermissionVisual(
          Icons.photo_library_outlined,
          Color(0xFF0891B2),
          Color(0xFF22D3EE),
        ),
      _ => _fallback,
    };
  }
}
