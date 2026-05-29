import 'package:flutter/widgets.dart';
import '/app/controllers/controller.dart';
import '/app/services/database_service.dart';

class HistoryController extends Controller {
  double _complianceRate = 0.0;
  double get complianceRate => _complianceRate;

  int _streakDays = 0;
  int get streakDays => _streakDays;

  List<DayStats> _weekStats = [];
  List<DayStats> get weekStats => List.unmodifiable(_weekStats);

  List<DayStats> _monthStats = [];
  List<DayStats> get monthStats => List.unmodifiable(_monthStats);

  List<DayStats> _trendStats = [];
  List<DayStats> get trendStats => List.unmodifiable(_trendStats);

  List<MedicineCompliance> _medicineCompliance = [];
  List<MedicineCompliance> get medicineCompliance => List.unmodifiable(_medicineCompliance);

  DateTime _selectedMonth = DateTime.now();
  DateTime get selectedMonth => _selectedMonth;

  late DateTime _selectedDay = _dateOnly(DateTime.now());
  DateTime get selectedDay => _selectedDay;

  List<DayRecord> _selectedDayRecords = [];
  List<DayRecord> get selectedDayRecords => List.unmodifiable(_selectedDayRecords);

  @override
  construct(BuildContext context) async {
    super.construct(context);
  }

  Future<void> loadAll() async {
    await Future.wait([
      loadComplianceRate(),
      loadStreakDays(),
      loadWeekStats(),
      loadMonthStats(),
      loadTrendStats(),
      loadMedicineCompliance(),
    ]);
    await loadDayRecords();
  }

  Future<void> loadComplianceRate() async {
    _complianceRate = await DatabaseService.getComplianceRate(30);
  }

  Future<void> loadStreakDays() async {
    _streakDays = await DatabaseService.getStreakDays();
  }

  Future<void> loadWeekStats() async {
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, now.day - 6);
    final start = _fmt(startDate);
    final end = _fmt(now);

    final rows = await DatabaseService.getDailyStatsRange(start, end);
    final rowMap = <String, Map<String, dynamic>>{};
    for (final r in rows) {
      rowMap[r['date'] as String] = r;
    }

