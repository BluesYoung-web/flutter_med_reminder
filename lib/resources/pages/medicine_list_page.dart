import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/medicine_controller.dart';
import '/app/models/medicine.dart';
import '/bootstrap/extensions.dart';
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
    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: const Text('我的药品').titleLarge(
          color: context.color.general.content,
        ),
        elevation: 0,
      ),
      body: _buildBody(context),
      floatingActionButton: FloatingActionButton(
        backgroundColor: context.color.general.primaryAccent,
        onPressed: () => routeTo(AddMedicinePage.path),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (widget.controller.medicines.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.medication_outlined,
              size: 64,
              color: context.color.general.primaryAccent.withValues(alpha:0.4),
            ),
            const SizedBox(height: 16),
            Text(
              '还没有添加药品',
              style: TextStyle(
                fontSize: 18,
                color: context.color.general.content.withValues(alpha:0.5),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '点击右下角按钮添加',
              style: TextStyle(
                fontSize: 14,
                color: context.color.general.content.withValues(alpha:0.3),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: widget.controller.medicines.length,
      itemBuilder: (context, index) {
        final medicine = widget.controller.medicines[index];
        return _MedicineCard(
          medicine: medicine,
          onTap: () => routeTo(AddMedicinePage.path, data: medicine),
          onDelete: () => _confirmDelete(medicine),
        );
      },
    );
  }

  void _confirmDelete(Medicine medicine) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除 "${medicine.name}" 吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await widget.controller.deleteMedicine(medicine.id!);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  final Medicine medicine;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _MedicineCard({
    required this.medicine,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: context.color.general.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: context.color.general.content.withValues(alpha:0.06),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.color.general.primaryAccent.withValues(alpha:0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.medication,
                  color: context.color.general.primaryAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicine.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (medicine.dosage != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        medicine.dosage!,
                        style: TextStyle(
                          fontSize: 14,
                          color: context.color.general.content.withValues(alpha:0.5),
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      '每日 ${medicine.frequency} 次',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.color.general.primaryAccent,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
