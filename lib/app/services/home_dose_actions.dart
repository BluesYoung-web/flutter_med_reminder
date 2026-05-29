import '/app/controllers/home_controller.dart';
import '/app/services/home_dose_state_machine.dart';
import '/resources/widgets/od/od_celebration_dialog.dart';
import '/resources/widgets/od/od_interval_dialog.dart';

/// 首页与闹钟/通知共用的服药确认后续 UI（间隔弹窗、庆祝弹窗、刷新）。
class HomeDoseActions {
  HomeDoseActions._();

  static Future<void> presentTakeResult(
    HomeController controller,
    TakeMedicineResult result,
    int groupNumber, {
    bool promptInterval = true,
  }) async {
    switch (result.outcome) {
      case TakeMedicineOutcome.needsInterval:
        if (!promptInterval || result.nextScheduleId == null) break;
        final minutes = await showOdIntervalDialog(
          targetName: result.nextMedicineName ?? '下一粒药',
        );
        if (minutes != null) {
          await controller.applyIntervalToSchedule(
            result.nextScheduleId!,
            minutes,
          );
        }
      case TakeMedicineOutcome.groupCompleted:
        final groupName = '第${HomeDoseStateMachine.groupLabel(groupNumber)}组';
        final nextName =
            '第${HomeDoseStateMachine.groupLabel(groupNumber + 1)}组';
        await showOdCelebrationDialog(
          type: OdCelebrationType.group,
          groupName: groupName,
          nextGroupName: nextName,
        );
      case TakeMedicineOutcome.dayCompleted:
        await showOdCelebrationDialog(type: OdCelebrationType.day);
      case TakeMedicineOutcome.refreshed:
        break;
    }
    controller.refreshPage();
  }
}
