import 'dart:io';
import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/medicine_controller.dart';
import '/app/models/medicine.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';
import '/resources/pages/add_medicine_page.dart';

class MedicineListPage extends NyStatefulWidget<MedicineController> {
  static RouteView path = ("/medicines", (_) => MedicineListPage());

  MedicineListPage({super.key}) : super(child: () => _MedicineListPageState());
}

class _MedicineListPageState extends NyPage<MedicineListPage> {
  @override
  bool get stateManaged => true;

  @override
  get init => () async {
    await widget.controller.loadMedicines();
  };

  @override
  Widget view(BuildContext context) {
    final medicines = widget.controller.medicines;

    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: Text(
          '药品管理',
          style: TextStyle(
            fontSize: OdFontSize.body + 1,
            fontWeight: FontWeight.w700,
            color: context.color.general.content,
          ),
        ),
        elevation: 0,
        actions: [
          if (medicines.isNotEmpty)
            TextButton.icon(
              onPressed: () => _showReorderHint(context),
              icon: Icon(Icons.unfold_more, size: 18, color: context.color.general.primaryAccent),
              label: Text(
                '排序',
                style: TextStyle(
                  fontSize: OdFontSize.caption,
                  color: context.color.general.primaryAccent,
                ),
              ),
            ),
        ],
      ),
      body: medicines.isEmpty ? _buildEmptyState(context) : _buildList(context, medicines),
      floatingActionButton: FloatingActionButton(
        backgroundColor: context.color.general.primaryAccent,
        onPressed: () => routeTo(AddMedicinePage.path),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: context.color.general.primaryAccent.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.medication_outlined,
              size: 40,
              color: context.color.general.primaryAccent.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: OdSpacing.page),
          Text(
            '还没有添加药品',
            style: TextStyle(
              fontSize: OdFontSize.body + 1,
              fontWeight: FontWeight.w600,
              color: context.color.general.content.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: OdSpacing.section - 4),
          Text(
            '点击右下角按钮添加',
            style: TextStyle(fontSize: OdFontSize.caption, color: context.color.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, List<Medicine> medicines) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(OdSpacing.page, 8, OdSpacing.page, 80),
      itemCount: medicines.length,
      onReorder: (oldIndex, newIndex) {
        if (newIndex > oldIndex) newIndex--;
        final reordered = List<Medicine>.from(medicines);
        final item = reordered.removeAt(oldIndex);
        reordered.insert(newIndex, item);
        widget.controller.reorderMedicines(reordered);
      },
      itemBuilder: (context, index) {
        final medicine = medicines[index];
        return Dismissible(
          key: ValueKey(medicine.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            margin: const EdgeInsets.only(bottom: OdSpacing.section),
            padding: const EdgeInsets.only(right: OdSpacing.page),
            decoration: BoxDecoration(
              color: context.color.danger,
              borderRadius: BorderRadius.circular(OdRadius.card),
            ),
            child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
          ),
          confirmDismiss: (direction) => _confirmDelete(context, medicine),
          onDismissed: (_) {
            widget.controller.deleteMedicine(medicine.id!);
          },
          child: _MedicineCard(
            medicine: medicine,
            index: index,
            onTap: () => routeTo(AddMedicinePage.path, data: medicine),
            onLongPress: () => _showMedicineMenu(context, medicine),
          ),
        );
      },
    );
  }

  Future<bool?> _confirmDelete(BuildContext context, Medicine medicine) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(OdRadius.card)),
        title: const Text('确认删除'),
        content: Text('确定要删除「${medicine.name}」吗？\n相关的服药记录也会被删除。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.color.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(OdRadius.button)),
            ),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  void _showMedicineMenu(BuildContext context, Medicine medicine) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.color.general.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(OdRadius.card)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.edit_outlined, color: context.color.general.primaryAccent),
              title: const Text('编辑'),
              onTap: () {
                Navigator.pop(ctx);
                routeTo(AddMedicinePage.path, data: medicine);
              },
            ),
            ListTile(
              leading: Icon(Icons.star_outline, color: context.color.general.primaryAccent),
              title: const Text('设为优先'),
              onTap: () async {
                Navigator.pop(ctx);
                await widget.controller.setAsPriority(medicine.id!);
                showToastSuccess(description: '已设为优先');
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: context.color.danger),
              title: Text('删除', style: TextStyle(color: context.color.danger)),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await _confirmDelete(context, medicine);
                if (ok == true) {
                  await widget.controller.deleteMedicine(medicine.id!);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showReorderHint(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.color.general.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(OdRadius.card)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(OdSpacing.page + 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.unfold_more, size: 40, color: context.color.general.primaryAccent),
              const SizedBox(height: OdSpacing.card),
              Text(
                '拖拽排序',
                style: TextStyle(
                  fontSize: OdFontSize.body + 1,
                  fontWeight: FontWeight.w600,
                  color: context.color.general.content,
                ),
              ),
              const SizedBox(height: OdSpacing.section - 4),
              Text(
                '长按药品卡片并拖动即可调整顺序',
                style: TextStyle(fontSize: OdFontSize.caption, color: context.color.muted),
              ),
              const SizedBox(height: OdSpacing.section - 4),
              Text(
                '左滑可以删除药品',
                style: TextStyle(fontSize: OdFontSize.caption, color: context.color.muted),
              ),
              const SizedBox(height: OdSpacing.page + 4),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.color.general.primaryAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(OdRadius.button)),
                  ),
                  child: const Text('知道了'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  final Medicine medicine;
  final int index;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _MedicineCard({
    required this.medicine,
    required this.index,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: OdSpacing.section),
      decoration: BoxDecoration(
        color: context.color.general.surface,
        borderRadius: BorderRadius.circular(OdRadius.card),
        border: Border.all(color: context.color.border, width: 1.5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(OdRadius.card),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: OdSpacing.card + 2, vertical: OdSpacing.card + 2),
            child: Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: context.color.general.content.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.drag_handle,
                      size: 18,
                      color: context.color.muted,
                    ),
                  ),
                ),
                const SizedBox(width: OdSpacing.section + 2),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: context.color.general.primaryAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(OdRadius.button),
                  ),
                  child: medicine.imagePath != null && medicine.imagePath!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(OdRadius.button),
                          child: Image.file(
                            File(medicine.imagePath!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.medication,
                              color: context.color.general.primaryAccent,
                              size: 26,
                            ),
                          ),
                        )
                      : Icon(
                          Icons.medication,
                          color: context.color.general.primaryAccent,
                          size: 26,
                        ),
                ),
                const SizedBox(width: OdSpacing.section + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medicine.name,
                        style: TextStyle(
                          fontSize: OdFontSize.body + 1,
                          fontWeight: FontWeight.w600,
                          color: context.color.general.content,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (medicine.dosage != null && medicine.dosage!.isNotEmpty)
                            _DetailTag(
                              label: medicine.dosage!,
                              color: context.color.muted,
                            ),
                          _DetailTag(
                            label: '每日 ${medicine.frequency} 次',
                            color: context.color.muted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: context.color.muted, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailTag extends StatelessWidget {
  final String label;
  final Color color;

  const _DetailTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: context.color.general.surface,
        border: Border.all(color: context.color.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: OdFontSize.small, color: color),
      ),
    );
  }
}
