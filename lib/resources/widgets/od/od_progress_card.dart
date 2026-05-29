import 'package:flutter/material.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

class OdProgressCard extends StatelessWidget {
  const OdProgressCard({
    super.key,
    required this.taken,
    required this.total,
  });

  final int taken;
  final int total;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : taken / total;

    return Container(
      margin: const EdgeInsets.fromLTRB(OdSpacing.page, 16, OdSpacing.page, 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.color.success,
            context.color.success.withValues(alpha: 0.85),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(OdRadius.progressCard),
        boxShadow: [
          BoxShadow(
            color: context.color.success.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '今日服药进度',
            style: TextStyle(
              fontSize: OdFontSize.caption,
              color: Colors.white70,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            total == 0 ? '0/0' : '$taken/$total',
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
