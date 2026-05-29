import 'dart:async';
import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/home_controller.dart';
import '/app/models/medicine.dart';
import '/app/models/schedule.dart';
import '/app/models/schedule_group.dart';
import '/app/services/home_dose_state_machine.dart';
import '/app/services/home_dose_actions.dart';
import '/app/utils/dose_time.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/pages/add_medicine_page.dart';
import '/resources/pages/history_page.dart';
import '/resources/themes/app_colors.dart';
import '/resources/widgets/od/od_confirm_dialog.dart';
import '/resources/widgets/od/od_group_header.dart';
import '/resources/widgets/od/od_pill_card.dart';
import '/resources/widgets/od/od_progress_card.dart';

class HomePage extends NyStatefulWidget<HomeController> {
  static RouteView path = ("/home", (_) => HomePage());

  HomePage({super.key}) : super(child: () => _HomePageState());
}

class _HomePageState extends NyPage<HomePage> {
  Timer? _alarmRefreshTimer;

  HomeController get controller => widget.controller;

  @override
  bool get stateManaged => true;

  /// refreshPage 默认会 reboot（重跑 init + 闪 loading），首页改为轻量 setState。
  @override
  Future<void> stateUpdated(dynamic data) async {
    if (data is Map && data['action'] == 'refresh-page') {
      if (mounted) setState(() {});
      return;
    }
    await super.stateUpdated(data);
  }

  @override
  get init => () async {
    await controller.loadNickname();
    await controller.loadTodaySchedules();
    await controller.setAlarmsForPendingGroups();
    _startAlarmRefreshTimerIfNeeded();
  };

