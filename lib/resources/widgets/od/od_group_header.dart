import 'package:flutter/material.dart';
import '/app/services/home_dose_state_machine.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

enum OdGroupHeaderState { current, done, locked }

class OdGroupHeader extends StatelessWidget {
  const OdGroupHeader({
    super.key,
    required this.groupNumber,
    required this.state,
    this.statusText,
  });

  final int groupNumber;
  final OdGroupHeaderState state;
  final String? statusText;

  @override
  Widget build(BuildContext context) {
    final name = '第${HomeDoseStateMachine.groupLabel(groupNumber)}组';

    Color badgeBg;
    Color badgeFg;
    Widget badgeChild;

    switch (state) {
      case OdGroupHeaderState.done:
        badgeBg = context.color.success.withValues(alpha: 0.12);
        badgeFg = context.color.success;
        badgeChild = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check, size: 14, color: badgeFg),
            const SizedBox(width: 4),
            Text(name, style: TextStyle(fontSize: OdFontSize.body, fontWeight: FontWeight.w600, color: badgeFg)),
          ],
        );
      case OdGroupHeaderState.current:
        badgeBg = context.color.success.withValues(alpha: 0.18);
        badgeFg = context.color.success;
        badgeChild = Text(name, style: TextStyle(fontSize: OdFontSize.body, fontWeight: FontWeight.w600, color: badgeFg));
      case OdGroupHeaderState.locked:
        badgeBg = context.color.border.withValues(alpha: 0.35);
        badgeFg = context.color.muted;
        badgeChild = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock, size: 14, color: badgeFg),
            const SizedBox(width: 4),
            Text(name, style: TextStyle(fontSize: OdFontSize.body, fontWeight: FontWeight.w600, color: badgeFg)),
          ],
        );
    }

    final status = statusText ?? switch (state) {
      OdGroupHeaderState.done => '已完成',
      OdGroupHeaderState.current => '待服用',
      OdGroupHeaderState.locked => '等待上一组完成',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: badgeChild,
          ),
          const Spacer(),
          Text(
            status,
            style: TextStyle(
              fontSize: OdFontSize.small,
              color: state == OdGroupHeaderState.done
                  ? context.color.success
                  : context.color.muted,
            ),
          ),
        ],
      ),
    );
  }
}
