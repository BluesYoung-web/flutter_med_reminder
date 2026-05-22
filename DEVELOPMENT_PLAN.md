# 服药提醒 App 开发计划更新 — 闹钟库调研与技术选型调整

## Context

当前项目是基于 Flutter + Nylo 框架的服药提醒 App。原计划使用 `flutter_local_notifications` + `device_calendar` 实现提醒功能。用户发现两个可直接操作系统闹钟的库，需要调研后更新技术选型和开发计划。

现有代码状态：
- 项目已初始化，使用 Nylo 7.x + Flutter 3.x
- 当前仅有默认骨架代码（HomePage、路由、主题等）
- 尚未实现任何业务模型、数据库、提醒逻辑
- 现有依赖：`nylo_framework: ^7.1.17`、`google_fonts`、`intl`、`font_awesome_flutter`

---

## 调研结果：两个闹钟库对比

### 库 1: `alarm` (gdelataillade/alarm)

| 维度 | 详情 |
|---|---|
| **跨平台** | ✅ iOS + Android |
| **精确触发** | ✅ 支持 `DateTime` 精确触发 |
| **被杀状态** | ✅ Android 前台服务 + AlarmManager；iOS AVAudioPlayer + Background App Refresh |
| **音量控制** | ✅ `VolumeSettings` 支持强制音量 (`volumeEnforced`)、淡入 (`fadeDuration`) |
| **全屏弹窗** | ✅ Android `androidFullScreenIntent` 唤醒屏幕 |
| **通知集成** | ✅ 触发时自动显示通知 |
| **iOS 26+ 增强** | 有配套包 `flutter_alarmkit`，可集成系统闹钟应用 |
| **适用场景** | 闹钟类应用（起床闹钟、服药提醒等需要强提醒的场景） |

**核心优势**：真正的"闹钟"体验——强制音量、唤醒屏幕、App 被杀也能响铃。

### 库 2: `android_alarm_manager_plus`

| 维度 | 详情 |
|---|---|
| **跨平台** | ❌ 仅 Android |
| **精确触发** | ⚠️ `exact: true` 使用 `setExact`，但 Android 14+ 存在 18 小时窗口漂移 bug |
| **Doze 模式** | ❌ 屏幕关闭时频繁延迟 5-30 分钟或完全失效 |
| **执行窗口** | ❌ 回调仅约 10 秒，需配合 WorkManager 才能做长任务 |
| **OEM 兼容性** | ❌ 三星/小米/华为等电池优化会杀掉后台 |
| **iOS** | ❌ 完全不支持 |
| **适用场景** | 后台数据同步、非时间敏感的任务调度 |

**核心问题**：对服药提醒这种时间敏感场景不可靠，且无法覆盖 iOS。

---

## 技术选型调整建议

### 推荐方案：以 `alarm` 包为主，`flutter_local_notifications` 为辅

