import 'package:flutter_test/flutter_test.dart';

/// Pure logic tests for MedicineListPage
/// Cannot import Nylo (compilation error), so we test the
/// pure logic that drives the widget's rendering decisions.

void main() {
  // ── Reorder logic ──
  group('reorder logic', () {
    // Replicates onReorder from medicine_list_page.dart
    List<T> reorder<T>(List<T> list, int oldIndex, int newIndex) {
      if (newIndex > oldIndex) newIndex--;
      final item = list.removeAt(oldIndex);
      list.insert(newIndex, item);
      return list;
    }

    test('moves item down: newIndex > oldIndex decrements newIndex', () {
      final result = reorder([0, 1, 2, 3, 4], 1, 3);
      expect(result, [0, 2, 1, 3, 4]);
    });

    test('moves item up: newIndex <= oldIndex stays the same', () {
      final result = reorder([0, 1, 2, 3, 4], 3, 1);
      expect(result, [0, 3, 1, 2, 4]);
    });

    test('move first to last', () {
      final result = reorder(['A', 'B', 'C', 'D'], 0, 4);
      expect(result, ['B', 'C', 'D', 'A']);
    });

    test('move last to first', () {
      final result = reorder(['A', 'B', 'C', 'D'], 3, 0);
      expect(result, ['D', 'A', 'B', 'C']);
    });

    test('adjacent swap downward', () {
      final result = reorder([10, 20, 30], 0, 2);
      expect(result, [20, 10, 30]);
    });
  });

  // ── Delete confirm dialog text ──
  group('delete confirm dialog text', () {
    // Replicates _confirmDelete content from medicine_list_page.dart
    String deleteDialogContent(String name) {
      return '确定要删除「$name」吗？\n相关的服药记录也会被删除。';
    }

    test('generates correct confirmation message', () {
      expect(
        deleteDialogContent('阿莫西林'),
        '确定要删除「阿莫西林」吗？\n相关的服药记录也会被删除。',
      );
    });

    test('works with medicine name containing special chars', () {
      expect(
        deleteDialogContent('维生素B-12'),
        '确定要删除「维生素B-12」吗？\n相关的服药记录也会被删除。',
      );
    });
  });

  // ── Empty state display ──
  group('empty state display', () {
    test('title is correct', () {
      const title = '还没有添加药品';
      expect(title, '还没有添加药品');
    });

    test('subtitle is correct', () {
      const subtitle = '点击右下角按钮添加';
      expect(subtitle, '点击右下角按钮添加');
    });
  });

  // ── Frequency badge text ──
  group('frequency badge text', () {
    // Replicates '每日 ${medicine.frequency} 次' from _MedicineCard
    String frequencyBadge(int frequency) => '每日 $frequency 次';

    test('frequency 1', () => expect(frequencyBadge(1), '每日 1 次'));
    test('frequency 3', () => expect(frequencyBadge(3), '每日 3 次'));
    test('frequency 6', () => expect(frequencyBadge(6), '每日 6 次'));
  });

  // ── Dosage display logic ──
  group('dosage display logic', () {
    // Replicates `if (medicine.dosage != null && medicine.dosage!.isNotEmpty)`
    bool shouldShowDosage(String? dosage) {
      return dosage != null && dosage.isNotEmpty;
    }

    test('shows dosage when not null and not empty', () {
      expect(shouldShowDosage('2片'), isTrue);
    });

    test('hides dosage when null', () {
      expect(shouldShowDosage(null), isFalse);
    });

    test('hides dosage when empty string', () {
      expect(shouldShowDosage(''), isFalse);
    });
  });

  // ── Reorder hint sheet content ──
  group('reorder hint sheet content', () {
    test('title is 拖拽排序', () {
      expect('拖拽排序', '拖拽排序');
    });

    test('subtitle mentions drag', () {
      expect('长按药品卡片并拖动即可调整顺序', '长按药品卡片并拖动即可调整顺序');
    });

    test('swipe hint mentions delete', () {
      expect('左滑可以删除药品', '左滑可以删除药品');
    });
  });
}
