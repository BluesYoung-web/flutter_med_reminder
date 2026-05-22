import 'dart:io';
import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/home_controller.dart';
import '/app/models/medicine.dart';
import '/app/models/schedule_group.dart';
import '/app/services/database_service.dart';
import '/bootstrap/extensions.dart';
import '/resources/pages/add_medicine_page.dart';
import '/resources/pages/medicine_list_page.dart';

class HomePage extends NyStatefulWidget<HomeController> {
  static RouteView path = ("/home", (_) => HomePage());

  HomePage({super.key}) : super(child: () => _HomePageState());
}

class _HomePageState extends NyPage<HomePage> {
  @override
  bool get stateManaged => true;

  @override
  get init => () async {
    await widget.controller.loadTodaySchedules();
    await widget.controller.setAlarmsForPendingGroups();
  };

  @override
  Widget view(BuildContext context) {
    final groups = widget.controller.todayGroups;
    final progress = widget.controller.progress;
    final completed = widget.controller.completedCount;
    final total = widget.controller.totalGroupCount;

    return Scaffold(
      backgroundColor: context.color.general.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _buildHeader(context, completed, total, progress),
            ),
            if (groups.isEmpty)
              SliverFillRemaining(
                child: _buildEmptyState(context),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final group = groups[index];
                    final isFirstPending = _isFirstPendingGroup(group, groups);
                    return _buildGroupCard(
                      context,
                      group,
                      isActive: isFirstPending,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  bool _isFirstPendingGroup(ScheduleGroup group, List<ScheduleGroup> groups) {
    for (final g in groups) {
      if (g.isAnyPending) return g.groupNumber == group.groupNumber;
    }
    return false;
  }

  Widget _buildHeader(
    BuildContext context,
    int completed,
    int total,
    double progress,
  ) {
    final dateStr =
        '${DateTime.now().month}月${DateTime.now().day}日 ${_weekdayName(DateTime.now().weekday)}';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(dateStr).bodyMedium(
            color: context.color.general.content.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 4),
          Text('今日服药').displaySmall(
            color: context.color.general.content,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.color.general.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: context.color.general.content.withValues(alpha: 0.06),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('完成进度').bodyMedium(
                      color: context.color.general.content.withValues(alpha: 0.6),
                    ),
                    Text('$completed / $total 组')
                        .titleMedium(color: context.color.general.primaryAccent),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : progress,
                    minHeight: 8,
                    backgroundColor: context.color.general.primaryAccent
                        .withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation(
                      context.color.general.primaryAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _weekdayName(int weekday) {
    const names = ['', '周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return names[weekday];
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medication_outlined,
            size: 64,
            color: context.color.general.primaryAccent.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            '今天还没有药品安排',
            style: TextStyle(
              fontSize: 18,
              color: context.color.general.content.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '去药品列表添加药品吧',
            style: TextStyle(
              fontSize: 14,
              color: context.color.general.content.withValues(alpha: 0.3),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => routeTo(MedicineListPage.path),
            icon: const Icon(Icons.arrow_forward),
            label: const Text('去添加药品'),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.color.general.primaryAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupCard(
    BuildContext context,
    ScheduleGroup group, {
    required bool isActive,
  }) {
    final isTaken = group.isAllTaken;
    final timeParts = group.scheduledTime.split(':');
    final hour = int.parse(timeParts[0]);
    final minute = timeParts[1];
    final displayTime = '$hour:$minute';
    final period = hour < 12 ? '上午' : (hour < 18 ? '下午' : '晚上');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isTaken
            ? context.color.general.surface
            : isActive
                ? context.color.general.primaryAccent.withValues(alpha: 0.06)
                : context.color.general.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive
              ? context.color.general.primaryAccent.withValues(alpha: 0.3)
              : context.color.general.content.withValues(alpha: 0.06),
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isTaken
                        ? Colors.green.withValues(alpha: 0.1)
                        : isActive
                            ? context.color.general.primaryAccent
                                .withValues(alpha: 0.15)
                            : context.color.general.content
                                .withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$period $displayTime',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isTaken
                          ? Colors.green
                          : isActive
                              ? context.color.general.primaryAccent
                              : context.color.general.content
                                  .withValues(alpha: 0.4),
                    ),
                  ),
                ),
                const Spacer(),
                if (isTaken)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle,
                            size: 14, color: Colors.green.shade600),
                        const SizedBox(width: 4),
                        Text(
                          '已服用',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (!isActive)
                  Icon(
                    Icons.lock_outline,
                    size: 18,
                    color: context.color.general.content.withValues(alpha: 0.3),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ...group.medicines.asMap().entries.map((entry) {
            final medicine = entry.value;
            final schedule = group.schedules.firstWhere(
              (s) => s.medicineId == medicine.id,
            );
            return _buildMedicineItem(
              context,
              medicine,
              schedule.isTaken,
            );
          }),
          if (isActive && !isTaken)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => _confirmTakeGroup(group),
                  icon: const Icon(Icons.check, size: 20),
                  label: const Text(
                    '确认已服用',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.color.general.primaryAccent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMedicineItem(
    BuildContext context,
    Medicine medicine,
    bool isTaken,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isTaken
                  ? Colors.green.withValues(alpha: 0.1)
                  : context.color.general.primaryAccent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: medicine.imagePath != null && medicine.imagePath!.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(medicine.imagePath!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.medication,
                        color: isTaken
                            ? Colors.green
                            : context.color.general.primaryAccent,
                        size: 20,
                      ),
                    ),
                  )
                : Icon(
                    Icons.medication,
                    color: isTaken
                        ? Colors.green
                        : context.color.general.primaryAccent,
                    size: 20,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  medicine.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    decoration: isTaken ? TextDecoration.lineThrough : null,
                    color: isTaken
                        ? context.color.general.content.withValues(alpha: 0.4)
                        : context.color.general.content,
                  ),
                ),
                if (medicine.dosage != null)
                  Text(
                    medicine.dosage!,
                    style: TextStyle(
                      fontSize: 13,
                      color: context.color.general.content.withValues(alpha: 0.5),
                    ),
                  ),
              ],
            ),
          ),
          if (isTaken)
            Icon(Icons.check_circle, color: Colors.green.shade400, size: 22)
          else
            Icon(
              Icons.circle_outlined,
              color: context.color.general.content.withValues(alpha: 0.2),
              size: 22,
            ),
        ],
      ),
    );
  }

  void _confirmTakeGroup(ScheduleGroup group) {
    final medicineNames = group.medicines.map((m) => m.name).join('、');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('确认服用'),
        content: Text('确认已服用 $medicineNames？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await widget.controller.markGroupAsTaken(
                group.groupNumber,
                DatabaseService.todayDateString(),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: context.color.general.primaryAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('确认'),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.color.general.surface,
        border: Border(
          top: BorderSide(
            color: context.color.general.content.withValues(alpha: 0.06),
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                context,
                icon: Icons.home,
                label: '今日',
                isActive: true,
                onTap: () {},
              ),
              _buildNavItem(
                context,
                icon: Icons.medication_outlined,
                label: '药品',
                isActive: false,
                onTap: () => routeTo(MedicineListPage.path),
              ),
              _buildNavItem(
                context,
                icon: Icons.add_circle,
                label: '添加',
                isActive: false,
                onTap: () => routeTo(AddMedicinePage.path),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 24,
              color: isActive
                  ? context.color.general.primaryAccent
                  : context.color.general.content.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isActive
                    ? context.color.general.primaryAccent
                    : context.color.general.content.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
