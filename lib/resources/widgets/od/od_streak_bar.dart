import 'package:flutter/material.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

class OdStreakBar extends StatelessWidget {
  const OdStreakBar({
    super.key,
    required this.streakDays,
    this.subtitle,
  });

  final int streakDays;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.color.success.withValues(alpha: 0.15),
            context.color.success.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(OdRadius.button),
        border: Border.all(color: context.color.success.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Text('🔥', style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '连续服药 $streakDays 天',
                  style: TextStyle(
                    fontSize: OdFontSize.body,
                    fontWeight: FontWeight.w600,
                    color: context.color.general.content,
                  ),
                ),
                if (subtitle != null)
                  Text(subtitle!, style: TextStyle(fontSize: OdFontSize.small, color: context.color.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