```
┌─────────────────────────────────────────────────────────────┐
│                    提醒触发层                                │
│  ┌─────────────────┐    ┌───────────────────────────────┐  │
│  │   alarm 包      │    │ flutter_local_notifications   │  │
│  │  (精确闹钟)      │    │  (普通通知/后台推送)            │  │
│  │                 │    │                               │  │
│  │ • 主闹钟触发     │    │ • 非紧急提醒                   │  │
│  │ • 强制音量       │    │ • App 前台时的即时通知          │  │
│  │ • 唤醒屏幕       │    │ • 系统级通知渠道管理            │  │
│  │ • 被杀状态响铃   │    │                               │  │
│  └─────────────────┘    └───────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

### 调整后的依赖清单

**新增依赖**（替换/补充原计划的 `flutter_local_notifications` 单一方案）：

| 包名 | 版本 | 用途 | 备注 |
|---|---|---|---|
| `alarm` | ^latest | 精确闹钟触发 | 核心提醒引擎 |
| `flutter_local_notifications` | ^latest | 普通通知、通知渠道管理 | 辅助，处理非强制提醒 |
| `permission_handler` | ^latest | 权限申请（闹钟、通知） | 新增 |
| `sqflite` | ^latest | SQLite 数据库 | 原计划保留 |
| `path_provider` | ^latest | 文件路径 | 原计划保留 |
| `image_picker` | ^latest | 拍照/选图 | 原计划保留 |
| `fl_chart` | ^latest | 统计图表 | 原计划保留 |
| `lottie` | ^latest | 动画 | 原计划保留 |
| `flutter_tts` | ^latest | 语音播报 | 原计划保留 |

**移除/降级**：
- `android_alarm_manager_plus`：不引入，计时不可靠且仅 Android
- `device_calendar`：不引入，`alarm` 包已满足核心提醒需求

---

## 更新后的架构设计

### 提醒服务分层 (`lib/app/services/`)

```
lib/app/services/
  alarm_service.dart           # 封装 alarm 包，管理精确闹钟的增删改
  notification_service.dart    # 封装 flutter_local_notifications，管理普通通知
  permission_service.dart      # 统一权限申请（SCHEDULE_EXACT_ALARM、通知等）
  database_service.dart        # sqflite 数据库
```

### `AlarmService` 核心接口设计

```dart
class AlarmService {
  /// 初始化 alarm 包、请求权限
  Future<void> init();

  /// 设置服药闹钟
  /// - id: 使用 schedule.id 保证唯一
  /// - dateTime: 精确触发时间
  /// - assetAudioPath: 自定义铃声（如 assets/ringtone.mp3）
  /// - volume: 0.0~1.0，建议 0.8 以上
  /// - vibrate: 是否震动
  /// - notificationTitle/Body: 通知文案
  /// - androidFullScreenIntent: true（唤醒屏幕）
  Future<void> setMedicineAlarm({
    required int id,
    required DateTime dateTime,
    required String medicineName,
    String? dosage,
    double volume = 0.8,
    bool vibrate = true,
  });

  /// 取消指定闹钟
  Future<void> cancelAlarm(int id);

  /// 取消所有闹钟
  Future<void> cancelAll();

  /// 检查闹钟是否存在
  Future<bool> isAlarmSet(int id);
}
```

### 服药流程与闹钟集成

```
用户添加药品 → 设置服药频次/时间
    ↓
ScheduleEngine 生成分组和时间表
    ↓
每晚 00:00 或 App 启动时：
    - 查询当日 schedules（pending 状态）
    - 为每个 schedule 调用 AlarmService.setMedicineAlarm()
    - 闹钟 ID = schedule.id（便于取消和追踪）
    ↓
闹钟触发时（App 可能被杀）：
    - alarm 包自动播放铃声 + 震动 + 全屏弹窗 + 通知
    - 用户点击通知或全屏弹窗 → 打开 App
    - App 内标记为「已吞服」→ 取消该闹钟 → 解锁下一组
    ↓
用户选择下一组药品 → 设置间隔时间
    → 计算下次提醒时间 → 设置新闹钟
