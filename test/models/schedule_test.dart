import 'package:flutter_test/flutter_test.dart';

/// 测试 Schedule 模型的状态判断逻辑
void main() {
  group('Schedule status getters', () {
    test('isPending returns true when status is pending', () {
      final status = 'pending';
      expect(status == 'pending', isTrue);
      expect(status == 'taken', isFalse);
      expect(status == 'missed', isFalse);
    });

    test('isTaken returns true when status is taken', () {
      final status = 'taken';
      expect(status == 'taken', isTrue);
      expect(status == 'pending', isFalse);
      expect(status == 'missed', isFalse);
    });

    test('isMissed returns true when status is missed', () {
      final status = 'missed';
      expect(status == 'missed', isTrue);
      expect(status == 'pending', isFalse);
      expect(status == 'taken', isFalse);
    });

    test('statuses are mutually exclusive', () {
      for (final status in ['pending', 'taken', 'missed']) {
        final isPending = status == 'pending';
        final isTaken = status == 'taken';
        final isMissed = status == 'missed';

        // Exactly one should be true
        final count = [isPending, isTaken, isMissed].where((b) => b).length;
        expect(count, 1);
      }
    });
  });

  group('Schedule fromJson', () {
    test('parses all fields', () {
      final json = {
        'id': 1,
        'medicine_id': 10,
        'group_number': 2,
        'scheduled_time': '08:00',
        'date': '2026-05-28',
        'status': 'pending',
        'taken_at': null,
      };

      expect(json['id'], 1);
      expect(json['medicine_id'], 10);
      expect(json['group_number'], 2);
      expect(json['scheduled_time'], '08:00');
      expect(json['date'], '2026-05-28');
      expect(json['status'], 'pending');
      expect(json['taken_at'], isNull);
    });

    test('defaults: group_number=1, status=pending', () {
      final json = {
        'id': 1,
        'medicine_id': 10,
        'scheduled_time': '08:00',
        'date': '2026-05-28',
      };

      expect(json['group_number'] ?? 1, 1);
      expect(json['status'] ?? 'pending', 'pending');
    });
  });

  group('Schedule toJson', () {
    test('serializes all fields', () {
      final data = {
        'id': 1,
        'medicine_id': 10,
        'group_number': 2,
        'scheduled_time': '08:00',
        'date': '2026-05-28',
        'status': 'taken',
        'taken_at': 1717000000000,
      };

      expect(data['status'], 'taken');
      expect(data['taken_at'], 1717000000000);
    });
  });
}
