# Flutter 国内镜像（pub / 引擎下载，与 .vscode/settings.json 一致）
export PUB_HOSTED_URL ?= https://pub.flutter-io.cn
export FLUTTER_STORAGE_BASE_URL ?= https://storage.flutter-io.cn

# android 产物架构
ANDROID_ABI := android-arm64

# 要修改的应用名称
APP_NAME := 吃药小助手

# 要修改的应用包名
APP_PACKAGE_NAME := com.bluesyoung.chiyaoxiaozhushou

# 图标/启动屏唯一源图（改这一张后执行 make generate-icon）
ICON_SOURCE := assets/app_icon/icon.png
LOGO_DEST := assets/images/logo.png

install:
	@fvm flutter pub get

clean:
	@fvm flutter clean || true

reinstall: clean install

# 编译 Android App Bundle
build-android:
	@echo "编译 Android App Bundle"
	@fvm flutter build appbundle --target-platform $(ANDROID_ABI)

# 获取当前包名
get-package-name:
	@echo "获取当前包名"
	@fvm flutter pub run rename getAppName
	@fvm flutter pub run rename getBundleId

# 设置包名
set-package-name:
	@echo "设置包名"
	@fvm flutter pub run rename setAppName --value "$(APP_NAME)"
	@fvm flutter pub run rename setBundleId --value "$(APP_PACKAGE_NAME)"

# 从 ICON_SOURCE 生成：桌面图标 + 原生启动屏 + 应用内 logo
generate-icon:
	@test -f "$(ICON_SOURCE)" || (echo "缺少源图: $(ICON_SOURCE)" && exit 1)
	@echo "→ 桌面图标 (Android mipmap / iOS AppIcon)"
	@fvm dart run flutter_launcher_icons
	@echo "→ 原生启动屏 (Android launch_background / iOS LaunchScreen)"
	@fvm dart run flutter_native_splash:create
	@echo "→ 应用内 Logo ($(LOGO_DEST))"
	@cp "$(ICON_SOURCE)" "$(LOGO_DEST)"
	@echo "完成。请替换 $(ICON_SOURCE) 后重新执行 make generate-icon"
