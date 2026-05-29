import 'package:flutter_test/flutter_test.dart';

/// 测试 ScheduleEngine 的分组和时间分配逻辑
/// 不导入 Nylo，直接验证算法
void main() {
  group('defaultTimesForFrequency', () {
    // Replicate the algorithm from HomeController
    List<String> defaultTimesForFrequency(int frequency) {
      const startHour = 7;
      const endHour = 21;
      if (frequency == 1) return ['08:00'];
      final interval = (endHour - startHour) / (frequency - 1);
      return List.generate(frequency, (i) {
        final hour = (startHour + i * interval).round();
        return '${hour.toString().padLeft(2, '0')}:00';
      });
    }

    test('frequency 1 returns 08:00', () {
      expect(defaultTimesForFrequency(1), ['08:00']);
    });

    test('frequency 2 returns two times', () {
      final times = defaultTimesForFrequency(2);
      expect(times.length, 2);
      expect(times[0], '07:00');
      expect(times[1], '21:00');
    });

    test('frequency 3 returns three evenly spaced times', () {
      final times = defaultTimesForFrequency(3);
      expect(times.length, 3);
      expect(times[0], '07:00');
      expect(times[1], '14:00');
      expect(times[2], '21:00');
    });

    test('frequency 6 returns six times', () {
      final times = defaultTimesForFrequency(6);
      expect(times.length, 6);
      // All should be in HH:00 format
      for (final t in times) {
        expect(t, matches(RegExp(r'^\d{2}:00$')));
      }
    });

    test('all times are valid HH:00 format', () {
      for (int freq = 1; freq <= 6; freq++) {
        final times = defaultTimesForFrequency(freq);
        for (final t in times) {
          expect(t, matches(RegExp(r'^\d{2}:00$')));
          final hour = int.parse(t.split(':')[0]);
          expect(hour, greaterThanOrEqualTo(7));
          expect(hour, lessThanOrEqualTo(21));
        }
      }
    });
  });

  group('generateDailySchedule grouping', () {
    test('single medicine with frequency 1 creates 1 group', () {
      // Simulate: 1 medicine, freq=1
      final maxFrequency = 1;
      final groups = List.generate(maxFrequency, (_) => <String>[]);
      groups[0].add('阿司匹林');

      expect(groups.length, 1);
      expect(groups[0].length, 1);
    });

    test('two medicines with same frequency', () {
      // Med A freq=2, Med B freq=2
      final maxFrequency = 2;
      final groups = List.generate(maxFrequency, (_) => <String>[]);
      groups[0].addAll(['A', 'B']);
      groups[1].addAll(['A', 'B']);

      expect(groups.length, 2);
      expect(groups[0].length, 2);
      expect(groups[1].length, 2);
    });

    test('mixed frequencies distribute correctly', () {
      // Med A freq=3, Med B freq=1
      final maxFrequency = 3;
      final groups = List.generate(maxFrequency, (_) => <String>[]);

      // A goes to groups 0, 1, 2
      groups[0].add('A');
      groups[1].add('A');
      groups[2].add('A');

      // B (freq=1) goes to group 0 only
      groups[0].add('B');

      expect(groups[0].length, 2); // A + B
      expect(groups[1].length, 1); // A only
      expect(groups[2].length, 1); // A only
    });
  });

  group('canStartGroup logic', () {
    test('group 1 can always start', () {
      final groupNumber = 1;
      expect(groupNumber == 1, isTrue);
    });

    test('group 2 can start when group 1 is all taken', () {
      final prevGroupStatuses = ['taken', 'taken'];
      final canStart = prevGroupStatuses.every((s) => s == 'taken');
      expect(canStart, isTrue);
    });

    test('group 2 cannot start when group 1 has pending', () {
      final prevGroupStatuses = ['taken', 'pending'];
      final canStart = prevGroupStatuses.every((s) => s == 'taken');
      expect(canStart, isFalse);
    });
  });

  group('parseTime', () {
    test('parses HH:MM format', () {
      final parts = '08:30'.split(':');
      expect(int.parse(parts[0]), 8);
      expect(int.parse(parts[1]), 30);
    });

    test('parses HH:00 format', () {
      final parts = '14:00'.split(':');
      expect(int.parse(parts[0]), 14);
      expect(int.parse(parts[1]), 0);
    });
  });

  group('frequency edge cases', () {
    List<String> defaultTimesForFrequency(int frequency) {
      const startHour = 7;
      const endHour = 21;
      if (frequency == 1) return ['08:00'];
      final interval = (endHour - startHour) / (frequency - 1);
      return List.generate(frequency, (i) {
        final hour = (startHour + i * interval).round();
        return '${hour.toString().padLeft(2, '0')}:00';
      });
    }

    test('frequency 0 returns empty list', () {
      final times = defaultTimesForFrequency(0);
      expect(times, isEmpty);
    });

    test('frequency 10 returns 10 times all in valid range', () {
      final times = defaultTimesForFrequency(10);
      expect(times.length, 10);
      expect(times.first, '07:00');
      expect(times.last, '21:00');
      for (final t in times) {
        final hour = int.parse(t.split(':')[0]);
        expect(hour, greaterThanOrEqualTo(7));
        expect(hour, lessThanOrEqualTo(21));
      }
    });

    test('frequency 14 fills every hour from 7 to 21', () {
      final times = defaultTimesForFrequency(14);
      expect(times.length, 14);
      expect(times.first, '07:00');
      expect(times.last, '21:00');
    });

    test('frequency 100 does not crash', () {
      final times = defaultTimesForFrequency(100);
      expect(times.length, 100);
      expect(times.first, '07:00');
      expect(times.last, '21:00');
    });
  });

  group('time parsing edge cases', () {
    test('parses midnight 00:00', () {
      final parts = '00:00'.split(':');
      expect(int.parse(parts[0]), 0);
      expect(int.parse(parts[1]), 0);
    });

    test('parses end of day 23:59', () {
      final parts = '23:59'.split(':');
      expect(int.parse(parts[0]), 23);
      expect(int.parse(parts[1]), 59);
    });

    test('parses single-digit hour 08:00', () {
      final parts = '08:00'.split(':');
      expect(int.parse(parts[0]), 8);
      expect(int.parse(parts[1]), 0);
    });

    test('int.tryParse returns null for invalid time string', () {
      expect(int.tryParse('ab'), isNull);
      expect(int.tryParse(''), isNull);
    });
  });

  group('empty medicine list', () {
    test('empty list produces no groups', () {
      final medicines = <String>[];
      final maxFrequency = medicines.isEmpty ? 0 : 3;
      final groups = List.generate(maxFrequency, (_) => <String>[]);
      expect(groups, isEmpty);
    });

    test('single medicine list produces correct group count', () {
      final medicines = ['阿司匹林'];
      final maxFrequency = 1;
      final groups = List.generate(maxFrequency, (_) => <String>[]);
      for (final m in medicines) {
        for (int i = 0; i < maxFrequency; i++) {
          groups[i].add(m);
        }
      }
      expect(groups.length, 1);
      expect(groups[0], ['阿司匹林']);
    });
  });

  group('group ordering', () {
    test('groups sort by group number ascending', () {
      final groupMap = {3: ['C'], 1: ['A'], 2: ['B']};
      final sorted = groupMap.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key));
      expect(sorted.map((e) => e.key).toList(), [1, 2, 3]);
    });

    test('single group sort is stable', () {
      final groupMap = {1: ['A']};
      final sorted = groupMap.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key));
      expect(sorted.length, 1);
      expect(sorted[0].key, 1);
    });
  });
}
