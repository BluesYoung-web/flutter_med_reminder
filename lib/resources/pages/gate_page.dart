import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/gate_controller.dart';
import '/app/services/alarm_service.dart';
import '/app/services/medicine_alarm_coordinator.dart';
import '/app/services/permission_service.dart';
import '/resources/widgets/splash_screen.dart';

class GatePage extends NyStatefulWidget<GateController> {
  static RouteView path = ("/", (_) => GatePage());

  GatePage({super.key}) : super(child: () => _GatePageState());
}

class _GatePageState extends NyPage<GatePage> {
  GateController get controller => widget.controller;

  @override
  bool get stateManaged => true;

  @override
  get init => () async {
    final destination = await controller.resolveDestination();
    if (!mounted) return;
    await PermissionService.requestEssentialPermissions(context);
    if (!mounted) return;
    await MedicineAlarmCoordinator.processPendingActions();
    if (!mounted) return;
    await AlarmService.rescheduleAllPendingFromDatabase();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, destination);
  };

  @override
  Widget view(BuildContext context) {
    return const SplashScreen();
  }
}
