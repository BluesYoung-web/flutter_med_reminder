import '/app/controllers/profile_controller.dart';
import '/app/controllers/settings_controller.dart';
import '/app/controllers/group_management_controller.dart';
import '/app/controllers/onboarding_controller.dart';
import '/app/controllers/mine_controller.dart';
import '/app/controllers/history_controller.dart';
import '/app/controllers/gate_controller.dart';
import '/app/models/history_record.dart';
import '/app/models/schedule.dart';
import '/app/models/medicine.dart';
import '/app/controllers/home_controller.dart';
import '/app/controllers/medicine_controller.dart';
import '/app/models/user.dart';
import '/app/networking/api_service.dart';

/* Model Decoders
|--------------------------------------------------------------------------
| Model decoders are used in 'app/networking/' for morphing json payloads
| into Models.
|
| Learn more https://nylo.dev/docs/7.x/decoders#model-decoders
|-------------------------------------------------------------------------- */

final Map<Type, dynamic> modelDecoders = {
  Map<String, dynamic>: (data) => Map<String, dynamic>.from(data),

  List<User>: (data) =>
      List.from(data).map((json) => User.fromJson(json)).toList(),
  //
  User: (data) => User.fromJson(data),

  List<Medicine>: (data) => List.from(data).map((json) => Medicine.fromJson(json)).toList(),

  Medicine: (data) => Medicine.fromJson(data),

  List<Schedule>: (data) => List.from(data).map((json) => Schedule.fromJson(json)).toList(),

  Schedule: (data) => Schedule.fromJson(data),

  List<HistoryRecord>: (data) => List.from(data).map((json) => HistoryRecord.fromJson(json)).toList(),

  HistoryRecord: (data) => HistoryRecord.fromJson(data),
};

/* API Decoders
| -------------------------------------------------------------------------
| API decoders are used when you need to access an API service using the
| 'api' helper. E.g. api<MyApiService>((request) => request.fetchData());
|
| Learn more https://nylo.dev/docs/7.x/decoders#api-decoders
|-------------------------------------------------------------------------- */

final Map<Type, dynamic> apiDecoders = {
  ApiService: () => ApiService(),

  // ...
};

/* Controller Decoders
| -------------------------------------------------------------------------
| Controller are used in pages.
|
| Learn more https://nylo.dev/docs/7.x/controllers
|-------------------------------------------------------------------------- */
final Map<Type, dynamic> controllers = {
  HomeController: () => HomeController(),
  MedicineController: () => MedicineController(),

  // ...

  GateController: () => GateController(),

  HistoryController: () => HistoryController(),

  MineController: () => MineController(),

  OnboardingController: () => OnboardingController(),

  GroupManagementController: () => GroupManagementController(),

  SettingsController: () => SettingsController(),

  ProfileController: () => ProfileController(),
};
