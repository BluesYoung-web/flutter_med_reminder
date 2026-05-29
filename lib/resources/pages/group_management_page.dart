import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/group_management_controller.dart';
import '/app/models/medicine.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';

class GroupManagementPage extends NyStatefulWidget<GroupManagementController> {
  static RouteView path = ("/groups", (_) => GroupManagementPage());

  GroupManagementPage({super.key}) : super(child: () => _GroupManagementPageState());
}

class _GroupManagementPageState extends NyPage<GroupManagementPage> {
  GroupManagementController get controller => widget.controller;

  @override
  bool get stateManaged => true;

  @override
  get init => () async {
    await controller.loadData();
    setState(() {});
  };

  @override
  Widget view(BuildContext context) {
    final groups = controller.sortedGroups;

    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: const Text('服药组管理').titleLarge(color: context.color.general.content),
        elevation: 0,
      ),
      body: groups.isEmpty
          ? Center(
              child: Text('暂无药品，请先添加药品', style: TextStyle(fontSize: 15, color: context.color.muted)),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: groups.length,
              itemBuilder: (context, index) {
                final entry = groups[index];
                return _buildGroupCard(context, entry.key, entry.value);
              },
            ),
    );
  }

  Widget _buildGroupCard(BuildContext context, int groupNum, List<Medicine> medicines) {
    final time = controller.timeForGroup(groupNum);
    const labels = ['', '一', '二', '三', '四', '五', '六'];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.color.general.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.color.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: context.color.general.primaryAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '第${groupNum <= labels.length - 1 ? labels[groupNum] : groupNum}组',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.color.general.primaryAccent),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _pickTime(context, groupNum),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.color.general.primaryAccent.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: context.color.general.primaryAccent.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.access_time, size: 16, color: context.color.general.primaryAccent),
                      const SizedBox(width: 6),
                      Text(time, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.color.general.primaryAccent)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...medicines.map((m) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: context.color.general.primaryAccent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.medication, size: 18, color: context.color.general.primaryAccent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.color.general.content)),
                      if (m.dosage != null && m.dosage!.isNotEmpty)
                        Text(m.dosage!, style: TextStyle(fontSize: 12, color: context.color.muted)),
                    ],
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Future<void> _pickTime(BuildContext context, int groupNum) async {
    final currentTime = controller.timeForGroup(groupNum);
    final parts = currentTime.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: context.color.general.surface,
              hourMinuteTextColor: context.color.general.content,
              dialTextColor: context.color.general.content,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      await controller.updateGroupTime(groupNum, picked);
      setState(() {});
    }
  }
}
