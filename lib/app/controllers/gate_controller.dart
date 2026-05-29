import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/controllers/controller.dart';
import '/resources/pages/navigation_hubs/base/base_navigation_hub.dart';
import '/resources/pages/onboarding_page.dart';

class GateController extends Controller {
  static const splashDuration = Duration(milliseconds: 1500);

  @override
  construct(BuildContext context) async {
    super.construct(context);
  }

  Future<String> resolveDestination() async {
    await Future.delayed(splashDuration);
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool('onboarding_completed') ?? false;
    return completed ? BaseNavigationHub.path.$1 : OnboardingPage.path.$1;
  }
}
