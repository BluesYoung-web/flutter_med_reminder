import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import '/app/controllers/medicine_controller.dart';
import '/app/models/medicine.dart';
import '/app/services/ocr_service.dart';
import '/app/services/medicine_info_extractor.dart';
import '/bootstrap/extensions.dart';

class AddMedicinePage extends NyStatefulWidget<MedicineController> {
  static RouteView path = ("/add-medicine", (_) => AddMedicinePage());

  AddMedicinePage({super.key}) : super(child: () => _AddMedicinePageState());
}

class _AddMedicinePageState extends NyPage<AddMedicinePage> {
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  int _frequency = 1;
  String? _imagePath;

  Medicine? _editingMedicine;

  @override
  get init => () async {
    final data = widget.data();
    if (data is Medicine) {
      _editingMedicine = data;
      _nameController.text = data.name;
      _dosageController.text = data.dosage ?? '';
      _frequency = data.frequency;
      _imagePath = data.imagePath;
    }
  };

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    super.dispose();
  }

  @override
  Widget view(BuildContext context) {
    final isEditing = _editingMedicine != null;

    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: Text(isEditing ? '编辑药品' : '添加药品').titleLarge(
          color: context.color.general.content,
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: _buildImagePicker(context)),
            const SizedBox(height: 24),
            _buildSectionTitle(context, '药品名称 *'),
            const SizedBox(height: 8),
            _buildTextField(
              controller: _nameController,
              hint: '例如：阿司匹林',
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 24),
            _buildSectionTitle(context, '剂量'),
            const SizedBox(height: 8),
            _buildTextField(
              controller: _dosageController,
              hint: '例如：100mg / 1片',
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 24),
            _buildSectionTitle(context, '每日服药次数'),
            const SizedBox(height: 8),
            _buildFrequencySelector(context),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _saveMedicine,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.color.general.primaryAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(isEditing ? '保存修改' : '添加药品'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker(BuildContext context) {
    return GestureDetector(
      onTap: _showImageSourceSheet,
      child: Column(
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: context.color.general.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: context.color.general.primaryAccent.withValues(alpha:0.3),
                width: 2,
              ),
            ),
            child: _imagePath != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(_imagePath!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _buildPlaceholder(context),
                    ),
                  )
                : _buildPlaceholder(context),
          ),
          const SizedBox(height: 8),
          Text(
            _imagePath != null ? '点击更换图片' : '点击添加药品图片',
            style: TextStyle(
              fontSize: 13,
              color: context.color.general.primaryAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    return Center(
      child: Icon(
        Icons.camera_alt_outlined,
        size: 36,
        color: context.color.general.primaryAccent.withValues(alpha:0.5),
      ),
    );
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.color.general.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.camera_alt, color: context.color.general.primaryAccent),
                title: const Text('拍照'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library, color: context.color.general.primaryAccent),
                title: const Text('从相册选择'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (_imagePath != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text('删除图片', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _imagePath = null);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOcrResultDialog(ExtractedInfo info) {
    final nameController = TextEditingController(text: info.name ?? '');
    final dosageController = TextEditingController(text: info.dosage ?? '');
    int frequency = info.frequency ?? 1;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('识别结果'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('药品名称', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    hintText: '未识别到',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('剂量/规格', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                TextField(
                  controller: dosageController,
                  decoration: InputDecoration(
                    hintText: '未识别到',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('每日次数', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: List.generate(6, (index) {
                    final freq = index + 1;
                    final isSelected = frequency == freq;
                    return ChoiceChip(
                      label: Text('$freq 次'),
                      selected: isSelected,
                      onSelected: (_) => setDialogState(() => frequency = freq),
                      selectedColor: context.color.general.primaryAccent,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        color: isSelected ? Colors.white : null,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                _nameController.text = nameController.text.trim();
                _dosageController.text = dosageController.text.trim();
                setState(() => _frequency = frequency);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: context.color.general.primaryAccent,
                foregroundColor: Colors.white,
              ),
              child: const Text('确认回填'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null) return;

      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'medicine_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedPath = path.join(appDir.path, 'medicines', fileName);

      await Directory(path.dirname(savedPath)).create(recursive: true);
      await File(picked.path).copy(savedPath);

      if (!mounted) return;
      setState(() => _imagePath = savedPath);

      // 自动 OCR 识别
      _runOcr(savedPath);
    } catch (e) {
      showToastWarning(description: '图片保存失败: $e');
    }
  }

  Future<void> _runOcr(String imagePath) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('正在识别药品信息…'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final rawText = await OcrService.recognizeText(File(imagePath));
      final info = MedicineInfoExtractor.extract(rawText);

      if (!mounted) return;
      Navigator.pop(context);
      _showOcrResultDialog(info);
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        showToastWarning(description: '识别失败: $e');
      }
    }
  }

  Widget _buildSectionTitle(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: context.color.general.content.withValues(alpha:0.7),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputAction? textInputAction,
  }) {
    return TextField(
      controller: controller,
      textInputAction: textInputAction,
      style: const TextStyle(fontSize: 17),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: 17,
          color: Colors.grey.shade400,
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: context.color.general.primaryAccent,
            width: 2,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
    );
  }

  Widget _buildFrequencySelector(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: List.generate(6, (index) {
        final freq = index + 1;
        final isSelected = _frequency == freq;
        return ChoiceChip(
          label: Text('$freq 次'),
          selected: isSelected,
          onSelected: (_) => setState(() => _frequency = freq),
          selectedColor: context.color.general.primaryAccent,
          backgroundColor: Colors.white,
          labelStyle: TextStyle(
            fontSize: 15,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? Colors.white : context.color.general.content,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: isSelected
                  ? context.color.general.primaryAccent
                  : Colors.grey.shade300,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        );
      }),
    );
  }

  Future<void> _saveMedicine() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      showToastWarning(description: '请输入药品名称');
      return;
    }

    final dosage = _dosageController.text.trim();

    if (_editingMedicine != null) {
      _editingMedicine!.name = name;
      _editingMedicine!.dosage = dosage.isEmpty ? null : dosage;
      _editingMedicine!.frequency = _frequency;
      _editingMedicine!.imagePath = _imagePath;
      await widget.controller.updateMedicine(_editingMedicine!);
      showToastSuccess(description: '药品已更新');
    } else {
      final medicine = Medicine(
        name: name,
        dosage: dosage.isEmpty ? null : dosage,
        frequency: _frequency,
        imagePath: _imagePath,
      );
      await widget.controller.addMedicine(medicine);
      showToastSuccess(description: '药品已添加');
    }

    Navigator.pop(context);
  }
}
