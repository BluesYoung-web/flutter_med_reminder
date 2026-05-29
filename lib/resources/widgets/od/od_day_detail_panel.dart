import 'package:flutter/material.dart';
import '/app/controllers/history_controller.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';

class OdDayDetailPanel extends StatelessWidget {
  const OdDayDetailPanel({
    super.key,
    required this.selectedDay,
    required this.records,
  });

  final DateTime selectedDay;
  final List<DayRecord> records;

  @override
  Widget build(BuildContext context) {
    final title = '${selectedDay.month}月${selectedDay.day}日 · 服药记录';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, color: context.color.border),
        const SizedBox(height: 16),
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: context.color.muted,
          ),
        ),
        const SizedBox(height: 12),
        if (records.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                '当日暂无服药记录',
                style: TextStyle(fontSize: 14, color: context.color.muted),
              ),
            ),
          )
        else
          _TimelineList(records: records),
      ],
    );
  }
}

class _TimelineList extends StatelessWidget {
  const _TimelineList({required this.records});

  final List<DayRecord> records;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 7,
          top: 8,
          bottom: 8,
          child: Container(
            width: 2,
            decoration: BoxDecoration(
              color: context.color.border,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
        Column(
          children: records.map((r) => _TimelineItem(record: r)).toList(),
        ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({required this.record});

  final DayRecord record;

  @override
  Widget build(BuildContext context) {
    final dotColor = _dotColor(context, record.status);
    final badge = _badge(context, record.status);

    return Padding(
      padding: const EdgeInsets.only(left: 20, bottom: 16),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -16,
            top: 18,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
                border: Border.all(color: context.color.general.surface, width: 3),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: context.color.general.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.color.border, width: 1.5),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _iconBg(context, record.status),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.medication_outlined,
                    size: 20,
                    color: _iconColor(context, record.status),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.medicineName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: context.color.general.content,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        record.metaLine,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.color.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                badge,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _dotColor(BuildContext context, DayRecordStatus status) {
    switch (status) {
      case DayRecordStatus.taken:
        return context.color.success;
      case DayRecordStatus.missed:
        return context.color.danger;
      case DayRecordStatus.pending:
        return context.color.border;
    }
  }

  Color _iconBg(BuildContext context, DayRecordStatus status) {
    switch (status) {
      case DayRecordStatus.taken:
        return context.color.success.withValues(alpha: 0.12);
      case DayRecordStatus.missed:
        return context.color.danger.withValues(alpha: 0.12);
      case DayRecordStatus.pending:
        return context.color.border.withValues(alpha: 0.35);
    }
  }

  Color _iconColor(BuildContext context, DayRecordStatus status) {
    switch (status) {
      case DayRecordStatus.taken:
        return context.color.success;
      case DayRecordStatus.missed:
        return context.color.danger;
      case DayRecordStatus.pending:
        return context.color.muted;
    }
  }

  Widget _badge(BuildContext context, DayRecordStatus status) {
    late final String label;
    late final Color bg;
    late final Color fg;

    switch (status) {
      case DayRecordStatus.taken:
        label = '已服用';
        bg = context.color.success.withValues(alpha: 0.12);
        fg = context.color.success;
      case DayRecordStatus.missed:
        label = '漏服';
        bg = context.color.danger.withValues(alpha: 0.12);
        fg = context.color.danger;
      case DayRecordStatus.pending:
        label = '待服用';
        bg = context.color.general.background;
        fg = context.color.muted;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
