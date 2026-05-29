import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

enum OdCelebrationType { group, day }

Future<void> showOdCelebrationDialog({
  required OdCelebrationType type,
  String? groupName,
  String? nextGroupName,
}) {
  final isDay = type == OdCelebrationType.day;
  final dayMessage = '太棒了！您今天的所有药品都已按时服用完毕。\n坚持就是健康，继续保持！';

  return SmartDialog.show<void>(
    clickMaskDismiss: false,
    backType: SmartBackType.block,
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(isDay ? '🎉' : '🏆', style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            Text(
              isDay ? '今日服药全部完成！' : '$groupName已完成！',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: OdFontSize.title,
                fontWeight: FontWeight.w700,
                color: context.color.general.content,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isDay
                  ? dayMessage
                  : (nextGroupName != null
                      ? '干得漂亮！接下来记得按时服用$nextGroupName的药品哦。'
                      : '做得好！请稍作休息。'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: OdFontSize.body,
                color: context.color.muted,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => SmartDialog.dismiss<void>(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.color.success,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(OdRadius.button),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  isDay ? '好的，我知道了' : '好的',
                  style: const TextStyle(fontSize: OdFontSize.body, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
