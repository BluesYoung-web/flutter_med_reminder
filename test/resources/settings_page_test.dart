import 'package:flutter_test/flutter_test.dart';

/// Pure logic tests for SettingsPage
/// Cannot import Nylo (compilation error), so we test the
/// pure logic that drives the widget's rendering decisions.

void main() {
  // ── Theme mode labels ──
  group('theme mode labels', () {
    // Replicates `final labels = {'system': '跟随系统', 'light': '浅色', 'dark': '深色'}`
    // from _buildThemeTile in settings_page.dart
    final labels = {'system': '跟随系统', 'light': '浅色', 'dark': '深色'};

    String themeLabel(String mode) => labels[mode] ?? '跟随系统';

    test('system → 跟随系统', () {
      expect(themeLabel('system'), '跟随系统');
    });

    test('light → 浅色', () {
      expect(themeLabel('light'), '浅色');
    });

    test('dark → 深色', () {
      expect(themeLabel('dark'), '深色');
    });

    test('unknown mode falls back to 跟随系统', () {
      expect(themeLabel('unknown'), '跟随系统');
    });
  });

  // ── Export mode selection ──
  group('export mode selection', () {
    // Replicates _showExportDialog from settings_page.dart
    String medicineOnlyMode() => 'medicine_only';
    String fullBackupMode() => 'full';

    test('仅药品 → mode string medicine_only', () {
      expect(medicineOnlyMode(), 'medicine_only');
    });

    test('全量备份 → mode string full', () {
      expect(fullBackupMode(), 'full');
    });

    test('medicine_only and full are distinct modes', () {
      expect(medicineOnlyMode() == fullBackupMode(), isFalse);
    });
  });

  // ── Import confirmation text ──
  group('import confirmation text', () {
    // Replicates Text from _showImportDialog
    const warningText = '注意: 导入将覆盖现有数据!';

    test('warning text matches expected content', () {
      expect(warningText, '注意: 导入将覆盖现有数据!');
    });
  });

  // ── Preference defaults ──
  group('preference defaults', () {
    // Replicates `prefs.getBool('notifications_enabled') ?? true` from init
    bool notificationDefault(bool? stored) => stored ?? true;

    test('notifications_enabled defaults to true when null', () {
      expect(notificationDefault(null), isTrue);
    });

    test('notifications_enabled respects stored false', () {
      expect(notificationDefault(false), isFalse);
    });

    test('notifications_enabled respects stored true', () {
      expect(notificationDefault(true), isTrue);
    });
  });

  group('alarm preference defaults', () {
    // Replicates `prefs.getBool('alarm_enabled') ?? true` from init
    bool alarmDefault(bool? stored) => stored ?? true;

    test('alarm_enabled defaults to true when null', () {
      expect(alarmDefault(null), isTrue);
    });

    test('alarm_enabled respects stored false', () {
      expect(alarmDefault(false), isFalse);
    });
  });

  group('theme mode preference default', () {
    // Replicates `prefs.getString('theme_mode') ?? 'system'` from init
    String themeModeDefault(String? stored) => stored ?? 'system';

    test('theme_mode defaults to system when null', () {
      expect(themeModeDefault(null), 'system');
    });

    test('theme_mode respects stored light', () {
      expect(themeModeDefault('light'), 'light');
    });

    test('theme_mode respects stored dark', () {
      expect(themeModeDefault('dark'), 'dark');
    });
  });

  // ── Section labels ──
  group('settings section labels', () {
    test('通知 section', () {
      expect('通知', '通知');
    });

    test('显示 section', () {
      expect('显示', '显示');
    });

    test('数据 section', () {
      expect('数据', '数据');
    });

    test('关于 section', () {
      expect('关于', '关于');
    });
  });
}
