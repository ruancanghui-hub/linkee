import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' show Get, GetResetExt;
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:lianji/core/services/incoming_share_coordinator.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/library.dart';
import 'package:lianji/features/weekend/lists.dart';
import 'package:lianji/features/weekend/store.dart';
import 'package:lianji/features/weekend/today.dart';
import 'package:lianji/features/weekend/weekend.dart';

import 'support/quality_harness.dart';

void main() {
  testWidgets('应用已经在前台时收到组件链接，收起设置且只消费一次', (t) async {
    usePhoneViewport(t, physicalSize: const Size(1170, 2532));
    const channel = MethodChannel('com.nightelf.lianji/share');
    final messenger = t.binding.defaultBinaryMessenger;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    var tapped = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'takeWidgetTap') {
        final value = tapped;
        tapped = false;
        return value;
      }
      return null;
    });
    final coordinator = IncomingShareCoordinator.instance;
    final previous = ReceiveSharingIntent.instance;
    ReceiveSharingIntent.setMockValues(
      initialMedia: const [],
      mediaStream: const Stream.empty(),
    );
    addTearDown(() {
      coordinator.dispose();
      ReceiveSharingIntent.instance = previous;
      messenger.setMockMethodCallHandler(channel, null);
      Get.reset();
    });
    try {
      await coordinator.init();
      await t.pumpWidget(
        MaterialApp(
          theme: letterTheme(),
          home: WeekendRoot(load: () async => WeekendStore.demo()),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('收藏'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('设置'));
      await t.pumpAndSettle();
      expect(find.text('隐私与显示'), findsOneWidget);
      tapped = true;
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(const MethodCall('weekendWidgetOpened')),
        (_) {},
      );
      await t.pumpAndSettle();
      expect(tapped, isFalse);
      expect(find.byType(WeekendToday), findsOneWidget);
      expect(find.text('隐私与显示'), findsNothing);
      await t.tap(find.text('收藏'));
      await t.pumpAndSettle();
      coordinator.notifyRefreshed();
      await t.pumpAndSettle();
      expect(find.byType(WeekendLibrary), findsOneWidget);
    } finally {
      await t.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    }
  });
  testWidgets('同一批分享既有新链接又有重复链接，回执同时提示两种结果', (t) async {
    usePhoneViewport(t, physicalSize: const Size(1170, 2532));
    const channel = MethodChannel('com.nightelf.lianji/share');
    const first = 'https://example.org/first';
    final store = WeekendStore()..ingest(url: first);
    final messenger = t.binding.defaultBinaryMessenger;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'weekendPending') {
        return [
          {'id': 'seen', 'url': first, 'duplicate': 'true'},
          {'id': 'new', 'url': 'https://example.org/next'},
        ];
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      Get.reset();
    });
    try {
      await t.pumpWidget(
        MaterialApp(
          theme: letterTheme(),
          home: WeekendRoot(load: () async => store),
        ),
      );
      await t.pumpAndSettle();
      expect(store.clips, hasLength(2));
      expect(find.text('已暂存 1 条，其余链接已存过'), findsOneWidget);
      expect(find.text('查看重复项'), findsOneWidget);
    } finally {
      await t.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    }
  });
  for (final done in [false, true]) {
    testWidgets('小组件回执晚于首帧，仍自动跳到${done ? "清单" : "今天"}，正常回前台保留原页', (t) async {
      usePhoneViewport(t, physicalSize: const Size(1170, 2532));
      const channel = MethodChannel('com.nightelf.lianji/share');
      final messenger = t.binding.defaultBinaryMessenger;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final reply = Completer<bool>();
      bool delay = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'takeWidgetTap') {
          if (delay) return reply.future;
          return false;
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
        Get.reset();
      });
      try {
        await t.pumpWidget(
          MaterialApp(
            theme: letterTheme(),
            home: WeekendRoot(load: () async => WeekendStore.demo(all: done)),
          ),
        );
        await t.pumpAndSettle();
        await t.tap(find.text('收藏'));
        await t.pumpAndSettle();
        IncomingShareCoordinator.instance.notifyRefreshed();
        await t.pumpAndSettle();
        expect(find.byType(WeekendLibrary), findsOneWidget);
        delay = true;
        IncomingShareCoordinator.instance.notifyRefreshed();
        await t.pumpAndSettle();
        expect(t.binding.hasScheduledFrame, isFalse);
        reply.complete(true);
        await t.idle();
        expect(t.binding.hasScheduledFrame, isTrue, reason: '不应依赖用户再触摸一次才执行跳转');
        await t.pumpAndSettle();
        expect(find.byType(done ? WeekendLists : WeekendToday), findsOneWidget);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }
}
