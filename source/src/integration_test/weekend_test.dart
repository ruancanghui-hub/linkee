import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lianji/main.dart' as app;
import 'package:lianji/features/weekend/native_bridge.dart';
import 'package:lianji/features/weekend/lists.dart';
import 'package:lianji/features/weekend/weekend.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/frame_probe.dart';
import 'support/launch_probe.dart';

/// Run on a clean test device. Use memory-only preferences for the consent flow.
/// The demo never creates shares or changes the application's actual collection.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Cold start and three independent weekend invitations', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final timer = LaunchProbe.start();
    await app.main();
    await timer.waitForFirstScreen(t, find.text('同意并继续'));
    Future<void> press(String label) async {
      final f = find.text(label).last;
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await press('同意并继续');
    await settleFor(t, const Duration(seconds: 2));
    expect(find.byType(WeekendRoot), findsOneWidget);
    expect(find.text('有资料暂未同步，点此重试'), findsNothing);
    expect(await WeekendNative.pending(), isEmpty);
    final frame = FrameProbe(t);
    for (var i = 1; i <= 3; i++) {
      await frame.measure('抽卡$i', () async {
        await press('试试抽卡');
        for (var j = 0; j < 3; j++) {
          await press('留到这周末');
        }
        expect(find.text('今天挑完了'), findsOneWidget);
      });
      await frame.measure('成单$i', () async {
        await press('一键成单');
        expect(find.byType(WeekendDraftPage), findsOneWidget);
        await press('发到群里');
        expect(find.byType(WeekendPreview), findsOneWidget);
        await t.scrollUntilVisible(
          find.text('查看朋友看到的内容'),
          230,
          scrollable: find.byType(Scrollable).last,
        );
        await press('查看朋友看到的内容');
        expect(find.byType(WeekendReader), findsOneWidget);
        expect(find.text('看依据 · 3'), findsOneWidget);
      });
      for (var k = 0; k < 3; k++) {
        final back = find.byType(BackButton);
        expect(back, findsOneWidget);
        await t.tap(back);
        await t.pumpAndSettle();
      }
      await press('退出示例');
      expect(find.text('试试抽卡'), findsOneWidget);
    }
    frame.reportTotal();
  });
}
