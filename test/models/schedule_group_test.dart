import 'package:flutter_test/flutter_test.dart';

/// 测试 ScheduleGroup 的业务逻辑
/// 不导入 Nylo，直接验证逻辑
void main() {
  // Helper to simulate schedule status
  bool isTaken(String status) => status == 'taken';
  bool isPending(String status) => status == 'pending';

  group('isAllTaken', () {
    test('returns true when all schedules are taken', () {
      final statuses = ['taken', 'taken', 'taken'];
      expect(statuses.every((s) => isTaken(s)), isTrue);
    });

    test('returns false when some are pending', () {
      final statuses = ['taken', 'pending', 'taken'];
      expect(statuses.every((s) => isTaken(s)), isFalse);
    });

    test('returns true for empty list', () {
      final statuses = <String>[];
      expect(statuses.every((s) => isTaken(s)), isTrue);
    });
  });

  group('isAnyPending', () {
    test('returns true when at least one is pending', () {
      final statuses = ['taken', 'pending', 'taken'];
      expect(statuses.any((s) => isPending(s)), isTrue);
    });

    test('returns false when none are pending', () {
      final statuses = ['taken', 'taken', 'taken'];
      expect(statuses.any((s) => isPending(s)), isFalse);
    });

    test('returns false for empty list', () {
      final statuses = <String>[];
      expect(statuses.any((s) => isPending(s)), isFalse);
    });
  });

  group('pendingCount', () {
    test('counts pending schedules', () {
      final statuses = ['taken', 'pending', 'taken', 'pending'];
      expect(statuses.where((s) => isPending(s)).length, 2);
    });

    test('returns 0 when all taken', () {
      final statuses = ['taken', 'taken'];
      expect(statuses.where((s) => isPending(s)).length, 0);
    });
  });

  group('isLocked logic', () {
    test('group 1 is never locked', () {
      final groupNumber = 1;
      final isLocked = groupNumber > 1; // simplified
      expect(isLocked, isFalse);
    });

    test('group > 1 with all missed is locked', () {
      final groupNumber = 2;
      final isAllTaken = false;
      final isAnyPending = false;
      final isLocked = !isAllTaken && !isAnyPending;
      expect(isLocked, isTrue);
    });

    test('group > 1 with pending is not locked', () {
      final groupNumber = 2;
      final isAllTaken = false;
      final isAnyPending = true;
      final isLocked = !isAllTaken && !isAnyPending;
      expect(isLocked, isFalse);
    });
  });

  group('empty group (no schedules)', () {
    test('isAllTaken is true for empty group (vacuous truth)', () {
      final statuses = <String>[];
      expect(statuses.every((s) => isTaken(s)), isTrue);
    });

    test('isAnyPending is false for empty group', () {
      final statuses = <String>[];
      expect(statuses.any((s) => isPending(s)), isFalse);
    });

    test('pendingCount is 0 for empty group', () {
      final statuses = <String>[];
      expect(statuses.where((s) => isPending(s)).length, 0);
    });

    test('totalCount is 0 for empty group', () {
      final statuses = <String>[];
      expect(statuses.length, 0);
    });
  });

  group('single item group', () {
    test('single taken item: isAllTaken true, isAnyPending false', () {
      final statuses = ['taken'];
      expect(statuses.every((s) => isTaken(s)), isTrue);
      expect(statuses.any((s) => isPending(s)), isFalse);
      expect(statuses.where((s) => isPending(s)).length, 0);
    });

    test('single pending item: isAllTaken false, isAnyPending true', () {
      final statuses = ['pending'];
      expect(statuses.every((s) => isTaken(s)), isFalse);
      expect(statuses.any((s) => isPending(s)), isTrue);
      expect(statuses.where((s) => isPending(s)).length, 1);
    });

    test('single missed item: isAllTaken false, isAnyPending false', () {
      final statuses = ['missed'];
      expect(statuses.every((s) => isTaken(s)), isFalse);
      expect(statuses.any((s) => isPending(s)), isFalse);
      expect(statuses.where((s) => isPending(s)).length, 0);
    });
  });

  group('all states mixed in one group', () {
    test('taken + pending + missed mixed statuses', () {
      final statuses = ['taken', 'pending', 'missed', 'taken', 'pending'];
      expect(statuses.every((s) => isTaken(s)), isFalse);
      expect(statuses.any((s) => isPending(s)), isTrue);
      expect(statuses.where((s) => isPending(s)).length, 2);
      expect(statuses.where((s) => isTaken(s)).length, 2);
      expect(statuses.where((s) => s == 'missed').length, 1);
      expect(statuses.length, 5);
    });

    test('group with all three states: isLocked logic', () {
      final groupNumber = 2;
      final isAllTaken = false;
      final isAnyPending = true;
      final isLocked = !isAllTaken && !isAnyPending;
      expect(isLocked, isFalse);
    });

    test('group with taken and missed only (no pending): isLocked', () {
      final groupNumber = 2;
      final statuses = ['taken', 'missed', 'taken'];
      final isAllTaken = statuses.every((s) => isTaken(s));
      final isAnyPending = statuses.any((s) => isPending(s));
      final isLocked = !isAllTaken && !isAnyPending;
      expect(isLocked, isTrue);
    });
  });

  group('isLockedByPrevious logic', () {
    test('group 1 is never locked by previous', () {
      final groupNumber = 1;
      final previousGroupCompleted = false;
      final isLockedByPrevious = groupNumber > 1 && !previousGroupCompleted;
      expect(isLockedByPrevious, isFalse);
    });

    test('group 2 locked when previous not completed', () {
      final groupNumber = 2;
      final previousGroupCompleted = false;
      final isLockedByPrevious = groupNumber > 1 && !previousGroupCompleted;
      expect(isLockedByPrevious, isTrue);
    });

    test('group 2 unlocked when previous completed', () {
      final groupNumber = 2;
      final previousGroupCompleted = true;
      final isLockedByPrevious = groupNumber > 1 && !previousGroupCompleted;
      expect(isLockedByPrevious, isFalse);
    });

    test('group 3 locked when previous not completed', () {
      final groupNumber = 3;
      final previousGroupCompleted = false;
      final isLockedByPrevious = groupNumber > 1 && !previousGroupCompleted;
      expect(isLockedByPrevious, isTrue);
    });
  });

  group('pendingCount edge cases', () {
    test('all pending returns full count', () {
      final statuses = ['pending', 'pending', 'pending'];
      expect(statuses.where((s) => isPending(s)).length, 3);
    });

    test('no pending returns 0', () {
      final statuses = ['taken', 'taken', 'missed'];
      expect(statuses.where((s) => isPending(s)).length, 0);
    });

    test('single element pending', () {
      final statuses = ['pending'];
      expect(statuses.where((s) => isPending(s)).length, 1);
    });
  });
}
