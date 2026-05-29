import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:fl_chart/fl_chart.dart';
import '/app/controllers/history_controller.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';
import '/resources/widgets/od/od_compliance_ring.dart';
import '/resources/widgets/od/od_day_detail_panel.dart';
import '/resources/widgets/od/od_streak_bar.dart';

class HistoryPage extends NyStatefulWidget<HistoryController> {
  static RouteView path = ("/history", (_) => HistoryPage());

  HistoryPage({super.key}) : super(child: () => _HistoryPageState());
}

class _HistoryPageState extends NyPage<HistoryPage> {
  HistoryController get controller => widget.controller;

  @override
  bool get stateManaged => true;

  @override
  get init => () async {
    await controller.loadAll();
  };

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: const Text('用药记录').titleLarge(
          color: context.color.general.content,
        ),
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await controller.loadAll();
          controller.refreshPage();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _buildComplianceCard(context),
            const SizedBox(height: 16),
            _buildWeekChart(context),
            const SizedBox(height: 16),
            _buildTrendChart(context),
            const SizedBox(height: 16),
            _buildMedicineChart(context),
            const SizedBox(height: 16),
            _buildMonthHeatmap(context),
          ],
        ),
      ),
    );
  }

  // ── 依从率仪表盘 ──

  Widget _buildComplianceCard(BuildContext context) {
    final rate = controller.complianceRate;
    final streak = controller.streakDays;
    final statusLabel = rate >= 0.8 ? '👍 很好' : rate >= 0.5 ? '💪 继续加油' : '⚠️ 需要注意';

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.color.general.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.color.border),
          ),
          child: Row(
            children: [
              OdComplianceRing(rate: rate),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatRow(context, '近30天', '${(rate * 100).round()}%'),
                    const SizedBox(height: 12),
                    _buildStatRow(context, '状态', statusLabel),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (streak > 0) ...[
          const SizedBox(height: 12),
          OdStreakBar(streakDays: streak, subtitle: '坚持就是胜利'),
        ],
      ],
    );
  }

  Widget _buildStatRow(BuildContext context, String label, String value) {
    return Row(
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: context.color.muted)),
        const Spacer(),
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.color.general.content)),
      ],
    );
  }

  // ── 周柱状图 ──

  Widget _buildWeekChart(BuildContext context) {
    final stats = controller.weekStats;
    if (stats.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.color.general.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.color.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '最近7天',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: context.color.general.content,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 1.0,
                minY: 0,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final stat = stats[group.x];
                      return BarTooltipItem(
                        '${stat.taken}/${stat.total}',
                        TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx >= 0 && idx < stats.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              controller.weekdayLabel(stats[idx].date.weekday),
                              style: TextStyle(
                                fontSize: 12,
                                color: context.color.muted,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                      reservedSize: 30,
                    ),
                  ),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                barGroups: List.generate(stats.length, (i) {
                  final stat = stats[i];
                  final rate = stat.rate;
                  final color = stat.hasData
                      ? (rate >= 0.8 ? context.color.success : rate >= 0.5 ? context.color.warning : context.color.danger)
                      : context.color.border;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: stat.hasData ? rate : 0.05,
                        color: color,
                        width: 20,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 月趋势折线图 ──

  Widget _buildTrendChart(BuildContext context) {
    final stats = controller.trendStats;
    if (stats.isEmpty) return const SizedBox.shrink();

    final spots = <FlSpot>[];
    for (int i = 0; i < stats.length; i++) {
      final stat = stats[i];
      if (stat.hasData) {
        spots.add(FlSpot(i.toDouble(), stat.rate * 100));
      }
    }

    if (spots.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.color.general.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.color.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '月趋势',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: context.color.general.content,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: 100,
                clipData: const FlClipData.all(),
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final idx = spot.x.toInt();
                        if (idx < 0 || idx >= stats.length) return null;
                        final stat = stats[idx];
                        final dateStr = '${stat.date.month}/${stat.date.day}';
                        return LineTooltipItem(
                          '$dateStr\n${spot.y.round()}%',
                          TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 5,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= stats.length) {
                          return const SizedBox.shrink();
                        }
                        final stat = stats[idx];
                        // Show every 5 days
                        if (idx % 5 != 0) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '${stat.date.month}/${stat.date.day}',
                            style: TextStyle(
                              fontSize: 11,
                              color: context.color.muted,
                            ),
                          ),
                        );
                      },
                      reservedSize: 28,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 25,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${value.toInt()}%',
                          style: TextStyle(
                            fontSize: 10,
                            color: context.color.muted,
                          ),
                        );
                      },
                      reservedSize: 36,
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: context.color.border.withValues(alpha: 0.3),
                      strokeWidth: 1,
                    );
                  },
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: context.color.general.primaryAccent,
                    barWidth: 2.5,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 3,
                          color: context.color.general.primaryAccent,
                          strokeWidth: 1.5,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          context.color.general.primaryAccent.withValues(alpha: 0.25),
                          context.color.general.primaryAccent.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 各药品服药率对比 ──

  Widget _buildMedicineChart(BuildContext context) {
    final medicines = controller.medicineCompliance;
    if (medicines.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.color.general.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.color.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '各药品服药率',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: context.color.general.content,
              ),
            ),
            const SizedBox(height: 32),
            Center(
              child: Text(
                '暂无药品数据',
                style: TextStyle(fontSize: 14, color: context.color.muted),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      );
    }

    final topMeds = medicines.take(8).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.color.general.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.color.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '各药品服药率',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: context.color.general.content,
            ),
          ),
          const SizedBox(height: 16),
          ...topMeds.map((med) {
            final rate = med.rate;
            Color barColor;
            if (rate >= 0.8) {
              barColor = context.color.success;
            } else if (rate >= 0.5) {
              barColor = context.color.warning;
            } else {
              barColor = context.color.danger;
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          med.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: context.color.general.content,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${(rate * 100).round()}%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: barColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: rate,
                      minHeight: 8,
                      backgroundColor: context.color.border.withValues(alpha: 0.3),
                      valueColor: AlwaysStoppedAnimation(barColor),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── 月度热力图 ──

  Widget _buildMonthHeatmap(BuildContext context) {
    final stats = controller.monthStats;
    final selected = controller.selectedMonth;
    final now = DateTime.now();
    final canGoNext = !DateTime(selected.year, selected.month + 1, 1)
        .isAfter(DateTime(now.year, now.month, 1));
    final monthLabel = '${selected.year}年${selected.month}月';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.color.general.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.color.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 月份导航
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () {
                  controller.prevMonth();
                },
                icon: Icon(Icons.chevron_left, color: context.color.muted),
              ),
              Text(
                monthLabel,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.color.general.content,
                ),
              ),
              IconButton(
                onPressed: canGoNext ? () => controller.nextMonth() : null,
                icon: Icon(
                  Icons.chevron_right,
                  color: canGoNext ? context.color.muted : context.color.border,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 星期标题
          Row(
            children: ['一', '二', '三', '四', '五', '六', '日'].map((d) {
              return Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: TextStyle(fontSize: 12, color: context.color.muted),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          // 日历网格
          _buildCalendarGrid(context, stats, selected),
          const SizedBox(height: 12),
          // 图例
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem(context, context.color.border, '无数据'),
              const SizedBox(width: 12),
              _buildLegendItem(context, context.color.danger, '<50%'),
              const SizedBox(width: 12),
              _buildLegendItem(context, context.color.warning, '50-80%'),
              const SizedBox(width: 12),
              _buildLegendItem(context, context.color.success, '>80%'),
            ],
          ),
          OdDayDetailPanel(
            selectedDay: controller.selectedDay,
            records: controller.selectedDayRecords,
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid(BuildContext context, List<DayStats> stats, DateTime month) {
    final firstWeekday = DateTime(month.year, month.month, 1).weekday; // 1=Mon
    final leadingEmpty = firstWeekday - 1;

    final cells = <Widget>[];
    // 前面的空格
    for (int i = 0; i < leadingEmpty; i++) {
      cells.add(const SizedBox.shrink());
    }
    // 每一天
    for (final stat in stats) {
      cells.add(_buildDayCell(context, stat));
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      children: cells,
    );
  }

  Widget _buildDayCell(BuildContext context, DayStats stat) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(stat.date.year, stat.date.month, stat.date.day);
    final isToday = _isSameDay(stat.date, now);
    final isSelected = _isSameDay(stat.date, controller.selectedDay);
    final isFuture = day.isAfter(today);

    Color bg;
    if (!stat.hasData) {
      bg = context.color.border.withValues(alpha: 0.3);
    } else if (stat.rate >= 0.8) {
      bg = context.color.success;
    } else if (stat.rate >= 0.5) {
      bg = context.color.warning;
    } else {
      bg = context.color.danger;
    }

    Border? border;
    if (isSelected) {
      border = Border.all(color: context.color.general.primaryAccent, width: 2.5);
    } else if (isToday) {
      border = Border.all(color: context.color.general.primaryAccent, width: 2);
    }

    return GestureDetector(
      onTap: isFuture ? null : () => controller.selectDay(stat.date),
      child: Opacity(
        opacity: isFuture ? 0.45 : 1,
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
            border: border,
          ),
          alignment: Alignment.center,
          child: Text(
            '${stat.date.day}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: (isToday || isSelected) ? FontWeight.w700 : FontWeight.normal,
              color: stat.hasData ? Colors.white : context.color.muted,
            ),
          ),
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildLegendItem(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: context.color.muted)),
      ],
    );
  }
}
