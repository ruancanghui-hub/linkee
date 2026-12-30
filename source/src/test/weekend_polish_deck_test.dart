import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/store.dart';
import 'package:lianji/features/weekend/weekend.dart';

import 'support/quality_harness.dart';

final _deck = find.byKey(const ValueKey('swipe-card'));
Finder _card(String id) =>
    find.descendant(of: _deck, matching: find.byKey(ValueKey(id)));
Finder _label(String text) =>
    find.descendant(of: _deck, matching: find.text(text));
Duration _ms(int n) => Duration(milliseconds: n);

// At exactly the requested duration Flutter has painted the final position.
// Its interpolation simulation resolves the Future on the first tick after it.
Future<void> _finishTick(WidgetTester t) =>
    t.pump(const Duration(microseconds: 1));

Future<WeekendStore> _start(
  WidgetTester t, {
  bool reduced = false,
  WeekendStore? store,
}) async {
  final s = store ?? WeekendStore.demo();
  usePhoneViewport(t, physicalSize: const Size(390, 844), devicePixelRatio: 1);
  await t.pumpWidget(
    MaterialApp(
      theme: letterTheme(),
      home: WeekendShell(store: s),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
    ),
  );
  await t.pumpAndSettle();
  expect(_deck, findsOneWidget);
  return s;
}

void _initial(WeekendStore s) {
  expect(s.queue, ['north', 'noodles', 'tart']);
  expect(s.resolved, isEmpty);
  expect(s.pending, 3);
  expect(s.candidates.map((p) => p.id), ['river', 'courtyard']);
  expect(s.clip('A3')!.pending, isTrue);
  expect(s.canUndo, isFalse);
  expect(_label('01 / 03'), findsOneWidget);
}

double _limit(WidgetTester t) => t.getSize(_deck).width * .28;

Future<TestGesture> _drag(
  WidgetTester t,
  double dx, {
  double dy = 0,
  Offset? from,
}) async {
  final finger = await t.startGesture(from ?? t.getCenter(_deck));
  await finger.moveBy(Offset(dx, dy));
  await t.pump();
  return finger;
}

void _centered(WidgetTester t, String id) {
  expect(
    t.getCenter(_card(id)),
    offsetMoreOrLessEquals(t.getCenter(_deck), epsilon: .001),
  );
}

