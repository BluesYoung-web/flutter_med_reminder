import 'dart:io';
import 'package:flutter/material.dart';
import '/app/models/medicine.dart';
import '/app/services/home_dose_state_machine.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

class OdPillCard extends StatelessWidget {
  const OdPillCard({
    super.key,
    required this.medicine,
    required this.state,
    this.takenTimeLabel,
    this.alarmLabel,
    this.showDragHandle = false,
    this.onConfirm,
    this.onReset,
    this.iconTintIndex = 0,
  });

  final Medicine medicine;
  final PillInteractState state;
  final String? takenTimeLabel;
  final String? alarmLabel;
  final bool showDragHandle;
  final VoidCallback? onConfirm;
  final VoidCallback? onReset;
  final int iconTintIndex;

  @override
  Widget build(BuildContext context) {
    final isTaken = state == PillInteractState.taken;
    final isGroupLocked = state == PillInteractState.groupLocked;
    final isAlarmLocked = state == PillInteractState.alarmLocked;
    final isAvailable = state == PillInteractState.available;

    Color borderColor = context.color.border;
    Color bg = context.color.general.surface;
    double opacity = 1;

    if (isTaken) {
      borderColor = context.color.success;
      bg = context.color.success.withValues(alpha: 0.06);
    } else if (isGroupLocked) {
      opacity = 0.45;
    } else if (isAlarmLocked) {
      opacity = 0.75;
    }

    return Opacity(
      opacity: opacity,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(OdRadius.pillCard),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          children: [
            if (showDragHandle) ...[
              _DragHandle(color: context.color.general.content.withValues(alpha: 0.3)),
              const SizedBox(width: 8),
            ],
            _PillIcon(medicine: medicine, tintIndex: iconTintIndex, isTaken: isTaken),
            const SizedBox(width: 14),
            Expanded(
              child: GestureDetector(
                onTap: isTaken && onReset != null ? onReset : null,
                behavior: HitTestBehavior.opaque,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicine.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: isTaken
                            ? context.color.general.content.withValues(alpha: 0.6)
                            : context.color.general.content,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (medicine.dosage != null && medicine.dosage!.isNotEmpty)
                      Text(
                        medicine.dosage!,
                        style: TextStyle(fontSize: OdFontSize.caption, color: context.color.muted),
                      ),
                    if (alarmLabel != null && alarmLabel!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: context.color.info.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(alarmLabel!, style: TextStyle(fontSize: OdFontSize.small, color: context.color.info)),
                        ),
                      ),
                    if (takenTimeLabel != null && takenTimeLabel!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: context.color.success.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(takenTimeLabel!, style: TextStyle(fontSize: OdFontSize.small, color: context.color.success)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            _ConfirmButton(
              state: state,
              onTap: isTaken
                  ? onReset
                  : (isAvailable || isAlarmLocked)
                      ? onConfirm
                      : null,
              resetDisabled: isTaken && onReset == null,
            ),
          ],
        ),
      ),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 48,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (_) => Container(
          width: 18,
          height: 2,
          margin: const EdgeInsets.symmetric(vertical: 1.5),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(1)),
        )),
      ),
    );
  }
}

class _PillIcon extends StatelessWidget {
  const _PillIcon({required this.medicine, required this.tintIndex, required this.isTaken});
  final Medicine medicine;
  final int tintIndex;
  final bool isTaken;

  static const _tints = [
    Color(0xFF10B981),
    Color(0xFF0EA5E9),
    Color(0xFFF59E0B),
  ];

  @override
  Widget build(BuildContext context) {
    final tint = _tints[tintIndex % _tints.length];
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: medicine.imagePath != null && medicine.imagePath!.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(File(medicine.imagePath!), fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(Icons.medication_outlined, color: tint, size: 22)),
            )
          : Icon(Icons.medication_outlined, color: isTaken ? context.color.success : tint, size: 22),
    );
  }
}

class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({
    required this.state,
    this.onTap,
    this.resetDisabled = false,
  });
  final PillInteractState state;
  final VoidCallback? onTap;
  final bool resetDisabled;

  @override
  Widget build(BuildContext context) {
    final isTaken = state == PillInteractState.taken;
    final isAvailable = state == PillInteractState.available;
    final isAlarm = state == PillInteractState.alarmLocked;

    Color border;
    Color bg;
    Color fg;
    if (isTaken) {
      if (resetDisabled) {
        border = context.color.success.withValues(alpha: 0.45);
        bg = context.color.success.withValues(alpha: 0.35);
        fg = Colors.white.withValues(alpha: 0.85);
      } else {
        border = context.color.success;
        bg = context.color.success;
        fg = Colors.white;
      }
    } else if (isAvailable) {
      border = context.color.success;
      bg = context.color.general.surface;
      fg = context.color.success;
    } else if (isAlarm) {
      border = context.color.warning;
      bg = context.color.warning.withValues(alpha: 0.08);
      fg = context.color.warning;
    } else {
      border = context.color.border;
      bg = context.color.general.background;
      fg = context.color.border;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bg,
          border: Border.all(color: border, width: 2),
        ),
        alignment: Alignment.center,
        child: Icon(Icons.check, size: 22, color: fg),
      ),
    );
  }
}