    _weekStats = List.generate(7, (i) {
      final date = DateTime(now.year, now.month, now.day - 6 + i);
      final dateStr = _fmt(date);
      final row = rowMap[dateStr];
      return DayStats(
        date: date,
        total: row?['total'] as int? ?? 0,
        taken: row?['taken'] as int? ?? 0,
      );
    });
  }

  Future<void> loadMonthStats() async {
    final year = _selectedMonth.year;
    final month = _selectedMonth.month;
    final firstDay = DateTime(year, month, 1);
    final lastDay = DateTime(year, month + 1, 0);

    final rows = await DatabaseService.getDailyStatsRange(
      _fmt(firstDay), _fmt(lastDay),
    );
    final rowMap = <String, Map<String, dynamic>>{};
    for (final r in rows) {
      rowMap[r['date'] as String] = r;
    }

    _monthStats = List.generate(lastDay.day, (i) {
      final date = DateTime(year, month, i + 1);
      final dateStr = _fmt(date);
      final row = rowMap[dateStr];
      return DayStats(
        date: date,
        total: row?['total'] as int? ?? 0,
        taken: row?['taken'] as int? ?? 0,
      );
    });
  }

  Future<void> loadDayRecords() async {
    final rows = await DatabaseService.getDayRecords(_fmt(_selectedDay));
    final now = DateTime.now();
    _selectedDayRecords = rows.map((r) {
      final scheduleStatus = r['status'] as String? ?? 'pending';
      return DayRecord(
        medicineName: r['medicine_name'] as String? ?? '未知药品',
        dosage: r['medicine_dosage'] as String?,
        groupNumber: r['group_number'] as int? ?? 1,
        scheduledTime: r['scheduled_time'] as String? ?? '',
        status: resolveDayRecordStatus(scheduleStatus, _selectedDay, now),
        takenAt: r['taken_at'] as int?,
      );
    }).toList();
  }

  Future<void> selectDay(DateTime day) async {
    final normalized = _dateOnly(day);
    final today = _dateOnly(DateTime.now());
    if (normalized.isAfter(today)) return;

    _selectedDay = normalized;
    if (normalized.year != _selectedMonth.year ||
        normalized.month != _selectedMonth.month) {
      _selectedMonth = DateTime(normalized.year, normalized.month, 1);
      await loadMonthStats();
    }
    await loadDayRecords();
    refreshPage();
  }

  Future<void> prevMonth() async {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
    await loadMonthStats();
    _syncSelectedDayToMonth();
    await loadDayRecords();
    refreshPage();
  }

  Future<void> nextMonth() async {
    final now = DateTime.now();
    final next = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
    if (next.isAfter(DateTime(now.year, now.month, 1))) return;

    _selectedMonth = next;
    await loadMonthStats();
    _syncSelectedDayToMonth();
    await loadDayRecords();
    refreshPage();
  }

  void _syncSelectedDayToMonth() {
    final today = _dateOnly(DateTime.now());
    if (_selectedMonth.year == today.year && _selectedMonth.month == today.month) {
      _selectedDay = today;
      return;
    }

    final lastDayNum = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    for (int d = lastDayNum; d >= 1; d--) {
      final day = DateTime(_selectedMonth.year, _selectedMonth.month, d);
      if (!day.isAfter(today)) {
        _selectedDay = day;
        return;
      }
    }
    _selectedDay = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
  }

  Future<void> loadTrendStats() async {
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, now.day - 29);
    final start = _fmt(startDate);
    final end = _fmt(now);

    final rows = await DatabaseService.getDailyStatsRange(start, end);
    final rowMap = <String, Map<String, dynamic>>{};
    for (final r in rows) {
      rowMap[r['date'] as String] = r;
    }

    _trendStats = List.generate(30, (i) {
      final date = DateTime(now.year, now.month, now.day - 29 + i);
      final dateStr = _fmt(date);
      final row = rowMap[dateStr];
      return DayStats(
        date: date,
        total: row?['total'] as int? ?? 0,
        taken: row?['taken'] as int? ?? 0,
      );
    });
  }

  Future<void> loadMedicineCompliance() async {
    final rows = await DatabaseService.getMedicineComplianceStats();
    _medicineCompliance = rows.map((r) => MedicineCompliance(
      id: r['id'] as int,
      name: r['name'] as String,
      total: r['total'] as int,
      taken: (r['taken'] as int?) ?? 0,
    )).toList();
  }

  String _fmt(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  String weekdayLabel(int weekday) {
    const labels = ['', '一', '二', '三', '四', '五', '六', '日'];
    return labels[weekday];
  }
}

class DayStats {
  final DateTime date;
  final int total;
  final int taken;
  DayStats({required this.date, required this.total, required this.taken});
  double get rate => total == 0 ? 0.0 : taken / total;
  bool get hasData => total > 0;
}

class MedicineCompliance {
  final int id;
  final String name;
  final int total;
  final int taken;
  MedicineCompliance({required this.id, required this.name, required this.total, required this.taken});
  double get rate => total == 0 ? 0.0 : taken / total;
}

enum DayRecordStatus { taken, missed, pending }

class DayRecord {
  final String medicineName;
  final String? dosage;
  final int groupNumber;
  final String scheduledTime;
  final DayRecordStatus status;
  final int? takenAt;

  DayRecord({
    required this.medicineName,
    this.dosage,
    required this.groupNumber,
    required this.scheduledTime,
    required this.status,
    this.takenAt,
  });

  String get metaLine {
    final group = '第${groupLabel(groupNumber)}组 · $scheduledTime';
    if (dosage != null && dosage!.isNotEmpty) {
      return '$group · $dosage';
    }
    return group;
  }
}

String groupLabel(int n) {
  const labels = ['', '一', '二', '三', '四', '五', '六'];
  return n <= labels.length - 1 ? labels[n] : '$n';
}

DayRecordStatus resolveDayRecordStatus(
  String scheduleStatus,
  DateTime day,
  DateTime now,
) {
  final dayOnly = DateTime(day.year, day.month, day.day);
  final today = DateTime(now.year, now.month, now.day);

  if (scheduleStatus == 'taken') return DayRecordStatus.taken;
  if (scheduleStatus == 'missed') return DayRecordStatus.missed;
  if (dayOnly.isBefore(today)) return DayRecordStatus.missed;
  return DayRecordStatus.pending;
}
