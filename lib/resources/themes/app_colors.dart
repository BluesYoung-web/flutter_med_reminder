import 'package:flutter/material.dart';
import 'color_styles.dart';

/// 扩展色彩系统 — 基于 Open Design brand-spec.md
/// 在 Nylo GeneralColors 之外补充业务语义色
extension AppColors on ColorStyles {
  /// 次强调色 — 天蓝（药丸右侧色、次要信息）
  Color get secondaryAccent =>
      _isDark ? const Color(0xFF60A5FA) : const Color(0xFF0EA5E9);

  /// 暖 accent — 奶油黄调（提醒、CTA）
  Color get warmAccent =>
      _isDark ? const Color(0xFFFBBF24) : const Color(0xFFF59E0B);

  /// 成功/已服药
  Color get success =>
      _isDark ? const Color(0xFF34D399) : const Color(0xFF10B981);

  /// 警告/待服药
  Color get warning =>
      _isDark ? const Color(0xFFFBBF24) : const Color(0xFFF59E0B);

  /// 危险/漏服
  Color get danger =>
      _isDark ? const Color(0xFFF87171) : const Color(0xFFEF4444);

  /// 信息
  Color get info =>
      _isDark ? const Color(0xFF38BDF8) : const Color(0xFF0EA5E9);

  /// 分割线/边框
  Color get border =>
      _isDark ? const Color(0xFF44403C) : const Color(0xFFE7E5E4);

  /// 次要文字
  Color get muted =>
      _isDark ? const Color(0xFFA8A29E) : const Color(0xFF78716C);

  bool get _isDark {
    // 通过 primaryAccent 判断：dark 主题用 0xFF2DD4BF
    return general.primaryAccent == const Color(0xFF2DD4BF);
  }
}
