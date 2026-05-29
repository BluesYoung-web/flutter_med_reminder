import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

Future<int?> showOdIntervalDialog({
  required String targetName,
  int initialMinutes = 30,
}) async {
  var minutes = initialMinutes;

  return SmartDialog.show<int>(
    clickMaskDismiss: false,
    backType: SmartBackType.block,
    builder: (context) => StatefulBuilder(
      builder: (ctx, setState) {
        final alarmTime = DateTime.now().add(Duration(minutes: minutes));
        final timeStr =
            '${alarmTime.hour.toString().padLeft(2, '0')}:${alarmTime.minute.toString().padLeft(2, '0')}';

        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '间隔服用时间',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: context.color.general.content,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '设置服用「$targetName」的间隔时间',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: OdFontSize.caption, color: context.color.muted),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _IntervalBtn(
                      label: '−',
                      onTap: () => setState(() => minutes = (minutes - 5).clamp(5, 180)),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '$minutes',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: context.color.general.content,
                        ),
                      ),
                    ),
                    _IntervalBtn(
                      label: '+',
                      onTap: () => setState(() => minutes = (minutes + 5).clamp(5, 180)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('分钟后', style: TextStyle(fontSize: OdFontSize.caption, color: context.color.muted)),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.color.info.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '⏰ 将在 $timeStr 提醒服用$targetName',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: OdFontSize.caption, color: context.color.info),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => SmartDialog.dismiss<int>(result: minutes),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.color.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      '确认设置',
                      style: TextStyle(fontSize: OdFontSize.body, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _IntervalBtn extends StatelessWidget {
  const _IntervalBtn({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: context.color.border, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: context.color.general.content,
          ),
        ),
      ),
    );
  }
}
