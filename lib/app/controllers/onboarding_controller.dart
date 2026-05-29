import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/controllers/controller.dart';

class OnboardingController extends Controller {
  @override
  construct(BuildContext context) async {
    super.construct(context);
  }

  Future<void> completeOnboarding({String? nickname}) async {
    final prefs = await SharedPreferences.getInstance();
    final name = nickname?.trim() ?? '';
    if (name.isNotEmpty) {
      await prefs.setString('user_nickname', name);
    }
    await prefs.setBool('onboarding_completed', true);
  }
}
