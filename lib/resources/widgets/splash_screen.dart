import 'package:flutter/material.dart';

/// 闪屏页 — 匹配 Open Design android-splash.html
/// 奶油米白背景 + App icon + 品牌名 + 加载动画
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  static MaterialApp app() {
    return MaterialApp(
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDFCF8), // brand-spec: --bg
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App icon
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0D9488).withValues(alpha: 0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/app_icon/icon.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.medication,
                      size: 48,
                      color: Color(0xFF0D9488),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            // 品牌名
            const Text(
              '康服药',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1C1917),
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '用心守护每一次服药',
              style: TextStyle(
                fontSize: 14,
                color: const Color(0xFF1C1917).withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 48),
            // 加载指示器
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: const Color(0xFF0D9488).withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
