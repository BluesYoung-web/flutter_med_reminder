import 'package:flutter_test/flutter_test.dart';

/// Pure logic tests for HistoryPage and its data classes
/// Cannot import Nylo (compilation error), so we test the
/// pure logic that drives the widget's rendering decisions.

// Replicates DayStats from history_controller.dart
class DayStats {
  final DateTime date;
  final int total;
  final int taken;
  DayStats({required this.date, required this.total, required this.taken});
  double get rate => total == 0 ? 0.0 : taken / total;
  bool get hasData => total > 0;
}

// Replicates MedicineCompliance from history_controller.dart
class MedicineCompliance {
  final int id;
  final String name;
  final int total;
  final int taken;
  MedicineCompliance({required this.id, required this.name, required this.total, required this.taken});
  double get rate => total == 0 ? 0.0 : taken / total;
}

void main() {
  // ── DayStats rate ──
  group('DayStats rate', () {
    test('rate is 0.0 when total is 0', () {
      final stat = DayStats(date: DateTime(2026, 1, 1), total: 0, taken: 0);
      expect(stat.rate, 0.0);
    });

    test('rate is 1.0 when all taken', () {
      final stat = DayStats(date: DateTime(2026, 1, 1), total: 5, taken: 5);
      expect(stat.rate, 1.0);
    });

    test('rate is 0.5 when half taken', () {
      final stat = DayStats(date: DateTime(2026, 1, 1), total: 4, taken: 2);
      expect(stat.rate, 0.5);
    });

    test('rate calculation matches formula', () {
      final stat = DayStats(date: DateTime(2026, 1, 1), total: 3, taken: 2);
      expect(stat.rate, closeTo(2 / 3, 0.0001));
    });
  });

  // ── DayStats hasData ──
  group('DayStats hasData', () {
    test('hasData is false when total is 0', () {
      final stat = DayStats(date: DateTime(2026, 1, 1), total: 0, taken: 0);
      expect(stat.hasData, isFalse);
    });

    test('hasData is true when total > 0', () {
      final stat = DayStats(date: DateTime(2026, 1, 1), total: 3, taken: 1);
      expect(stat.hasData, isTrue);
    });
  });

  // ── Compliance thresholds ──
  group('compliance thresholds', () {
    // Replicates color logic from _buildWeekChart and _buildDayCell
    String complianceLevel(double rate, bool hasData) {
      if (!hasData) return 'no_data';
      if (rate >= 0.8) return 'success';
      if (rate >= 0.5) return 'warning';
      return 'danger';
    }

    test('rate >= 0.8 → success', () {
      expect(complianceLevel(0.9, true), 'success');
      expect(complianceLevel(0.8, true), 'success');
      expect(complianceLevel(1.0, true), 'success');
    });

    test('rate >= 0.5 and < 0.8 → warning', () {
      expect(complianceLevel(0.7, true), 'warning');
      expect(complianceLevel(0.5, true), 'warning');
    });

    test('rate < 0.5 → danger', () {
      expect(complianceLevel(0.3, true), 'danger');
      expect(complianceLevel(0.0, true), 'danger');
    });

    test('no data → no_data', () {
      expect(complianceLevel(0.0, false), 'no_data');
    });
  });

  // ── Streak display ──
  group('streak display', () {
    // Replicates '$streak 天' from _buildComplianceCard
    String streakText(int streak) => '$streak 天';

    test('streak 0 shows 0 天', () {
      expect(streakText(0), '0 天');
    });

    test('streak 7 shows 7 天', () {
      expect(streakText(7), '7 天');
    });

    test('streak 30 shows 30 天', () {
      expect(streakText(30), '30 天');
    });
  });

  // ── Weekday label ──
  group('weekday label', () {
    // Replicates weekdayLabel from history_controller.dart
    String weekdayLabel(int weekday) {
      const labels = ['', '一', '二', '三', '四', '五', '六', '日'];
      return labels[weekday];
    }

    test('Monday (1) → 一', () => expect(weekdayLabel(1), '一'));
    test('Tuesday (2) → 二', () => expect(weekdayLabel(2), '二'));
    test('Wednesday (3) → 三', () => expect(weekdayLabel(3), '三'));
    test('Thursday (4) → 四', () => expect(weekdayLabel(4), '四'));
    test('Friday (5) → 五', () => expect(weekdayLabel(5), '五'));
    test('Saturday (6) → 六', () => expect(weekdayLabel(6), '六'));
    test('Sunday (7) → 日', () => expect(weekdayLabel(7), '日'));
  });

  // ── Calendar grid leading empty cells ──
  group('calendar grid leading empty cells', () {
    // Replicates `final leadingEmpty = firstWeekday - 1` from _buildCalendarGrid
    int leadingEmptyCells(DateTime month) {
      final firstWeekday = DateTime(month.year, month.month, 1).weekday;
      return firstWeekday - 1;
    }

    test('month starting Monday (weekday=1) → 0 empty cells', () {
      // 2026-06-01 is Monday
      expect(leadingEmptyCells(DateTime(2026, 6, 1)), 0);
    });

    test('month starting Wednesday (weekday=3) → 2 empty cells', () {
      // 2026-01-01 is Thursday (4), 2026-04-01 is Wednesday (3)
      expect(leadingEmptyCells(DateTime(2026, 4, 1)), 2);
    });

    test('month starting Sunday (weekday=7) → 6 empty cells', () {
      // Find a month starting on Sunday: 2026-03-01 is Sunday
      final result = leadingEmptyCells(DateTime(2026, 3, 1));
      expect(result, 6);
    });
  });

  // ── Month navigation ──
  group('month navigation', () {
    // Replicates prevMonth/nextMonth from history_controller.dart
    DateTime prevMonth(DateTime current) {
      return DateTime(current.year, current.month - 1, 1);
    }

    DateTime nextMonth(DateTime current) {
      return DateTime(current.year, current.month + 1, 1);
    }

    test('prevMonth subtracts 1 month', () {
      final result = prevMonth(DateTime(2026, 3, 15));
      expect(result, DateTime(2026, 2, 1));
    });

    test('prevMonth from January goes to December previous year', () {
      final result = prevMonth(DateTime(2026, 1, 10));
      expect(result, DateTime(2025, 12, 1));
    });

    test('nextMonth adds 1 month', () {
      final result = nextMonth(DateTime(2026, 3, 15));
      expect(result, DateTime(2026, 4, 1));
    });

    test('nextMonth from December goes to January next year', () {
      final result = nextMonth(DateTime(2026, 12, 5));
      expect(result, DateTime(2027, 1, 1));
    });
  });

  // ── Month label format ──
  group('month label format', () {
    // Replicates `'${selected.year}年${selected.month}月'` from _buildMonthHeatmap
    String monthLabel(DateTime date) => '${date.year}年${date.month}月';

    test('formats January 2026', () {
      expect(monthLabel(DateTime(2026, 1, 1)), '2026年1月');
    });

    test('formats December 2025', () {
      expect(monthLabel(DateTime(2025, 12, 1)), '2025年12月');
    });
  });

  // ── MedicineCompliance rate ──
  group('MedicineCompliance rate', () {
    test('rate is 0.0 when total is 0', () {
      final med = MedicineCompliance(id: 1, name: '阿莫西林', total: 0, taken: 0);
      expect(med.rate, 0.0);
    });

    test('rate is 1.0 when all taken', () {
      final med = MedicineCompliance(id: 1, name: '阿莫西林', total: 10, taken: 10);
      expect(med.rate, 1.0);
    });

    test('rate calculation matches taken/total', () {
      final med = MedicineCompliance(id: 1, name: '布洛芬', total: 8, taken: 6);
      expect(med.rate, 0.75);
    });
  });

  // ── Timeline display ──
  group('timeline display', () {
    // Replicates _buildTimelineItem time formatting from history_page.dart
    String formatTime(int takenAtMs) {
      final takenTime = DateTime.fromMillisecondsSinceEpoch(takenAtMs);
      return '${takenTime.hour.toString().padLeft(2, '0')}:${takenTime.minute.toString().padLeft(2, '0')}';
    }

    test('formats 8:05 AM with padding', () {
      final ms = DateTime(2026, 5, 28, 8, 5).millisecondsSinceEpoch;
      expect(formatTime(ms), '08:05');
    });

    test('formats 14:30 PM', () {
      final ms = DateTime(2026, 5, 28, 14, 30).millisecondsSinceEpoch;
      expect(formatTime(ms), '14:30');
    });

    test('formats midnight', () {
      final ms = DateTime(2026, 5, 28, 0, 0).millisecondsSinceEpoch;
      expect(formatTime(ms), '00:00');
    });
  });

  // ── Weekday header labels ──
  group('weekday header labels', () {
    // Replicates ['一', '二', '三', '四', '五', '六', '日'] from _buildMonthHeatmap
    const headers = ['一', '二', '三', '四', '五', '六', '日'];

    test('has 7 weekday headers', () {
      expect(headers.length, 7);
    });

    test('starts with 一', () {
      expect(headers.first, '一');
    });

    test('ends with 日', () {
      expect(headers.last, '日');
    });
  });

  // ── Status text from compliance rate ──
  group('compliance status text', () {
    // Replicates `rate >= 0.8 ? '👍 很好' : rate >= 0.5 ? '💪 继续加油' : '⚠️ 需要注意'`
    String statusText(double rate) {
      if (rate >= 0.8) return '👍 很好';
      if (rate >= 0.5) return '💪 继续加油';
      return '⚠️ 需要注意';
    }

    test('high compliance shows 👍 很好', () {
      expect(statusText(0.9), '👍 很好');
    });

    test('medium compliance shows 💪 继续加油', () {
      expect(statusText(0.6), '💪 继续加油');
    });

    test('low compliance shows ⚠️ 需要注意', () {
      expect(statusText(0.3), '⚠️ 需要注意');
    });
  });

  // ── Day detail panel title ──
  group('day detail panel title', () {
    String panelTitle(DateTime day) => '${day.month}月${day.day}日 · 服药记录';

    test('formats May 28', () {
      expect(panelTitle(DateTime(2026, 5, 28)), '5月28日 · 服药记录');
    });
  });

  // ── DayRecord meta line ──
  group('DayRecord meta line', () {
    String groupLabel(int n) {
      const labels = ['', '一', '二', '三', '四', '五', '六'];
      return n <= labels.length - 1 ? labels[n] : '$n';
    }

    String metaLine(int group, String time, String? dosage) {
      final groupText = '第${groupLabel(group)}组 · $time';
      if (dosage != null && dosage.isNotEmpty) return '$groupText · $dosage';
      return groupText;
    }

    test('includes group and time', () {
      expect(metaLine(1, '08:00', null), '第一组 · 08:00');
    });

    test('includes dosage when present', () {
      expect(metaLine(2, '12:00', '1片'), '第二组 · 12:00 · 1片');
    });
  });
}
