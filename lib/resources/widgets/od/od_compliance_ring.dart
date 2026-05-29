import 'package:flutter/material.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

class OdComplianceRing extends StatelessWidget {
  const OdComplianceRing({
    super.key,
    required this.rate,
    this.size = 100,
    this.label = '依从率',
  });

  final double rate;
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) {
    final pct = (rate * 100).round();
    final ringColor = rate >= 0.8 ? context.color.success : context.color.general.primaryAccent;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: rate,
              strokeWidth: 10,
              backgroundColor: ringColor.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(ringColor),
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$pct%',
                style: TextStyle(
                  fontSize: OdFontSize.title,
                  fontWeight: FontWeight.w700,
                  color: context.color.general.content,
                ),
              ),
              Text(label, style: TextStyle(fontSize: OdFontSize.small, color: context.color.muted)),
            ],
          ),
        ],
      ),
    );
  }
}