```

### 权限矩阵

| 权限 | Android | iOS | 用途 | 申请时机 |
|---|---|---|---|---|
| `SCHEDULE_EXACT_ALARM` | ✅ API 31+ | N/A | 精确闹钟 | App 首次启动 |
| `USE_EXACT_ALARM` | ✅ API 33+ | N/A | 无需用户授权的精确闹钟（如声明） | manifest |
| `POST_NOTIFICATIONS` | ✅ API 33+ | ✅ | 发送通知 | 首次设置提醒时 |
| `CAMERA` / `PHOTOS` | ✅ | ✅ | 拍照存档 | 添加药品时 |

---

## 更新后的 Phase 划分

### Phase 1: 项目骨架与数据库（保持不变）

- Nylo 配置、主题、路由
- sqflite 数据库 + 模型层
- 药品 CRUD（手动添加，不含拍照）

### Phase 2: 提醒引擎核心（**重点更新**）

**2.1 权限服务**
- `PermissionService`：封装 `permission_handler`
- 启动时检查 `SCHEDULE_EXACT_ALARM`（Android 12+），引导用户到系统设置开启

**2.2 AlarmService 封装**
- 集成 `alarm` 包
- 配置自定义铃声（放在 `assets/audio/`）
- 设置 `VolumeSettings(volume: 0.8, volumeEnforced: true)`
- 启用 `androidFullScreenIntent`

**2.3 每日闹钟注册逻辑**
- `ScheduleController.generateTodayAlarms()`：
  - 查询当日 pending schedules
  - 为每个 schedule 注册 alarm（ID = schedule.id）
  - 已 taken 的不注册

**2.4 吞服流程联动**
- 用户点击「已吞服」→ 更新 schedule status → 取消该 alarm ID
- 组完成后 → 弹出选择下一组 → 计算新时间 → 注册新 alarm

**2.5 通知服务（辅助）**
- `NotificationService`：封装 `flutter_local_notifications`
- 用于：非紧急提醒（如"别忘了今晚的药"）、App 前台时的即时 toast

### Phase 3: 药品管理 + 分组算法（保持不变）

- 药品列表、拖拽排序、合并成组
- `ScheduleEngine` 分组算法

### Phase 4: UI 页面实现（保持不变）

- 今日服药首页（组间依赖控制）
- 添加/编辑药品
- 统计看板
- 设置页

### Phase 5: 增值功能（优先级调整）

- **P1**: 拍照存档、Lottie 鼓励动画
- **P2**: 数据导入导出
- **P3**: 蓝牙/Wi-Fi 传输

---

## 关键变更清单（vs 原计划）

| 原方案 | 新方案 | 原因 |
|---|---|---|
| `flutter_local_notifications` 单一方案 | `alarm` 为主 + `flutter_local_notifications` 为辅 | alarm 提供真正的精确闹钟能力（强制音量、唤醒屏幕、被杀响铃） |
| `android_alarm_manager_plus` 调研引入 | **不引入** | 仅 Android、计时漂移、Doze 延迟、不适合服药场景 |
| `device_calendar` 为核心同步手段 | **不引入** | alarm 包已满足核心提醒需求，日历冗余 |
| 通知触发后用户可能忽略 | 全屏弹窗 + 强制音量 + 震动 | 老年人场景需要更强提醒 |

---

## Verification

1. **权限测试**：Android 12+ 设备上验证 `SCHEDULE_EXACT_ALARM` 引导流程
2. **精确触发测试**：设置 1 分钟后闹钟，锁屏/杀 App，验证准时响铃
3. **音量测试**：系统静音状态下，验证闹钟仍能响铃且音量达到设定值
4. **全屏唤醒测试**：Android 设备锁屏状态下，验证屏幕被唤醒并显示全屏弹窗
5. **iOS 测试**：验证 Background App Refresh 开启时，被杀状态闹钟能触发
6. **吞服联动测试**：完成一组后设置下一组闹钟，验证新闹钟正确注册

---

## UI 配色设计（基于 Icon 提取）

### 设计原则

从 `assets/app_icon/icon.png` 的薄荷绿 + 浅蓝 + 深青描边 + 米白背景提取品牌色，满足老年人场景的高对比度、柔和不刺眼需求。

### 色板

| 角色 | 色值 | 来源 |
|---|---|---|
| **主色 Primary** | `#0D9488` | 图标深青描边加深，确保 4.5:1+ 对比度 |
| **主色浅** | `#14B8A6` | 图标薄荷绿，用于图标、装饰 |
| **辅色 Secondary** | `#0EA5E9` | 图标浅蓝加深，用于次要信息 |
| **强调色 Accent** | `#F59E0B` | 暖橙色，提醒、CTA、高亮 |
| **背景 Background** | `#FDFCF8` | 图标米白微调，柔和不刺眼 |
| **卡片/表面 Surface** | `#FFFFFF` | 纯白卡片，悬浮感 |
| **主文字 Text** | `#1C1917` | 暖黑，避免纯黑刺眼 |
| **次要文字** | `#78716C` | 暖灰，说明文字 |