void main() {
  for (final side in [-1, 1]) {
    testWidgets('方向 $side：低于卡宽 28% 半点复位，高于半点松手才处理', (t) async {
      final s = await _start(t);
      final cue = side > 0 ? '松手保留' : '松手丢弃';
      final below = await _drag(t, side * (_limit(t) - .5));
      expect(_label(cue), findsNothing);
      await below.up();
      await t.pump();
      await t.pump(_ms(80));
      expect(
        (t.getCenter(_card('north')).dx - t.getCenter(_deck).dx) * side,
        inExclusiveRange(0, _limit(t)),
      );
      await t.pump(_ms(80));
      _centered(t, 'north');
      _initial(s);
      await _finishTick(t);
      final above = await _drag(t, side * (_limit(t) + .5));
      expect(_label(cue), findsOneWidget);
      final cueRect = t.getRect(_label(cue));
      expect(cueRect.left, greaterThanOrEqualTo(0));
      expect(cueRect.right, lessThanOrEqualTo(390));
      _initial(s);
      await above.up();
      await t.pump();
      await t.pump(_ms(179));
      _initial(s);
      await t.pump(_ms(1));
      expect(
        (t.getCenter(_card('north')).dx - t.getCenter(_deck).dx) * side,
        greaterThan(t.getSize(_deck).width),
      );
      await _finishTick(t);
      expect(s.queue, ['noodles', 'tart']);
      expect(s.pending, 2);
      expect(s.clip('A3')!.state, side > 0 ? 'saved' : 'trash');
      expect(s.candidates.length, side > 0 ? 3 : 2);
      await t.pumpAndSettle();
      expect(_label('02 / 03'), findsOneWidget);
      _centered(t, 'noodles');
    });
  }

  testWidgets('来回越线只触感一次，换方向提示同步更新，线内放手不改计数', (t) async {
    final s = await _start(t);
    var clicks = 0;
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate' &&
          call.arguments == 'HapticFeedbackType.selectionClick') {
        clicks++;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final origin = t.getCenter(_deck);
    final finger = await _drag(t, _limit(t) + 3);
    expect(clicks, 1);
    expect(_label('松手保留'), findsOneWidget);
    for (final dx in [45.0, -130.0, 135.0, 42.0]) {
      await finger.moveTo(origin + Offset(dx, 0));
      await t.pump();
      _initial(s);
      expect(_label('松手保留'), dx > _limit(t) ? findsOneWidget : findsNothing);
      expect(_label('松手丢弃'), dx < -_limit(t) ? findsOneWidget : findsNothing);
      expect(find.text('这周末已留 2 家'), findsOneWidget);
      expect(clicks, 1);
    }
    await finger.up();
    await t.pumpAndSettle();
    _initial(s);
    _centered(t, 'north');
    expect(clicks, 1);
  });

  testWidgets('快速短甩不越级，斜向和两侧系统边缘不触发处理', (t) async {
    final s = await _start(t);
    await t.fling(_deck, const Offset(76, 0), 6500);
    await t.pumpAndSettle();
    _initial(s);
    for (final (from, delta) in [
      (t.getCenter(_deck), const Offset(127, 100)),
      (Offset(17, t.getCenter(_deck).dy), const Offset(150, 0)),
      (Offset(373, t.getCenter(_deck).dy), const Offset(-150, 0)),
    ]) {
      final finger = await _drag(t, delta.dx, dy: delta.dy, from: from);
      expect(_label('松手保留'), findsNothing);
      expect(_label('松手丢弃'), findsNothing);
      await finger.up();
      await t.pumpAndSettle();
      _initial(s);
      _centered(t, 'north');
      expect(find.text('这家留到周末吗？'), findsNothing);
    }
  });

  testWidgets('照片上 8 点轻移等同点击，超过 8 点横拖后松手不会误开原帖', (t) async {
    final s = await _start(t);
    final start = t.getTopLeft(_deck) + const Offset(75, 95);
    final drag = await _drag(t, 9, from: start);
    await drag.up();
    await t.pumpAndSettle();
    expect(find.text('这家留到周末吗？'), findsNothing);
    _initial(s);
    final tap = await _drag(t, 8, from: start);
    await tap.up();
    await t.pumpAndSettle();
    expect(find.text('这家留到周末吗？'), findsOneWidget);
    _initial(s);
  });

  for (final lifecycle in [false, true]) {
    testWidgets('越线后${lifecycle ? "切到后台" : "指针取消"}，复位且旧手势不能提交', (t) async {
      final s = await _start(t);
      final finger = await _drag(t, 136);
      expect(_label('松手保留'), findsOneWidget);
      if (lifecycle) {
        await sendToBackground(t);
        await bringToForeground(t);
      } else {
        await finger.cancel();
      }
      await t.pump();
      await t.pump(_ms(160));
      _centered(t, 'north');
      expect(_label('松手保留'), findsNothing);
      await _finishTick(t);
      if (lifecycle) {
        await finger.moveBy(const Offset(4, 0));
        await finger.up();
      }
      await t.pumpAndSettle();
      _initial(s);
      _centered(t, 'north');
    });
  }

  testWidgets('按键用 180ms 换卡，连点只处理一次，撤销从原方向返回且不误处理下一张', (t) async {
    final s = await _start(t);
    await t.tap(find.text('丢弃'));
    await t.pump();
    await t.pump(_ms(90));
    final midpoint = t.getCenter(_card('north')).dx;
    expect(midpoint, lessThan(t.getCenter(_deck).dx));
    await t.tap(find.text('丢弃'));
    await t.tap(find.text('留到这周末'));
    await t.pump(_ms(89));
    _initial(s);
    expect(t.getCenter(_card('north')).dx, lessThan(midpoint));
    await t.pump(_ms(1));
    expect(
      t.getCenter(_deck).dx - t.getCenter(_card('north')).dx,
      greaterThan(t.getSize(_deck).width),
    );
    await _finishTick(t);
    expect(s.queue, ['noodles', 'tart']);
    expect(s.clip('A3')!.trash, isTrue);
    await t.pumpAndSettle();
    expect(find.text('松灯小馆 · 北街店已移入废纸篓'), findsOneWidget);
    await t.tap(find.text('撤销'));
    await t.pump();
    await t.pump();
    expect(t.getCenter(_card('north')).dx, lessThan(t.getCenter(_deck).dx));
    await t.tap(find.text('留到这周末'));
    await t.pumpAndSettle();
    _initial(s);
    _centered(t, 'north');
  });

  testWidgets('横拖随手移动，偏转角度不超过 5°，其他手指操作按钮不提交', (t) async {
    final s = await _start(t);
    final finger = await _drag(t, 150);
    final card = _card('north');
    expect(t.getCenter(card).dx - t.getCenter(_deck).dx, closeTo(150, .01));
    final top = t.getTopRight(card) - t.getTopLeft(card);
    expect(top.direction, closeTo(math.pi / 36, .0001));
    await t.tap(find.text('丢弃'));
    await t.pump(_ms(220));
    _initial(s);
    await finger.cancel();
    await t.pumpAndSettle();
    _initial(s);
  });

  testWidgets('减少动态效果时保留提示、跳过移动和旋转，松手和撤销直接切换', (t) async {
    final s = await _start(t, reduced: true);
    final finger = await _drag(t, 150);
    expect(_label('松手保留'), findsOneWidget);
    _centered(t, 'north');
    expect(t.getTopLeft(_card('north')), t.getTopLeft(_deck));
    _initial(s);
    await finger.up();
    await t.pump();
    await t.pump();
    expect(s.candidates.last.id, 'north');
    _centered(t, 'noodles');
    await t.tap(find.text('撤销'));
    await t.pump();
    await t.pump();
    _initial(s);
    _centered(t, 'north');
  });

  testWidgets('350 点卡在 98 点达到保留阈值，松手后可撤销恢复关联和数量', (t) async {
    final s = await _start(t);
    t.view.physicalSize = const Size(380, 844);
    await t.pumpAndSettle();
    expect(t.getSize(_deck).width, 350);
    final before = s.snapshot();
    final finger = await _drag(t, 98);
    expect(_label('松手保留'), findsOneWidget);
    _initial(s);
    await finger.up();
    await t.pumpAndSettle();
    expect(s.candidates.map((p) => p.id), ['river', 'courtyard', 'north']);
    await t.tap(find.text('撤销'));
    await t.pumpAndSettle();
    expect(s.snapshot(), before);
    _centered(t, 'north');
  });

  testWidgets('横拖越线后第二指落到卡片，两指均松开不处理也不打开原帖', (t) async {
    final s = await _start(t);
    final first = await _drag(t, -135);
    final second = await t.startGesture(t.getCenter(_deck));
    await second.moveBy(const Offset(130, 0));
    await second.up();
    await first.up();
    await t.pumpAndSettle();
    _initial(s);
    _centered(t, 'north');
    expect(find.text('这家留到周末吗？'), findsNothing);
  });

  testWidgets('按下留到周末后滑出按钮再松手，既不提交也不触发卡片拖动', (t) async {
    final s = await _start(t);
    final finger = await t.startGesture(t.getCenter(find.text('留到这周末')));
    await finger.moveTo(t.getCenter(_deck));
    await finger.moveBy(const Offset(-130, 0));
    await t.pump();
    expect(_label('松手丢弃'), findsNothing);
    await finger.up();
    await t.pumpAndSettle();
    _initial(s);
    _centered(t, 'north');
  });

  testWidgets('复位进行中切走再回到今天，当前卡不变且无失效的动画回调', (t) async {
    final s = await _start(t);
    final finger = await _drag(t, 72);
    await finger.up();
    await t.pump();
    await t.pump(_ms(50));
    await t.tap(find.text('清单'));
    await t.pumpAndSettle();
    expect(_deck, findsNothing);
    await t.tap(find.text('今天'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    _initial(s);
    _centered(t, 'north');
  });

  testWidgets('合并卡越线先核对影响条数，取消不会修改原件，确认后可整体撤销', (t) async {
    final store = WeekendStore();
    for (final id in ['A2', 'A7']) {
      store.ingest(url: 'https://b23.tv/$id', id: id, title: '巷口小院 · 南门店');
    }
    store.deal();
    await store.combine(store.current!, [store.places.last]);
    final s = await _start(t, store: store);
    final before = s.snapshot();
    final finger = await _drag(t, -125);
    await finger.up();
    await t.pumpAndSettle();
    expect(find.text('本次会一起处理 2 条待整理资料，原有记录保留。'), findsOneWidget);
    expect(s.snapshot(), before);
    await t.tap(find.text('取消'));
    await t.pumpAndSettle();
    expect(s.snapshot(), before);
    _centered(t, s.current!.id);
    await t.tap(find.text('丢弃'));
    await t.pumpAndSettle();
    expect(s.pending, 2);
    await t.tap(find.text('移入废纸篓'));
    await t.pumpAndSettle();
    expect(s.finished, isTrue);
    expect(s.clips.every((clip) => clip.trash), isTrue);
    await t.tap(find.text('撤销上一步'));
    await t.pumpAndSettle();
    expect(s.pending, 2);
    expect(s.current!.clipIds, ['A2', 'A7']);
    expect(_label('01 / 01'), findsOneWidget);
  });

  testWidgets('写盘期间阻止按钮重入，失败完整复位，重试只保存一张', (t) async {
    Completer<void>? write;
    var calls = 0;
    final store = WeekendStore(
      write: (_) async {
        calls++;
        await write?.future;
      },
    );
    for (final name in ['青砖厨房', '橘子餐室']) {
      store.ingest(url: 'https://b23.tv/${store.clips.length}', title: name);
    }
    store.deal();
    await store.save();
    final before = store.snapshot();
    final id = store.current!.id;
    final s = await _start(t, store: store);
    write = Completer<void>();
    final drag = await _drag(t, 140);
    await drag.up();
    await t.pump();
    await t.pump(_ms(180));
    expect(
      t.getCenter(_card(id)).dx - t.getCenter(_deck).dx,
      greaterThan(t.getSize(_deck).width),
    );
    await _finishTick(t);
    expect(calls, 2);
    await t.tap(find.text('丢弃'));
    await t.pump(_ms(220));
    expect(calls, 2);
    expect(find.text('已留到这周末'), findsNothing);
    write.completeError(StateError('disk full'));
    await t.pump();
    await t.pump();
    await t.pump(_ms(160));
    expect(s.snapshot(), before);
    _centered(t, id);
    await t.pumpAndSettle();
    expect(find.text('没能保存，请再试一次'), findsOneWidget);
    write = null;
    await t.tap(find.text('留到这周末'));
    await t.pumpAndSettle();
    expect(calls, 3);
    expect(s.candidates.single.id, id);
    expect(s.pending, 1);
  });
}
