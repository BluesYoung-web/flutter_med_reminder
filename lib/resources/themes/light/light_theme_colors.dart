import '/resources/themes/color_styles.dart';
import 'package:nylo_framework/nylo_framework.dart';

/* Light Theme Colors
|-------------------------------------------------------------------------- */

class LightThemeColors extends ColorStyles {
  /// Colors for general use.
  @override
  GeneralColors get general => const GeneralColors(
        background: Color(0xFFFDFCF8),
        content: Color(0xFF1C1917),
        primaryAccent: Color(0xFF0D9488),
        surface: Color(0xFFFFFFFF),
        surfaceContent: Color(0xFF1C1917),
      );

  /// Colors for the app bar.
  @override
  AppBarColors get appBar => const AppBarColors(
        background: Color(0xFFFDFCF8),
        content: Color(0xFF1C1917),
      );

  /// Colors for the bottom tab bar.
  @override
  BottomTabBarColors get bottomTabBar => const BottomTabBarColors(
        background: Color(0xFFFFFFFF),
        iconSelected: Color(0xFF0D9488),
        iconUnselected: Color(0xFF78716C),
        labelSelected: Color(0xFF1C1917),
        labelUnselected: Color(0xFFA8A29E),
      );
}
