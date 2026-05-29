import 'package:flutter/material.dart';
import '/resources/widgets/loader_widget.dart';
import '/resources/widgets/logo_widget.dart';

/* Design
|--------------------------------------------------------------------------|
| Application configuration settings.
| Learn more: https://nylo.dev/docs/7.x/configuration
| -------------------------------------------------------------------------
| You can access these config values throughout your app using:
| `DesignConfig.appFont`, `DesignConfig.logo`, etc.
|-------------------------------------------------------------------------- */

final class DesignConfig {
  // App Font — PingFang SC（苹方），匹配 brand-spec.md
  static final TextStyle appFont = const TextStyle(
    fontFamily: 'PingFang SC',
    fontFamilyFallback: [
      'Hiragino Sans GB',
      'Microsoft YaHei',
      'sans-serif',
    ],
  );

  // App Logo - Use the `Logo()` widget to display your logo
  static final Widget logo = const Logo();

  // App Loader - Use the `Loader()` widget to display a loader
  static final Widget loader = const Loader();
}

/// Open Design 设计 token — 对齐 brand-spec.md
abstract final class OdFontSize {
  static const double display = 28;
  static const double title = 22;
  static const double body = 17;
  static const double caption = 15;
  static const double small = 13;
}

abstract final class OdRadius {
  static const double card = 20;
  static const double button = 16;
  static const double pillCard = 20;
  static const double circleAction = 24;
  static const double progressCard = 24;
}

abstract final class OdSpacing {
  static const double page = 20;
  static const double card = 16;
  static const double section = 12;
}
