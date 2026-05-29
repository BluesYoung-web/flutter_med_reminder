import 'dart:io';
import 'package:flutter/material.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

class OdProfileCard extends StatelessWidget {
  const OdProfileCard({
    super.key,
    required this.nickname,
    required this.streakDays,
    required this.todayGroupsTaken,
    required this.todayGroupsTotal,
    this.avatarPath,
    required this.onTap,
  });

  final String nickname;
  final int streakDays;
  final int todayGroupsTaken;
  final int todayGroupsTotal;
  final String? avatarPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(OdRadius.card),
        child: Ink(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.color.general.surface,
            borderRadius: BorderRadius.circular(OdRadius.card),
            border: Border.all(color: context.color.border, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: context.color.general.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.color.border, width: 1.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: _buildAvatar(context),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nickname.isNotEmpty ? nickname : '用户',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: context.color.general.content,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '已连续服药 $streakDays 天 · 今日已完成 $todayGroupsTaken/$todayGroupsTotal 组',
                      style: TextStyle(fontSize: OdFontSize.small, color: context.color.muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: context.color.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final path = avatarPath;
    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      return Image.file(File(path), fit: BoxFit.cover);
    }
    return Center(
      child: Text('👤', style: TextStyle(fontSize: 28, color: context.color.muted)),
    );
  }
}
