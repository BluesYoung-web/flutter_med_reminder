import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

Future<bool?> showOdMedicineAlarmDialog({
  required String medicineName,
  String? dosage,
}) {
  return SmartDialog.show<bool>(
    clickMaskDismiss: false,
    backType: SmartBackType.block,
    keepSingle: true,
    tag: 'medicine_alarm',
    builder: (_) => OdMedicineAlarmDialog(
      medicineName: medicineName,
      dosage: dosage,
    ),
  );
}

class OdMedicineAlarmDialog extends StatelessWidget {
  const OdMedicineAlarmDialog({
    super.key,
    required this.medicineName,
    this.dosage,
  });

  final String medicineName;
  final String? dosage;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.color.general.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('⏰', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              '服药提醒',
              style: TextStyle(
                fontSize: OdFontSize.title,
                fontWeight: FontWeight.w700,
                color: context.color.general.content,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              medicineName,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: context.color.general.content,
              ),
            ),
            if (dosage != null && dosage!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                dosage!,
                style: TextStyle(fontSize: OdFontSize.body, color: context.color.muted),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              '到了该服药的时间了',
              style: TextStyle(fontSize: OdFontSize.body, color: context.color.muted),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () => SmartDialog.dismiss<bool>(result: true, tag: 'medicine_alarm'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.color.success,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  '已服用',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
