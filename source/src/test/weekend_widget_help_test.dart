import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/library.dart';
import 'package:lianji/features/weekend/store.dart';

import 'support/quality_harness.dart';

void main() {
  const channel = MethodChannel('com.nightelf.lianji/share');
  const check = 'weekendWidgetInstalled';
  const refresh = 'weekendWidgetRefresh';
  final calls = <MethodCall>[];

  Future<void> open(
    WidgetTester tester,
    Future<bool?> Function() reply, {
    bool demo = false,
    TargetPlatform platform = TargetPlatform.iOS,
    bool refreshFails = false,
  }) async {
    usePhoneViewport(tester);
    calls.clear();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == check) return reply();
      if (refreshFails) throw PlatformException(code: 'failed');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    debugDefaultTargetPlatformOverride = platform;
    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: letterTheme(),
          home: WeekendSettings(
            store: demo ? WeekendStore.demo() : WeekendStore(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      if (!demo && platform == TargetPlatform.iOS) {
        await tester.tap(find.text('桌面小组件'));
        await tester.pumpAndSettle();
        expect(calls.single.method, check);
        expect(calls.single.arguments, isNull);
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  testWidgets('iOS 未添加时点开才查询，加载完成后提供两种添加方法', (tester) async {
    final result = Completer<bool?>();
    await open(tester, () => result.future);
    expect(find.text('正在检查小组件…'), findsOneWidget);
    result.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('尚未添加小组件'), findsOneWidget);
    expect(find.textContaining('长按主屏幕上的「链记」图标'), findsOneWidget);
    expect(find.textContaining('搜索「链记」或「周末来信」'), findsOneWidget);
    expect(find.text('请求刷新'), findsNothing);
    final handle = tester.ensureSemantics();
    try {
      await expectAccessibilityGuidelines(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    } finally {
      handle.dispose();
    }
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();
    expect(calls, hasLength(1));
  });

  testWidgets('系统无法查询时不误报为未添加，仍能阅读指南', (tester) async {
    await open(
      tester,
      () async => throw PlatformException(code: 'unavailable'),
    );
    expect(find.text('暂时无法确认是否已添加'), findsOneWidget);
    expect(find.textContaining('搜索「链记」或「周末来信」'), findsOneWidget);
    expect(find.text('请求刷新'), findsNothing);
  });

  for (final fails in [false, true]) {
    testWidgets('已添加时只在主动点击后请求系统刷新，失败状态 $fails', (tester) async {
      await open(tester, () async => true, refreshFails: fails);
      expect(find.text('已添加小组件'), findsOneWidget);
      expect(find.textContaining('智能叠放'), findsOneWidget);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await tester.tap(find.text('请求刷新'));
        await tester.pumpAndSettle();
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
      expect(calls.map((call) => call.method), [check, refresh]);
      expect(calls.last.arguments, isNull);
      expect(
        find.text(fails ? '暂时无法请求刷新，请稍后重试' : '已请求刷新，实际更新时间由系统决定'),
        findsOneWidget,
      );
    });
  }

  for (final demo in [false, true]) {
    testWidgets('${demo ? "示例模式" : "非 iOS"}不显示入口也不读取配置', (tester) async {
      await open(
        tester,
        () async => true,
        demo: demo,
        platform: demo ? TargetPlatform.iOS : TargetPlatform.android,
      );
      expect(find.text('桌面小组件'), findsNothing);
      expect(calls, isEmpty);
    });
  }
}