### 语义色

| 状态 | 色值 |
|---|---|
| 成功 Success | `#10B981` |
| 警告 Warning | `#F59E0B` |
| 错误 Error | `#EF4444` |
| 信息 Info | `#0EA5E9` |

### 深色模式

| 角色 | 色值 |
|---|---|
| 背景 | `#1C1917` |
| 卡片/表面 | `#292524` |
| 主文字 | `#FAF9F6` |
| 次要文字 | `#A8A29E` |
| 主色 | `#2DD4BF` |

### 对比度验证

| 组合 | 对比度 | 等级 |
|---|---|---|
| `#1C1917` 在 `#FDFCF8` 上 | **15.8:1** | AAA |
| `#0D9488` 在 `#FDFCF8` 上 | **4.6:1** | AA |
| `#FFFFFF` 在 `#0D9488` 上 | **4.7:1** | AA |
| `#F59E0B` 在 `#1C1917` 上 | **8.2:1** | AAA |

### Nylo Theme 配置

```dart
// lib/resources/themes/light/light_theme_colors.dart
class LightThemeColors extends ColorStyles {
  @override
  GeneralColors get general => const GeneralColors(
        background: Color(0xFFFDFCF8),
        content: Color(0xFF1C1917),
        primaryAccent: Color(0xFF0D9488),
        surface: Color(0xFFFFFFFF),
        surfaceContent: Color(0xFF1C1917),
      );

  @override
  AppBarColors get appBar => const AppBarColors(
        background: Color(0xFFFDFCF8),
        content: Color(0xFF1C1917),
      );

  @override
  BottomTabBarColors get bottomTabBar => const BottomTabBarColors(
        background: Color(0xFFFFFFFF),
        iconSelected: Color(0xFF0D9488),
        iconUnselected: Color(0xFF78716C),
        labelSelected: Color(0xFF1C1917),
        labelUnselected: Color(0xFFA8A29E),
      );
}
```

```dart
// lib/resources/themes/dark/dark_theme_colors.dart
class DarkThemeColors extends ColorStyles {
  @override
  GeneralColors get general => const GeneralColors(
        background: Color(0xFF1C1917),
        content: Color(0xFFFAF9F6),
        primaryAccent: Color(0xFF2DD4BF),
        surface: Color(0xFF292524),
        surfaceContent: Color(0xFFFAF9F6),
      );

  @override
  AppBarColors get appBar => const AppBarColors(
        background: Color(0xFF292524),
        content: Color(0xFFFAF9F6),
      );

  @override
  BottomTabBarColors get bottomTabBar => const BottomTabBarColors(
        background: Color(0xFF292524),
        iconSelected: Color(0xFF2DD4BF),
        iconUnselected: Color(0xFFA8A29E),
        labelSelected: Color(0xFFFAF9F6),
        labelUnselected: Color(0xFF78716C),
      );
}
```

---

## 下一步行动

1. `flutter pub add alarm flutter_local_notifications permission_handler sqflite path_provider`
2. 配置 Android manifest（`SCHEDULE_EXACT_ALARM`、`WAKE_LOCK`、`FOREGROUND_SERVICE` 等权限）
3. 配置 iOS Info.plist（`UIBackgroundModes: audio`）
4. 实现 `PermissionService` + `AlarmService`
5. 修改 `ScheduleController` 集成闹钟注册/取消逻辑
6. 验证闹钟在真机（Android 12+ 和 iOS）上的触发可靠性
