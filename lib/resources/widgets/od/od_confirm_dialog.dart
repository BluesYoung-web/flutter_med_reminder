import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

Future<bool?> showOdConfirmDialog({
  required String title,
  required String content,
  String cancelLabel = '取消',
  required String confirmLabel,
  bool destructive = false,
}) {
  return SmartDialog.show<bool>(
    clickMaskDismiss: false,
    backType: SmartBackType.block,
    builder: (_) => OdConfirmDialog(
      title: title,
      content: content,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      destructive: destructive,
    ),
  );
}

class OdConfirmDialog extends StatelessWidget {
  const OdConfirmDialog({
    super.key,
    required this.title,
    required this.content,
    this.cancelLabel = '取消',
    required this.confirmLabel,
    this.destructive = false,
  });

  final String title;
  final String content;
  final String cancelLabel;
  final String confirmLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: OdFontSize.title,
                fontWeight: FontWeight.w700,
                color: context.color.general.content,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              content,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: OdFontSize.body,
                color: context.color.muted,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => SmartDialog.dismiss<bool>(result: false),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(OdRadius.button),
                      ),
                    ),
                    child: Text(
                      cancelLabel,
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
                    onPressed: () => SmartDialog.dismiss<bool>(result: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          destructive ? context.color.danger : context.color.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(OdRadius.button),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      confirmLabel,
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
    );
  }
}
