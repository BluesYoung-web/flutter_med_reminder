import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/services/database_service.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';

class FeedbackPage extends NyStatefulWidget {
  static RouteView path = ("/feedback", (_) => FeedbackPage());

  FeedbackPage({super.key}) : super(child: () => _FeedbackPageState());
}

class _FeedbackPageState extends NyPage<FeedbackPage> {
  final TextEditingController _contentController = TextEditingController();
  String _feedbackType = '建议';

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: const Text('意见反馈').titleLarge(color: context.color.general.content),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('反馈类型', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.color.general.content)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              children: ['建议', 'Bug', '其他'].map((type) {
                final isSelected = _feedbackType == type;
                return ChoiceChip(
                  label: Text(type),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _feedbackType = type),
                  selectedColor: context.color.general.primaryAccent,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : context.color.general.content,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: isSelected ? context.color.general.primaryAccent : context.color.border,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text('详细描述', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.color.general.content)),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: _contentController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                  hintText: '请描述您遇到的问题或建议...',
                  hintStyle: TextStyle(color: context.color.muted),
                  filled: true,
                  fillColor: context.color.general.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: context.color.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: context.color.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: context.color.general.primaryAccent, width: 2),
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.color.general.primaryAccent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('提交反馈', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      showToastWarning(description: '请输入反馈内容');
      return;
    }
    await DatabaseService.insertFeedback(
      type: _feedbackType,
      content: content,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    showToastSuccess(description: '感谢您的反馈！');
    if (mounted) Navigator.pop(context);
  }
}
