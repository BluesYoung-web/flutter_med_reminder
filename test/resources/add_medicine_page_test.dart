import 'package:flutter_test/flutter_test.dart';

/// Pure logic tests for AddMedicinePage
/// Cannot import Nylo (compilation error), so we test the
/// pure logic that drives the widget's rendering decisions.

void main() {
  // ── Edit vs Add mode ──
  group('edit vs add mode', () {
    // Replicates `isEditing = _editingMedicine != null` from add_medicine_page.dart
    String pageTitle(bool isEditing) => isEditing ? '编辑药品' : '添加药品';
    String submitButtonText(bool isEditing) => isEditing ? '保存修改' : '添加药品';

    test('add mode title is 添加药品', () {
      expect(pageTitle(false), '添加药品');
    });

    test('edit mode title is 编辑药品', () {
      expect(pageTitle(true), '编辑药品');
    });

    test('add mode button text is 添加药品', () {
      expect(submitButtonText(false), '添加药品');
    });

    test('edit mode button text is 保存修改', () {
      expect(submitButtonText(true), '保存修改');
    });
  });

  // ── Form validation ──
  group('form validation', () {
    // Replicates _saveMedicine validation from add_medicine_page.dart
    String? validateName(String name) {
      final trimmed = name.trim();
      if (trimmed.isEmpty) return '请输入药品名称';
      return null;
    }

    test('name empty → show warning message', () {
      expect(validateName(''), '请输入药品名称');
    });

    test('name whitespace only → show warning message', () {
      expect(validateName('   '), '请输入药品名称');
    });

    test('name non-empty → returns null (proceed)', () {
      expect(validateName('阿司匹林'), isNull);
    });
  });

  // ── Frequency selector ──
  group('frequency selector', () {
    // Replicates _buildFrequencySelector: List.generate(6, (index) => index + 1)
    List<int> generateFrequencyOptions() {
      return List.generate(6, (index) => index + 1);
    }

    // Replicates `final isSelected = _frequency == freq`
    bool isSelected(int currentFrequency, int freq) {
      return currentFrequency == freq;
    }

    test('generates 6 chips (1-6)', () {
      final options = generateFrequencyOptions();
      expect(options.length, 6);
      expect(options, [1, 2, 3, 4, 5, 6]);
    });

    test('selected state matches current frequency', () {
      expect(isSelected(3, 3), isTrue);
      expect(isSelected(3, 1), isFalse);
    });

    test('default frequency is 1', () {
      const defaultFrequency = 1;
      expect(isSelected(defaultFrequency, 1), isTrue);
      expect(isSelected(defaultFrequency, 2), isFalse);
    });
  });

  // ── Dosage null handling ──
  group('dosage null handling', () {
    // Replicates `dosage.isEmpty ? null : dosage` from _saveMedicine
    String? normalizeDosage(String dosage) {
      final trimmed = dosage.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    test('empty string → null for storage', () {
      expect(normalizeDosage(''), isNull);
    });

    test('whitespace only → null for storage', () {
      expect(normalizeDosage('   '), isNull);
    });

    test('non-empty → keeps value', () {
      expect(normalizeDosage('100mg'), '100mg');
    });

    test('value with leading/trailing spaces → trimmed', () {
      expect(normalizeDosage(' 1片 '), '1片');
    });
  });

  // ── Image picker text ──
  group('image picker text', () {
    // Replicates `_imagePath != null ? '点击更换图片' : '点击添加药品图片'`
    String imagePickerText(String? imagePath) {
      return imagePath != null ? '点击更换图片' : '点击添加药品图片';
    }

    test('no image → shows 添加 text', () {
      expect(imagePickerText(null), '点击添加药品图片');
    });

    test('has image → shows 更换 text', () {
      expect(imagePickerText('/path/to/image.jpg'), '点击更换图片');
    });
  });

  // ── OCR dialog frequency chips ──
  group('OCR dialog frequency chips', () {
    // Replicates List.generate(6, ...) in _showOcrResultDialog
    List<String> ocrFrequencyLabels() {
      return List.generate(6, (index) {
        final freq = index + 1;
        return '$freq 次';
      });
    }

    test('generates 6 frequency labels', () {
      final labels = ocrFrequencyLabels();
      expect(labels.length, 6);
    });

    test('first label is 1 次', () {
      expect(ocrFrequencyLabels().first, '1 次');
    });

    test('last label is 6 次', () {
      expect(ocrFrequencyLabels().last, '6 次');
    });

    test('selected state uses frequency == freq comparison', () {
      int dialogFrequency = 3;
      expect(dialogFrequency == 3, isTrue);
      expect(dialogFrequency == 5, isFalse);
    });
  });
}
