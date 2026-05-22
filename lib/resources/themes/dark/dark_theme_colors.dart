import 'package:nylo_framework/nylo_framework.dart';
import '/resources/themes/color_styles.dart';

/* Dark Theme Colors
|-------------------------------------------------------------------------- */

class DarkThemeColors extends ColorStyles {
  /// Colors for general use.
  @override
  GeneralColors get general => const GeneralColors(
        background: Color(0xFF1C1917),
        content: Color(0xFFFAF9F6),
        primaryAccent: Color(0xFF2DD4BF),
        surface: Color(0xFF292524),
        surfaceContent: Color(0xFFFAF9F6),
      );

  /// Colors for the app bar.
  @override
  AppBarColors get appBar => const AppBarColors(
        background: Color(0xFF292524),
        content: Color(0xFFFAF9F6),
      );

  /// Colors for the bottom tab bar.
  @override
  BottomTabBarColors get bottomTabBar => const BottomTabBarColors(
        background: Color(0xFF292524),
        iconSelected: Color(0xFF2DD4BF),
        iconUnselected: Color(0xFFA8A29E),
        labelSelected: Color(0xFFFAF9F6),
        labelUnselected: Color(0xFF78716C),
      );
}
