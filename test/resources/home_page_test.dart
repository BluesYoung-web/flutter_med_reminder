import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:flutter_med_reminder/app/models/medicine.dart';
import 'package:flutter_med_reminder/app/services/home_dose_state_machine.dart';
import 'package:flutter_med_reminder/bootstrap/env.g.dart';
import 'package:flutter_med_reminder/bootstrap/providers.dart';
import 'package:flutter_med_reminder/config/app_overlay.dart';
import 'package:flutter_med_reminder/resources/widgets/od/od_confirm_dialog.dart';
import 'package:flutter_med_reminder/resources/widgets/od/od_pill_card.dart';
import 'package:flutter_med_reminder/resources/widgets/od/od_progress_card.dart';

void main() {
  NyTest.init();

  nySetUpAll(() async {
    NyEnvRegistry.register(getter: Env.get);
    AppOverlay.configure();
    await setupApplication(providers);
  });

  Future<void> pumpWithOverlay(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [AppOverlay.observer],
        builder: AppOverlay.materialBuilder,
        home: child,
      ),
    );
    await tester.pumpAndSettle();
  }

  group('OdProgressCard', () {
    nyWidgetTest('shows taken/total schedule count, not percentage', (tester) async {
      await tester.pumpNyWidgetSimple(const OdProgressCard(taken: 2, total: 5));
      expect(find.text('今日服药进度'), findsOneWidget);
      expect(find.text('2/5'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
    });

    nyWidgetTest('handles zero total', (tester) async {
      await tester.pumpNyWidgetSimple(const OdProgressCard(taken: 0, total: 0));
      expect(find.text('0/0'), findsOneWidget);
    });
  });

  group('OdConfirmDialog', () {
    nyWidgetTest('shows title, content, and action labels', (tester) async {
      await tester.pumpNyWidgetSimple(
        const OdConfirmDialog(
          title: '确认服用',
          content: '确认已服用「阿司匹林」？',
          confirmLabel: '确认',
        ),
      );
      expect(find.text('确认服用'), findsOneWidget);
      expect(find.text('确认已服用「阿司匹林」？'), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);
      expect(find.text('确认'), findsOneWidget);
    });

    nyWidgetTest('confirm button pops true', (tester) async {
      bool? result;
      await pumpWithOverlay(
        tester,
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              result = await showOdConfirmDialog(
                title: '确认服用',
                content: '确认？',
                confirmLabel: '确认',
              );
            },
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });
  });

  group('OdPillCard', () {
    final medicine = Medicine(name: '阿司匹林', dosage: '100mg');

    nyWidgetTest('available state shows per-pill confirm, not group confirm', (tester) async {
      await tester.pumpNyWidgetSimple(
        OdPillCard(
          medicine: medicine,
          state: PillInteractState.available,
          onConfirm: () {},
        ),
      );
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.textContaining('整组'), findsNothing);
    });

    nyWidgetTest('taken state shows time label', (tester) async {
      await tester.pumpNyWidgetSimple(
        OdPillCard(
          medicine: medicine,
          state: PillInteractState.taken,
          takenTimeLabel: '🕐 08:05 服用',
        ),
      );
      expect(find.text('🕐 08:05 服用'), findsOneWidget);
    });
  });
}
