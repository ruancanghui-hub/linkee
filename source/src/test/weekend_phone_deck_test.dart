import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/store.dart';
import 'package:lianji/features/weekend/weekend.dart';

import 'support/quality_harness.dart';

final _card = find.byKey(const ValueKey('swipe-card'));
const _click = 'HapticFeedbackType.selectionClick';

Future<List<Object?>> _start(WidgetTester t, WeekendStore store) async {
  usePhoneViewport(t, physicalSize: const Size(1170, 2532));
  t.view.padding = const FakeViewPadding(top: 141, bottom: 102);
  await t.pumpWidget(
    MaterialApp(
      theme: letterTheme().copyWith(platform: TargetPlatform.iOS),
      home: WeekendShell(store: store),
    ),
  );
  await t.pumpAndSettle();
  expect(t.getSize(_card).width, 360);
  final haptics = <Object?>[];
  final messenger = t.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return haptics;
}

Future<WeekendStore> _merged() async {
  final s = WeekendStore();
  for (final id in ['A2', 'A7']) {
    s.ingest(url: 'https://b23.tv/$id', id: id, title: '巷口小院 · 南门店');
  }
  s.deal();
  await s.combine(s.current!, [s.places.last]);
  return s;
}

void main() {
  testWidgets('iPhone 13 示例问候单行完整，太阳位于示例栏和文字之间', (t) async {
    await _start(t, WeekendStore.demo());
    final title = find.text('周五好，小满');
    final heading = t.getRect(title);
    final style = t.widget<Text>(title).style!;
    expect(style.fontSize, inInclusiveRange(31, 33));
    expect(
      heading.height,
      lessThanOrEqualTo(style.fontSize! * style.height! + 1),
    );
    final sun = t.getRect(find.byType(LetterSun));
    expect(
      sun.top,
      greaterThanOrEqualTo(t.getTopLeft(find.byType(SingleChildScrollView)).dy),
    );
    expect(sun.bottom, lessThanOrEqualTo(heading.top));
    expect(
      heading.right,
      lessThanOrEqualTo(
        t
            .getTopLeft(
              find.byWidgetPredicate((w) => w is Art && w.name == 'mascot'),
            )
            .dx,
      ),
    );
  });

  for (final (nickname, scale) in [('周末爱逛小巷的小满', 1.0), ('小满', 2.0)]) {
    testWidgets('问候长昵称或大字可自然折行 $nickname ×$scale', (t) async {
      useTextScale(t, scale);
      await _start(t, WeekendStore.demo()..nickname = nickname);
      final title = find.text('周五好，$nickname');
      final text = t.widget<Text>(title);
      expect(text.maxLines, isNull);
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      expect(
        t.getSize(title).height,
        greaterThan(1.5 * scale * text.style!.fontSize!),
      );
      expect(
        t.getBottomRight(title).dy,
        lessThan(t.getTopLeft(find.text('今天有 3 张卡片等你挑')).dy),
      );
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('多来源拖动越线后确认丢弃，回弹和飞出不重复触感', (t) async {
    final s = await _merged();
    final haptics = await _start(t, s);
    await t.drag(_card, const Offset(-120, 0));
    await t.pumpAndSettle();
    expect(haptics, [_click]);
    expect(s.pending, 2);
    await t.tap(find.text('移入废纸篓'));
    await t.pumpAndSettle();
    expect(s.clips.every((c) => c.trash), isTrue);
    expect(haptics, [_click]);
  });

  testWidgets('多来源拖动取消确认后立即点照片可以打开出处', (t) async {
    final s = await _merged();
    final haptics = await _start(t, s);
    await t.drag(_card, const Offset(-120, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('取消'));
    await t.pumpAndSettle();
    await t.tapAt(t.getTopLeft(_card) + const Offset(75, 95));
    await t.pumpAndSettle();
    expect(find.text('查看哪条依据？'), findsOneWidget);
    expect(haptics, [_click]);
    expect(s.pending, 2);
  });

  testWidgets('换卡过程中按下的按钮，换卡后抬起不处理下一张', (t) async {
    final s = WeekendStore.demo();
    final haptics = await _start(t, s);
    await t.tap(find.text('留到这周末'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 90));
    final second = await t.startGesture(t.getCenter(find.text('丢弃')));
    await t.pumpAndSettle();
    expect(s.queue, ['noodles', 'tart']);
    await second.up();
    await t.pumpAndSettle();
    expect(s.queue, ['noodles', 'tart']);
    expect(haptics, [_click]);
  });

  testWidgets('按住卡片再用第二指点击按钮，第一指不会继续滑动下一张', (t) async {
    final s = WeekendStore.demo();
    final haptics = await _start(t, s);
    final finger = await t.startGesture(t.getCenter(_card));
    await t.tap(find.text('留到这周末'));
    await t.pumpAndSettle();
    await finger.moveBy(const Offset(-140, 0));
    await finger.up();
    await t.pumpAndSettle();
    expect(s.queue, ['noodles', 'tart']);
    expect(haptics, [_click]);
  });

  testWidgets('越线取消后新手势再越线，触感各一次且仅第二次写入', (t) async {
    final s = WeekendStore.demo();
    final haptics = await _start(t, s);
    final finger = await t.startGesture(t.getCenter(_card));
    await finger.moveBy(const Offset(101, 0));
    await t.pump();
    expect(haptics, [_click]);
    await finger.cancel();
    await t.pumpAndSettle();
    expect(s.pending, 3);
    await t.drag(_card, const Offset(-101, 0));
    await t.pumpAndSettle();
    expect(haptics, [_click, _click]);
    expect(s.clip('A3')!.trash, isTrue);
    expect(s.pending, 2);
  });

  testWidgets('写入失败回弹后可点原帖，再从返回面板直接重试一次', (t) async {
    var writes = 0;
    final s = WeekendStore(
      demoMode: true,
      write: (_) async {
        if (++writes == 2) throw StateError('disk full');
      },
    );
    s.ingest(url: 'https://b23.tv/A2', id: 'A2', title: '巷口小院');
    s.deal();
    await s.save();
    final before = s.snapshot();
    final haptics = await _start(t, s);
    await t.drag(_card, const Offset(120, 0));
    await t.pumpAndSettle();
    expect(s.snapshot(), before);
    expect(writes, 2);
    expect(haptics, [_click]);
    await t.tapAt(t.getTopLeft(_card) + const Offset(75, 95));
    await t.pumpAndSettle();
    expect(find.text('这家留到周末吗？'), findsOneWidget);
    await t.tap(find.text('留到这周末').last);
    await t.pumpAndSettle();
    expect(writes, 3);
    expect(s.pending, 0);
    expect(s.clip('A2')!.state, 'saved');
    expect(haptics, [_click, _click]);
  });

  for (final (size, scale, demo) in [
    (const Size(390, 844), 1.0, false),
    (const Size(390, 844), 1.0, true),
    (const Size(320, 568), 2.0, true),
  ]) {
    testWidgets('完成页 ${size.width}pt ×$scale 示例=$demo，标题独立、撤销清晰且可用', (t) async {
      final s = demo ? WeekendStore.demo() : WeekendStore();
      if (!demo) {
        for (var i = 0; i < 3; ++i) {
          s.ingest(url: 'https://b23.tv/p$i', title: '小院餐厅 $i');
        }
        s.deal();
      }
      while (s.current != null) {
        await s.decide(s.current!, Destination.trash);
      }
      usePhoneViewport(t, physicalSize: size * 3);
      t.view.padding = const FakeViewPadding(top: 141, bottom: 102);
      useTextScale(t, scale);
      await t.pumpWidget(
        MaterialApp(
          theme: letterTheme().copyWith(platform: TargetPlatform.iOS),
          home: WeekendShell(store: s),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);
      final title = find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.text('今天'),
      );
      final art = find.byWidgetPredicate((w) => w is Art && w.name == 'done');
      final sun = find.byType(LetterSun);
      final heading = t.getRect(title);
      expect(heading.top, greaterThanOrEqualTo(47));
      expect(heading.right, lessThan(t.getTopLeft(sun).dx));
      expect(heading.bottom, lessThanOrEqualTo(t.getTopLeft(art).dy));
      expect(t.getBottomRight(sun).dy, lessThanOrEqualTo(t.getTopLeft(art).dy));
      final label = find.text('撤销上一步');
      final undo = find.ancestor(
        of: label,
        matching: find.bySubtype<TextButton>(),
      );
      final style = DefaultTextStyle.of(t.element(label)).style;
      expect(style.color, ink);
      expect(style.fontSize, greaterThanOrEqualTo(17));
      expect(t.getSize(undo).height, greaterThanOrEqualTo(48));
      if (scale > 1) {
        await t.ensureVisible(undo);
        await t.pumpAndSettle();
      }
      expect(
        t.getBottomRight(undo).dy,
        lessThanOrEqualTo(t.getTopLeft(find.text('清单')).dy),
      );
      expect(
        t.getBottomRight(undo).dy,
        lessThanOrEqualTo(
          t.getBottomRight(find.byType(SingleChildScrollView)).dy,
        ),
      );
      expect(label.hitTestable(), findsOneWidget);
      await t.tap(label);
      await t.pumpAndSettle();
      expect(s.pending, 1);
      expect(_card, findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
