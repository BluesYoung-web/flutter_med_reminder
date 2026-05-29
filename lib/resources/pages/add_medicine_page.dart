import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import '/app/controllers/medicine_controller.dart';
import '/app/models/medicine.dart';
import '/app/services/ocr_service.dart';
import '/app/services/permission_service.dart';
import '/app/services/medicine_info_extractor.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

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
  bool get stateManaged => true;

  /// 保存药品会 refreshPage，避免 NyPage 默认 reboot 把输入框 controller dispose 掉。
  @override
  Future<void> stateUpdated(dynamic data) async {
    if (data is Map && data['action'] == 'refresh-page') {
      return;
    }
    await super.stateUpdated(data);
  }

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
            const SizedBox(height: 16),
            _buildGroupPreview(context),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _saveMedicine,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.color.general.primaryAccent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 17,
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
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  context.color.general.primaryAccent.withValues(alpha: 0.12),
                  context.color.general.primaryAccent.withValues(alpha: 0.04),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.color.general.primaryAccent.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.camera_alt, color: context.color.general.primaryAccent, size: 28),
                const SizedBox(width: 12),
                Text('拍照识别药品', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.color.general.primaryAccent)),
              ],
            ),
          ),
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _OcrResultSheet(
        info: info,
        onConfirm: (name, dosage, frequency) {
          if (!mounted) return;
          _nameController.text = name;
          _dosageController.text = dosage;
          setState(() => _frequency = frequency);
        },
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final allowed = source == ImageSource.camera
          ? await PermissionService.ensureCameraAccess(context)
          : await PermissionService.ensurePhotosAccess(context);
      if (!allowed) return;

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
    if (!mounted) return;
    SmartDialog.showLoading(msg: '正在识别药品信息…');

    try {
      final rawText = await OcrService.recognizeText(File(imagePath));
      final info = MedicineInfoExtractor.extract(rawText);

      SmartDialog.dismiss();
      if (!mounted) return;
      _showOcrResultDialog(info);
    } catch (e) {
      SmartDialog.dismiss();
      if (mounted) {
        showToastWarning(description: '识别失败: $e');
      }
    }
  }


  Widget _buildGroupPreview(BuildContext context) {
    final times = _timesForFrequency(_frequency);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.color.general.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.color.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('服药组预览', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.color.general.content)),
          const SizedBox(height: 12),
          ...List.generate(_frequency, (i) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.color.general.primaryAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('第${i + 1}组', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.color.general.primaryAccent)),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.access_time, size: 16, color: context.color.muted),
                  const SizedBox(width: 4),
                  Text(times[i], style: TextStyle(fontSize: 14, color: context.color.muted)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  List<String> _timesForFrequency(int frequency) {
    const startHour = 7;
    const endHour = 21;
    if (frequency == 1) return ['08:00'];
    final interval = (endHour - startHour) / (frequency - 1);
    return List.generate(frequency, (i) {
      final hour = (startHour + i * interval).round();
      return '${hour.toString().padLeft(2, '0')}:00';
    });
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
          color: context.color.muted,
        ),
        filled: true,
        fillColor: context.color.general.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.color.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.color.border),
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
          backgroundColor: context.color.general.surface,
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
                  : context.color.border,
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
      if (!mounted) return;
      showToastSuccess(description: '药品已更新');
    } else {
      final medicine = Medicine(
        name: name,
        dosage: dosage.isEmpty ? null : dosage,
        frequency: _frequency,
        imagePath: _imagePath,
      );
      await widget.controller.addMedicine(medicine);
      if (!mounted) return;
      showToastSuccess(description: '药品已添加');
    }

    Navigator.pop(context);
  }
}

class _OcrResultSheet extends StatefulWidget {
  const _OcrResultSheet({
    required this.info,
    required this.onConfirm,
  });

  final ExtractedInfo info;
  final void Function(String name, String dosage, int frequency) onConfirm;

  @override
  State<_OcrResultSheet> createState() => _OcrResultSheetState();
}

class _OcrResultSheetState extends State<_OcrResultSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late int _frequency;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.info.name ?? '');
    _dosageController = TextEditingController(text: widget.info.dosage ?? '');
    _frequency = widget.info.frequency ?? 1;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: context.color.general.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(OdRadius.card)),
          border: Border.all(color: context.color.border),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(OdSpacing.page, 20, OdSpacing.page, OdSpacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: context.color.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  '识别结果',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: OdFontSize.body,
                    fontWeight: FontWeight.w600,
                    color: context.color.general.content,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '请核对识别内容后确认回填',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: OdFontSize.small, color: context.color.muted),
                ),
                const SizedBox(height: OdSpacing.section),
                _ocrSheetLabel(context, '药品名称'),
                const SizedBox(height: 6),
                _ocrSheetField(context, controller: _nameController, hint: '未识别到'),
                const SizedBox(height: OdSpacing.section),
                _ocrSheetLabel(context, '剂量/规格'),
                const SizedBox(height: 6),
                _ocrSheetField(context, controller: _dosageController, hint: '未识别到'),
                const SizedBox(height: OdSpacing.section),
                _ocrSheetLabel(context, '每日次数'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(6, (index) {
                    final freq = index + 1;
                    final isSelected = _frequency == freq;
                    return ChoiceChip(
                      label: Text('$freq 次'),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _frequency = freq),
                      selectedColor: context.color.general.primaryAccent,
                      backgroundColor: context.color.general.surface,
                      labelStyle: TextStyle(
                        fontSize: OdFontSize.small,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        color: isSelected ? Colors.white : context.color.general.content,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(OdRadius.button),
                        side: BorderSide(
                          color: isSelected
                              ? context.color.general.primaryAccent
                              : context.color.border,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.color.general.primaryAccent,
                          side: BorderSide(color: context.color.border),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(OdRadius.button),
                          ),
                        ),
                        child: const Text(
                          '取消',
                          style: TextStyle(fontSize: OdFontSize.body, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          widget.onConfirm(
                            _nameController.text.trim(),
                            _dosageController.text.trim(),
                            _frequency,
                          );
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.color.general.primaryAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(OdRadius.button),
                          ),
                        ),
                        child: const Text(
                          '确认回填',
                          style: TextStyle(fontSize: OdFontSize.body, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ocrSheetLabel(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: OdFontSize.caption,
        fontWeight: FontWeight.w600,
        color: context.color.general.content.withValues(alpha: 0.7),
      ),
    );
  }

  Widget _ocrSheetField(
    BuildContext context, {
    required TextEditingController controller,
    required String hint,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(fontSize: OdFontSize.body),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: OdFontSize.body, color: context.color.muted),
        filled: true,
        fillColor: context.color.general.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(OdRadius.button),
          borderSide: BorderSide(color: context.color.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(OdRadius.button),
          borderSide: BorderSide(color: context.color.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(OdRadius.button),
          borderSide: BorderSide(color: context.color.general.primaryAccent, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
