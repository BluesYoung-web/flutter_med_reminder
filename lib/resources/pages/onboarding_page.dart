import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/onboarding_controller.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';
import '/resources/pages/add_medicine_page.dart';
import '/resources/pages/navigation_hubs/base/base_navigation_hub.dart';

/// 新手引导流程 — 匹配 Open Design android-onboarding.html
/// 3 步：欢迎 → 个人信息 → 选择添加方式
class OnboardingPage extends NyStatefulWidget<OnboardingController> {
  static RouteView path = ("/onboarding", (_) => OnboardingPage());

  OnboardingPage({super.key}) : super(child: () => _OnboardingPageState());
}

class _OnboardingPageState extends NyPage<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final TextEditingController _nameController = TextEditingController();

  /// [OnboardingController] controller
  OnboardingController get controller => widget.controller;

  @override
  bool get stateManaged => true;

  @override
  get init => () {};

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.general.background,
      body: SafeArea(
        child: Column(
          children: [
            // 顶部：跳过按钮
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 60),
                  // 页码指示器
                  Row(
                    children: List.generate(3, (index) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: index == _currentPage ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: index == _currentPage
                              ? context.color.general.primaryAccent
                              : context.color.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  // 跳过按钮
                  if (_currentPage < 2)
                    TextButton(
                      onPressed: _skipToEnd,
                      child: Text(
                        '跳过',
                        style: TextStyle(fontSize: 14, color: context.color.muted),
                      ),
                    )
                  else
                    const SizedBox(width: 60),
                ],
              ),
            ),
            // 页面内容
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildWelcomePage(context),
                  _buildProfilePage(context),
                  _buildChoicePage(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 第 1 页：欢迎 ──

  Widget _buildWelcomePage(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: context.color.general.primaryAccent.withValues(alpha: 0.15),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Image.asset(
                'assets/app_icon/icon.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    color: context.color.general.primaryAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Icon(Icons.medication, size: 56, color: context.color.general.primaryAccent),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            '欢迎使用康服药',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: context.color.general.content),
          ),
          const SizedBox(height: 12),
          Text(
            '您的贴心用药提醒助手\n让按时服药变得简单、安心',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: context.color.muted, height: 1.6),
          ),
          const SizedBox(height: 48),
          _buildFeatureRow(context, Icons.camera_alt_outlined, '拍照识别药品'),
          const SizedBox(height: 16),
          _buildFeatureRow(context, Icons.alarm_outlined, '智能闹钟提醒'),
          const SizedBox(height: 16),
          _buildFeatureRow(context, Icons.bar_chart_outlined, '可视化服药记录'),
          const SizedBox(height: 60),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _nextPage,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.color.general.primaryAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('开始设置', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow(BuildContext context, IconData icon, String text) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: context.color.general.primaryAccent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: context.color.general.primaryAccent, size: 22),
        ),
        const SizedBox(width: 16),
        Text(text, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: context.color.general.content)),
      ],
    );
  }

  // ── 第 2 页：个人信息 ──

  Widget _buildProfilePage(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('设置个人信息', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: context.color.general.content)),
          const SizedBox(height: 8),
          Text('让我们更好地称呼您', style: TextStyle(fontSize: 15, color: context.color.muted)),
          const SizedBox(height: 40),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: context.color.general.primaryAccent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.person, size: 40, color: context.color.general.primaryAccent),
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _nameController,
            style: const TextStyle(fontSize: 17),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _nextPage(),
            decoration: InputDecoration(
              hintText: '请输入您的昵称',
              hintStyle: TextStyle(fontSize: 17, color: context.color.muted),
              filled: true,
              fillColor: context.color.general.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: context.color.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: context.color.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: context.color.general.primaryAccent, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            ),
          ),
          const SizedBox(height: 48),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _prevPage,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.color.muted,
                    side: BorderSide(color: context.color.border),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('上一步', style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.color.general.primaryAccent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('下一步', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 第 3 页：选择添加方式 ──

  Widget _buildChoicePage(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('开始添加药品', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: context.color.general.content)),
          const SizedBox(height: 8),
          Text('选择一种方式开始', style: TextStyle(fontSize: 15, color: context.color.muted)),
          const SizedBox(height: 40),
          _buildChoiceCard(context, icon: Icons.camera_alt_outlined, title: '拍照添加', subtitle: '拍药品包装，自动识别名称和剂量', onTap: () => _finishOnboarding(goToAdd: true)),
          const SizedBox(height: 16),
          _buildChoiceCard(context, icon: Icons.edit_outlined, title: '手动添加', subtitle: '手动输入药品名称、剂量和频次', onTap: () => _finishOnboarding(goToAdd: true)),
          const SizedBox(height: 16),
          _buildChoiceCard(context, icon: Icons.home_outlined, title: '先看看首页', subtitle: '稍后再添加药品', onTap: () => _finishOnboarding(goToAdd: false)),
          const SizedBox(height: 32),
          TextButton(
            onPressed: _prevPage,
            child: Text('上一步', style: TextStyle(fontSize: 15, color: context.color.muted)),
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceCard(BuildContext context, {required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.color.general.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.color.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: context.color.general.primaryAccent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: context.color.general.primaryAccent, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.color.general.content)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: context.color.muted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: context.color.muted),
          ],
        ),
      ),
    );
  }

  // ── 导航 ──

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _nextPage() {
    _dismissKeyboard();
    if (_currentPage < 2) {
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  void _prevPage() {
    _dismissKeyboard();
    if (_currentPage > 0) {
      _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  void _skipToEnd() {
    _finishOnboarding(goToAdd: false);
  }

  Future<void> _finishOnboarding({required bool goToAdd}) async {
    _dismissKeyboard();
    await controller.completeOnboarding(nickname: _nameController.text);

    if (!mounted) return;

    // 清除引导栈，进入主页，等待路由完成后再跳转添加页
    await Navigator.pushNamedAndRemoveUntil(
      context, BaseNavigationHub.path.$1, (_) => false,
    );

    // 如果用户选择了添加药品，等主页就绪后再跳转
    if (goToAdd && mounted) {
      Navigator.pushNamed(context, AddMedicinePage.path.$1);
    }
  }
}
