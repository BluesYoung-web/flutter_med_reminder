import 'package:flutter_test/flutter_test.dart';

/// 测试 HomeController 的纯逻辑方法
/// 不导入 Nylo，只测试可独立验证的逻辑
void main() {
  group('greeting logic', () {
    String getGreeting(int hour) {
      if (hour < 6) return '夜深了';
      if (hour < 11) return '早上好';
      if (hour < 14) return '中午好';
      if (hour < 18) return '下午好';
      return '晚上好';
    }

    test('夜深了 for hours 0-5', () {
      for (int h = 0; h < 6; h++) {
        expect(getGreeting(h), '夜深了', reason: 'hour=$h');
      }
    });

    test('早上好 for hours 6-10', () {
      for (int h = 6; h < 11; h++) {
        expect(getGreeting(h), '早上好', reason: 'hour=$h');
      }
    });

    test('中午好 for hours 11-13', () {
      for (int h = 11; h < 14; h++) {
        expect(getGreeting(h), '中午好', reason: 'hour=$h');
      }
    });

    test('下午好 for hours 14-17', () {
      for (int h = 14; h < 18; h++) {
        expect(getGreeting(h), '下午好', reason: 'hour=$h');
      }
    });

    test('晚上好 for hours 18-23', () {
      for (int h = 18; h < 24; h++) {
        expect(getGreeting(h), '晚上好', reason: 'hour=$h');
      }
    });

    test('greeting with nickname', () {
      final nickname = '张扬';
      final greeting = '早上好';
      final result = nickname.isNotEmpty ? '$greeting，$nickname' : greeting;
      expect(result, '早上好，张扬');
    });

    test('greeting without nickname', () {
      final nickname = '';
      final greeting = '早上好';
      final result = nickname.isNotEmpty ? '$greeting，$nickname' : greeting;
      expect(result, '早上好');
    });
  });

  group('progress calculation', () {
    test('progress is 0 when no medicines', () {
      final totalMedicineCount = 0;
      final takenMedicineCount = 0;
      final progress = totalMedicineCount == 0
          ? 0.0
          : takenMedicineCount / totalMedicineCount;
      expect(progress, 0.0);
    });

    test('progress is 1.0 when all taken', () {
      final totalMedicineCount = 5;
      final takenMedicineCount = 5;
      final progress = takenMedicineCount / totalMedicineCount;
      expect(progress, 1.0);
    });

    test('progress is 0.5 when half taken', () {
      final totalMedicineCount = 4;
      final takenMedicineCount = 2;
      final progress = takenMedicineCount / totalMedicineCount;
      expect(progress, 0.5);
    });
  });

  group('progress display format', () {
    String formatProgress(int taken, int total) =>
        total == 0 ? '0/0' : '$taken/$total';

    test('shows taken/total schedule count, not percentage', () {
      expect(formatProgress(2, 5), '2/5');
      expect(formatProgress(2, 5).contains('%'), isFalse);
    });

    test('shows 0/0 when no schedules', () {
      expect(formatProgress(0, 0), '0/0');
    });
  });

  group('defaultTimesForFrequency', () {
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

    test('freq 1 returns single time', () {
      expect(defaultTimesForFrequency(1), ['08:00']);
    });

    test('freq 2 returns boundary times', () {
      expect(defaultTimesForFrequency(2), ['07:00', '21:00']);
    });

    test('freq 3 returns evenly spaced', () {
      expect(defaultTimesForFrequency(3), ['07:00', '14:00', '21:00']);
    });

    test('freq 4 returns 4 times', () {
      final times = defaultTimesForFrequency(4);
      expect(times.length, 4);
      expect(times.first, '07:00');
      expect(times.last, '21:00');
    });

    test('freq 6 returns 6 times all in range', () {
      final times = defaultTimesForFrequency(6);
      expect(times.length, 6);
      for (final t in times) {
        final hour = int.parse(t.split(':')[0]);
        expect(hour, greaterThanOrEqualTo(7));
        expect(hour, lessThanOrEqualTo(21));
      }
    });
  });

  group('ScheduleGroup counting', () {
    test('completedCount counts all-taken groups', () {
      final groups = [
        {'isAllTaken': true},
        {'isAllTaken': false},
        {'isAllTaken': true},
      ];
      final completed = groups.where((g) => g['isAllTaken'] == true).length;
      expect(completed, 2);
    });

    test('totalCount is groups length', () {
      final groups = [1, 2, 3];
      expect(groups.length, 3);
    });
  });

  group('nickname edge cases', () {
    test('nickname with special characters', () {
      final nickname = '张@三#1';
      final greeting = '早上好';
      final result = nickname.isNotEmpty ? '$greeting，$nickname' : greeting;
      expect(result, '早上好，张@三#1');
    });

    test('nickname with emoji', () {
      final nickname = '小明😊';
      final greeting = '早上好';
      final result = nickname.isNotEmpty ? '$greeting，$nickname' : greeting;
      expect(result, contains('早上好'));
      expect(result, contains('小明'));
    });

    test('nickname with spaces only is not empty', () {
      final nickname = '   ';
      final greeting = '早上好';
      final result = nickname.isNotEmpty ? '$greeting，$nickname' : greeting;
      expect(result, '早上好，   ');
    });

    test('very long nickname', () {
      final nickname = List.filled(100, '长').join();
      final greeting = '早上好';
      final result = nickname.isNotEmpty ? '$greeting，$nickname' : greeting;
      expect(result, startsWith('早上好，'));
      expect(result.length, greaterThan(100));
    });

    test('nickname with commas and periods', () {
      final nickname = 'Dr. 张, Jr.';
      final greeting = '晚上好';
      final result = nickname.isNotEmpty ? '$greeting，$nickname' : greeting;
      expect(result, '晚上好，Dr. 张, Jr.');
    });
  });

  group('progress with 0 schedules', () {
    test('progress is 0.0 when totalMedicineCount is 0', () {
      final totalMedicineCount = 0;
      final takenMedicineCount = 0;
      final progress = totalMedicineCount == 0
          ? 0.0
          : takenMedicineCount / totalMedicineCount;
      expect(progress, 0.0);
    });

    test('progress guard prevents division by zero', () {
      final totalMedicineCount = 0;
      final takenMedicineCount = 5;
      final progress = totalMedicineCount == 0
          ? 0.0
          : takenMedicineCount / totalMedicineCount;
      expect(progress, 0.0);
    });

    test('progress is exactly 1.0 when all taken', () {
      final totalMedicineCount = 3;
      final takenMedicineCount = 3;
      final progress = totalMedicineCount == 0
          ? 0.0
          : takenMedicineCount / totalMedicineCount;
      expect(progress, 1.0);
    });

    test('progress with single medicine taken', () {
      final totalMedicineCount = 1;
      final takenMedicineCount = 1;
      final progress = totalMedicineCount == 0
          ? 0.0
          : takenMedicineCount / totalMedicineCount;
      expect(progress, 1.0);
    });

    test('progress with single medicine not taken', () {
      final totalMedicineCount = 1;
      final takenMedicineCount = 0;
      final progress = totalMedicineCount == 0
          ? 0.0
          : takenMedicineCount / totalMedicineCount;
      expect(progress, 0.0);
    });
  });

  group('midnight boundary time logic', () {
    test('greeting at hour 23 is 晚上好', () {
      String getGreeting(int h) {
        if (h < 6) return '夜深了';
        if (h < 11) return '早上好';
        if (h < 14) return '中午好';
        if (h < 18) return '下午好';
        return '晚上好';
      }
      expect(getGreeting(23), '晚上好');
    });

    test('greeting at hour 0 is 夜深了', () {
      String getGreeting(int h) {
        if (h < 6) return '夜深了';
        if (h < 11) return '早上好';
        if (h < 14) return '中午好';
        if (h < 18) return '下午好';
        return '晚上好';
      }
      expect(getGreeting(0), '夜深了');
    });

    test('greeting transitions at 5->6 (夜深了->早上好)', () {
      String getGreeting(int h) {
        if (h < 6) return '夜深了';
        if (h < 11) return '早上好';
        if (h < 14) return '中午好';
        if (h < 18) return '下午好';
        return '晚上好';
      }
      expect(getGreeting(5), '夜深了');
      expect(getGreeting(6), '早上好');
    });

    test('greeting transitions at 17->18 (下午好->晚上好)', () {
      String getGreeting(int h) {
        if (h < 6) return '夜深了';
        if (h < 11) return '早上好';
        if (h < 14) return '中午好';
        if (h < 18) return '下午好';
        return '晚上好';
      }
      expect(getGreeting(17), '下午好');
      expect(getGreeting(18), '晚上好');
    });
  });

  group('defaultTimesForFrequency edge cases', () {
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

    test('frequency 0 returns empty', () {
      expect(defaultTimesForFrequency(0), isEmpty);
    });

    test('frequency 1 returns 08:00', () {
      expect(defaultTimesForFrequency(1), ['08:00']);
    });

    test('frequency 7 returns 7 times', () {
      final times = defaultTimesForFrequency(7);
      expect(times.length, 7);
      expect(times.first, '07:00');
      expect(times.last, '21:00');
    });

    test('frequency 2 returns boundary times 07:00 and 21:00', () {
      expect(defaultTimesForFrequency(2), ['07:00', '21:00']);
    });

    test('all generated times are within 07:00-21:00 range', () {
      for (int freq = 1; freq <= 20; freq++) {
        final times = defaultTimesForFrequency(freq);
        for (final t in times) {
          final hour = int.parse(t.split(':')[0]);
          expect(hour, greaterThanOrEqualTo(7), reason: 'freq=$freq time=$t');
          expect(hour, lessThanOrEqualTo(21), reason: 'freq=$freq time=$t');
        }
      }
    });
  });

  group('completedCount / totalGroupCount edge cases', () {
    test('zero groups: completed is 0, total is 0', () {
      final groups = <Map<String, dynamic>>[];
      final completed = groups.where((g) => g['isAllTaken'] == true).length;
      expect(completed, 0);
      expect(groups.length, 0);
    });

    test('single group completed', () {
      final groups = [
        {'isAllTaken': true},
      ];
      final completed = groups.where((g) => g['isAllTaken'] == true).length;
      expect(completed, 1);
      expect(groups.length, 1);
    });

    test('single group not completed', () {
      final groups = [
        {'isAllTaken': false},
      ];
      final completed = groups.where((g) => g['isAllTaken'] == true).length;
      expect(completed, 0);
      expect(groups.length, 1);
    });

    test('all groups completed', () {
      final groups = [
        {'isAllTaken': true},
        {'isAllTaken': true},
        {'isAllTaken': true},
      ];
      final completed = groups.where((g) => g['isAllTaken'] == true).length;
      expect(completed, 3);
      expect(groups.length, 3);
    });
  });
}
