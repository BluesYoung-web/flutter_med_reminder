# 服药提醒

一款专为老年人设计的 Flutter 服药提醒应用，基于 [Nylo](https://nylo.dev) 微框架构建。

## 功能特性

- **药品管理** — 添加、编辑、删除药品，支持拍照存档和 OCR 自动识别药品信息
- **智能分组** — 根据服药时间自动将药品分组，组间有依赖控制，必须按顺序服用
- **精确提醒** — 使用系统级闹钟，App 被杀、锁屏状态下仍能强制响铃 + 震动 + 唤醒屏幕
- **语音播报** — TTS 语音播报药品名称和服用剂量
- **进度追踪** — 今日服药进度可视化，已服/未服一目了然
- **历史统计** — 图表展示服药记录，便于回顾和复诊时参考
- **深色模式** — 高对比度配色，兼顾视力不佳的老年用户

## 技术栈

| 功能 | 依赖包 |
|---|---|
| 框架 | [nylo_framework](https://pub.dev/packages/nylo_framework) 7.x |
| 精确闹钟 | [alarm](https://pub.dev/packages/alarm) |
| 本地通知 | [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) |
| 数据库 | [sqflite](https://pub.dev/packages/sqflite) |
| 语音播报 | [flutter_tts](https://pub.dev/packages/flutter_tts) |
| OCR 识别 | [google_mlkit_text_recognition](https://pub.dev/packages/google_mlkit_text_recognition) |
| 图表 | [fl_chart](https://pub.dev/packages/fl_chart) |
| 动画 | [lottie](https://pub.dev/packages/lottie) |
| 拍照 | [image_picker](https://pub.dev/packages/image_picker) |

## 项目结构

```
lib/
├── app/
│   ├── controllers/      # 页面控制器（Nylo MVC）
│   ├── models/           # 数据模型（Medicine、Schedule、ScheduleGroup 等）
│   ├── services/         # 业务服务层
│   │   ├── alarm_service.dart          # 精确闹钟封装
│   │   ├── notification_service.dart   # 通知管理
│   │   ├── database_service.dart       # SQLite 数据库
│   │   ├── schedule_engine.dart        # 服药分组算法
│   │   ├── ocr_service.dart            # 药品包装 OCR
│   │   └── permission_service.dart     # 权限申请
│   └── networking/       # API 服务层
├── resources/
│   ├── pages/            # 页面（首页、药品列表、添加药品等）
│   ├── themes/           # 主题配置（浅色/深色）
│   └── widgets/          # 可复用组件
├── routes/               # 路由配置
├── config/               # 应用配置
└── bootstrap/            # 启动引导
```

## 快速开始

### 环境要求

- Flutter >= 3.24.0
- Dart ^3.10.7

### 运行

```bash
# 克隆项目
git clone <仓库地址>
cd flutter_med_reminder

# 安装依赖
flutter pub get

# 运行（需连接设备或模拟器）
flutter run
```

## 核心设计

### 提醒触发机制

```
用户添加药品 → 设置服药频次/时间
    ↓
ScheduleEngine 自动生成分组和时间表
    ↓
每日 00:00 / App 启动时：
    - 查询当日待服药组
    - 为每组注册系统闹钟（alarm 包）
    - 已服用组不再提醒
    ↓
闹钟触发（即使 App 被杀死）：
    - 强制响铃 + 震动 + 全屏弹窗唤醒屏幕
    - 用户打开 App → 点击「确认已服用」
    - 解锁下一组药品
```

### 权限说明

| 权限 | Android | iOS | 用途 |
|---|---|---|---|
| `SCHEDULE_EXACT_ALARM` | API 31+ | — | 设置精确闹钟 |
| `POST_NOTIFICATIONS` | API 33+ | ✅ | 发送提醒通知 |
| `CAMERA` / `PHOTOS` | ✅ | ✅ | 拍照存档药品 |

## 开发计划

详见 [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)，包含：
- 闹钟库调研与技术选型（`alarm` vs `android_alarm_manager_plus`）
- 架构分层设计（AlarmService / NotificationService / DatabaseService）
- UI 配色方案（老年人高对比度友好）

## 脚本命令

```bash
# 安装依赖
make install

# 生成图标 + 原生启动屏 + 应用内 Logo
make generate-icon

# 编译 Android App Bundle
make build-android

# 设置应用名称和包名
make set-package-name
```

## License

MIT