  void _startAlarmRefreshTimerIfNeeded() {
    if (_alarmRefreshTimer != null) return;
    _alarmRefreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _tickAlarmRefresh(),
    );
  }

  /// 仅在有间隔锁未到期时刷新，用于更新「可服用」时间展示。
  void _tickAlarmRefresh() {
    if (!mounted) return;
    final now = DateTime.now();
    final hasPendingUnlock = controller.todayGroups.any(
      (g) => g.schedules.any(
        (s) => DoseTime.isMinuteLocked(s.intervalUnlockAt, now),
      ),
    );
    if (hasPendingUnlock) setState(() {});
  }

  @override
  void dispose() {
    _alarmRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget view(BuildContext context) {
    final groups = controller.todayGroups;
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: context.color.general.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: context.color.general.primaryAccent,
          onRefresh: () async => controller.reloadData(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context)),
              SliverToBoxAdapter(
                child: OdProgressCard(
                  taken: controller.takenMedicineCount,
                  total: controller.totalMedicineCount,
                ),
              ),
              if (groups.isEmpty)
                SliverFillRemaining(child: _buildEmptyState(context))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  sliver: SliverList.builder(
                    itemCount: groups.length,
                    itemBuilder: (context, index) =>
                        _buildGroupSection(context, groups[index], groups, now),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(OdSpacing.page, 16, OdSpacing.page, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.greeting,
                  style: TextStyle(
                    fontSize: OdFontSize.caption,
                    color: context.color.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '今日用药',
                  style: TextStyle(
                    fontSize: OdFontSize.display,
                    fontWeight: FontWeight.w700,
                    color: context.color.general.content,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          _buildHeaderButton(
            context,
            icon: Icons.bar_chart_rounded,
            onTap: () => routeTo(HistoryPage.path),
          ),
          const SizedBox(width: 8),
          _buildHeaderButton(
            context,
            icon: Icons.add,
            onTap: () => routeTo(AddMedicinePage.path),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderButton(
    BuildContext context, {
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: context.color.general.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.color.border, width: 1.5),
        ),
        child: Icon(icon, size: 18, color: context.color.general.content),
      ),
    );
  }

  Widget _buildGroupSection(
    BuildContext context,
    ScheduleGroup group,
    List<ScheduleGroup> groups,
    DateTime now,
  ) {
    final unlocked = HomeDoseStateMachine.isGroupUnlocked(group, groups);
    final isActive = HomeDoseStateMachine.activeGroupNumber(groups) == group.groupNumber;
    final headerState = group.isAllTaken
        ? OdGroupHeaderState.done
        : isActive
            ? OdGroupHeaderState.current
            : OdGroupHeaderState.locked;

    String? statusText;
    if (group.isAllTaken) {
      statusText = '已完成';
    } else if (!unlocked) {
      statusText = '等待上一组完成';
    } else {
      final taken = group.schedules.where((s) => s.isTaken).length;
      if (taken > 0 && taken < group.schedules.length) {
        statusText = '进行中';
      } else {
        statusText = '待服用';
      }
    }

    final ordered = HomeDoseStateMachine.orderedSchedules(group);
    final draggableCount = ordered
        .where((s) =>
            !s.isTaken &&
            HomeDoseStateMachine.canDrag(s, group, groups, now))
        .length;
    final canReorder = isActive && unlocked && draggableCount >= 2;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OdGroupHeader(
            groupNumber: group.groupNumber,
            state: headerState,
            statusText: statusText,
          ),
          if (canReorder)
            _buildReorderablePills(
              context,
              group,
              groups,
              now,
              ordered,
              showDragHandles: true,
            )
          else
            ...ordered.asMap().entries.map((entry) {
              final schedule = entry.value;
              final medicine = controller.medicineForSchedule(schedule, group);
              if (medicine == null) return const SizedBox.shrink();
              return _buildPillCard(
                context,
                group,
                groups,
                medicine,
                schedule,
                now,
                entry.key,
                showDragHandle: false,
              );
            }),
        ],
      ),
    );
  }

  Widget _buildReorderablePills(
    BuildContext context,
    ScheduleGroup group,
    List<ScheduleGroup> groups,
    DateTime now,
    List<Schedule> ordered, {
    required bool showDragHandles,
  }) {
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: ordered.length,
      onReorder: (oldIndex, newIndex) {
        controller.reorderActiveGroup(group.groupNumber, oldIndex, newIndex);
      },
      itemBuilder: (context, index) {
        final schedule = ordered[index];
        final medicine = controller.medicineForSchedule(schedule, group);
        if (medicine == null) {
          return SizedBox(key: ValueKey('empty-$index'));
        }
        final canDrag = showDragHandles &&
            HomeDoseStateMachine.canDrag(schedule, group, groups, now);
        final card = _buildPillCard(
          context,
          group,
          groups,
          medicine,
          schedule,
          now,
          index,
          showDragHandle: canDrag,
        );
        return ReorderableDragStartListener(
          key: ValueKey('pill-${schedule.id}'),
          enabled: canDrag,
          index: index,
          child: card,
        );
      },
    );
  }

  Widget _buildPillCard(
    BuildContext context,
    ScheduleGroup group,
    List<ScheduleGroup> groups,
    Medicine medicine,
    Schedule schedule,
    DateTime now,
    int tintIndex, {
    required bool showDragHandle,
  }) {
    final state = HomeDoseStateMachine.pillState(schedule, group, groups, now);
    final canReset = state == PillInteractState.taken &&
        HomeDoseStateMachine.canResetTaken(schedule, group, groups);

    return OdPillCard(
      medicine: medicine,
      state: state,
      iconTintIndex: tintIndex,
      showDragHandle: showDragHandle,
      takenTimeLabel: state == PillInteractState.taken
          ? HomeDoseStateMachine.takenTimeLabel(schedule)
          : null,
      alarmLabel: state == PillInteractState.alarmLocked
          ? HomeDoseStateMachine.alarmUnlockLabel(schedule)
          : null,
      onConfirm: () => _handlePillConfirm(context, schedule, group, state),
      onReset: canReset
          ? () => _handlePillReset(context, medicine, schedule)
          : null,
    );
  }

  Future<void> _handlePillConfirm(
    BuildContext context,
    Schedule schedule,
    ScheduleGroup group,
    PillInteractState state,
  ) async {
    if (state == PillInteractState.alarmLocked) {
      final alarmLabel = HomeDoseStateMachine.alarmUnlockLabel(schedule);
      final time = alarmLabel.replaceAll('⏰ ', '').replaceAll(' 可服用', '');
      final medicine = controller.medicineForSchedule(schedule, group);
      final confirmed = await showOdConfirmDialog(
        title: '时间未到',
        content:
            '「${medicine?.name ?? '药品'}」的设定服用时间为 $time，\n距离间隔时间还未到，确认继续服药？',
        confirmLabel: '确认服药',
      );
      if (confirmed != true || !mounted) return;
      final result = await controller.markMedicineAsTaken(schedule.id!, forceEarly: true);
      if (!mounted) return;
      await _handleTakeResult(context, result, group.groupNumber);
      return;
    }

    final medicine = controller.medicineForSchedule(schedule, group);
    final confirmed = await showOdConfirmDialog(
      title: '确认服用',
      content: '确认已服用「${medicine?.name ?? '药品'}」？',
      confirmLabel: '确认',
    );
    if (confirmed != true || !mounted) return;

    final result = await controller.markMedicineAsTaken(schedule.id!);
    if (!mounted) return;
    await _handleTakeResult(context, result, group.groupNumber);
  }

  Future<void> _handleTakeResult(
    BuildContext context,
    TakeMedicineResult result,
    int groupNumber,
  ) async {
    await HomeDoseActions.presentTakeResult(
      controller,
      result,
      groupNumber,
    );
  }

  Future<void> _handlePillReset(
    BuildContext context,
    Medicine medicine,
    Schedule schedule,
  ) async {
    final confirmed = await showOdConfirmDialog(
      title: '重置服用状态？',
      content: '确定要将「${medicine.name}」标记为未服用吗？',
      confirmLabel: '确认重置',
      destructive: true,
    );
    if (confirmed == true) {
      await controller.resetMedicineTaken(schedule.id!);
    }
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('💊', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 20),
          Text(
            '暂无药品',
            style: TextStyle(
              fontSize: OdFontSize.title,
              fontWeight: FontWeight.w700,
              color: context.color.general.content,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '点击按钮添加您的第一个药品',
            style: TextStyle(fontSize: OdFontSize.body, color: context.color.muted),
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: () => routeTo(AddMedicinePage.path),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.color.success,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              elevation: 0,
            ),
            child: const Text('添加药品', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
