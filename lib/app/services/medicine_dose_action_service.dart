import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/home_controller.dart';
import '/app/services/alarm_service.dart';
import '/app/services/database_service.dart';
import '/app/services/home_dose_actions.dart';

/// 闹钟/通知确认服用：优先走 HomeController 完整流程，冷启动时降级直写库。
class MedicineDoseActionService {
  MedicineDoseActionService._();

  static Future<bool> confirmTakenFromAlarm(int scheduleId) async {
    final controller =
        Nylo.instance.getController(HomeController) as HomeController?;
    if (controller != null) {
      final group = controller.groupForSchedule(scheduleId);
      final groupNumber = group?.groupNumber ?? 1;
      final result = await controller.markMedicineAsTaken(
        scheduleId,
        forceEarly: true,
      );
      await HomeDoseActions.presentTakeResult(
        controller,
        result,
        groupNumber,
        promptInterval: false,
      );
      return true;
    }

    final row = await DatabaseService.getScheduleRowById(scheduleId);
    if (row == null) return false;
    if (row['status'] == 'taken') return true;

    final takenAt = DateTime.now().millisecondsSinceEpoch;
    final medicineId = row['medicine_id'] as int;
    final groupNumber = row['group_number'] as int;
    final date = row['date'] as String;

    await DatabaseService.updateScheduleStatus(
      scheduleId,
      'taken',
      takenAt: takenAt,
    );
    await DatabaseService.clearIntervalUnlockFromSchedule(scheduleId);
    await AlarmService.cancelAlarm(scheduleId);

    await DatabaseService.insertHistorySafe({
      'medicine_id': medicineId,
      'group_number': groupNumber,
      'date': date,
      'status': 'taken',
      'taken_at': takenAt,
      'created_at': takenAt,
    });

    return true;
  }
}
