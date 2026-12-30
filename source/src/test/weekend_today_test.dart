import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/lists.dart';
import 'package:lianji/features/weekend/store.dart';
import 'package:lianji/features/weekend/weekend.dart';

Future<void> start(
  WidgetTester t,
  WeekendStore s, {
  bool small = false,
  VoidCallback? retry,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = small ? const Size(320, 640) : const Size(390, 844);
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(t.view.resetPhysicalSize);
  await t.pumpWidget(
    MaterialApp(
      theme: letterTheme(),
      home: WeekendShell(store: s, retry: retry),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(small ? 1.8 : 1),
          disableAnimations: small,
        ),
        child: child!,
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> press(WidgetTester t, String label) async {
  final f = find.text(label).last;
  if (f.hitTestable().evaluate().isEmpty) await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> accessible(WidgetTester t) async {
  await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(t, meetsGuideline(androidTapTargetGuideline));
  await expectLater(t, meetsGuideline(textContrastGuideline));
}

void main() {
  final deck = find.byKey(const ValueKey('swipe-card'));
  testWidgets('当天清完后从设置试抽，滑卡再退出保留真实进度与收藏', (t) async {
    final real = WeekendStore();
    real.ingest(url: 'https://example.org/user');
    real.deal();
    await real.decide(real.current!, Destination.archive);
    final before = real.exportData();
    await start(t, real);
    expect(find.text('今天挑完了'), findsOneWidget);
    await press(t, '收藏');
    await t.tap(find.byTooltip('设置'));
    await t.pumpAndSettle();
    await press(t, '试试抽卡');
    expect(find.text('示例体验 · 不会写入收藏'), findsOneWidget);
    await t.drag(deck, const Offset(135, 0));
    await t.pumpAndSettle();
    expect(find.text('青砖厨房'), findsWidgets);
    await press(t, '退出示例');
    expect(find.text('设置'), findsOneWidget);
    expect(real.exportData(), before);
    expect(real.finished, isTrue);
  });
  testWidgets(
    'first launch → try three → five places → read-only preview → exit without importing samples',
    (t) async {
      final s = WeekendStore();
      await start(t, s);
      expect(find.text('这周末去哪儿？'), findsOneWidget);
      await press(t, '试试抽卡');
      expect(find.text('周五好，小满'), findsOneWidget);
      await press(t, '留到这周末');
      expect(find.text('青砖厨房'), findsWidgets);
      await press(t, '丢弃');
      expect(find.text('橘子餐室'), findsWidgets);
      await press(t, '撤销');
      expect(find.text('青砖厨房'), findsWidgets);
      await press(t, '留到这周末');
      await press(t, '留到这周末');
      expect(find.text('今天挑完了'), findsOneWidget);
      await press(t, '一键成单');
      expect(find.byType(WeekendDraftPage), findsOneWidget);
      await press(t, '发到群里');
      expect(find.byType(WeekendPreview), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('查看朋友看到的内容'),
        230,
        scrollable: find.byType(Scrollable).last,
      );
      await press(t, '查看朋友看到的内容');
      expect(find.byType(WeekendReader), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await t.pageBack();
        await t.pumpAndSettle();
      }
      await press(t, '退出示例');
      expect(s.clips, isEmpty);
      expect(s.drafts, isEmpty);
      expect(s.versions, isEmpty);
      expect(find.text('试试抽卡'), findsOneWidget);
    },
  );

  testWidgets(
    'short drag cancels, right keeps, left trashes, undo stays available after toast expires',
    (t) async {
      final s = WeekendStore.demo();
      await start(t, s);
      Future<void> drag(double dx) async {
        await t.drag(deck, Offset(dx, 0));
        await t.pumpAndSettle();
      }

      await drag(58);
      expect(s.pending, 3);
      await drag(200);
      expect(s.candidates.last.id, 'north');
      await drag(-200);
      expect(s.clip('A8')!.trash, isTrue);
      expect(s.queue, ['tart']);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      await press(t, '撤销上一步');
      expect(s.clip('A8')!.pending, isTrue);
      expect(s.queue, ['noodles', 'tart']);
      await press(t, '收藏');
      await press(t, '清单');
      expect(find.byType(WeekendLists), findsOneWidget);
      await press(t, '今天');
      expect(find.text('青砖厨房'), findsWidgets);
    },
  );

  testWidgets('return prompt dismiss and later both defer, read archives', (
    t,
  ) async {
    final s = WeekendStore.demo();
    await start(t, s);
    Future<void> open() async {
      await t.tapAt(t.getTopLeft(deck) + const Offset(90, 90));
      await t.pumpAndSettle();
      expect(find.text('这家留到周末吗？'), findsOneWidget);
    }

    await open();
    await t.tap(find.byTooltip('关闭'));
    await t.pumpAndSettle();
    expect(s.queue, ['noodles', 'tart', 'north']);
    await open();
    await press(t, '还没看');
    expect(s.queue, ['tart', 'north', 'noodles']);
    expect(s.pending, 3);
    await open();
    await press(t, '看过了，归档');
    expect(s.clip('A5')!.read, isTrue);
    expect(s.clip('A5')!.state, 'archive');
    expect(s.pending, 2);
  });

  testWidgets(
    'paste preserves notes, deduplicates and offers retry after a failed write',
    (t) async {
      var ok = false;
      final s = WeekendStore(
        write: (_) async {
          if (!ok) throw StateError('disk');
        },
      );
      await start(t, s);
      await press(t, '粘贴链接');
      await t.enterText(
        find.byType(TextField),
        '青砖厨房 https://www.dianping.com/shop/1\nhttps://www.dianping.com/shop/1\n无地址的备忘',
      );
      await press(t, '核对链接');
      expect(s.clips, isEmpty);
      expect(find.text('已有'), findsOneWidget);
      await press(t, '存入收藏');
      expect(find.text('保存失败，原文仍在，请重试'), findsOneWidget);
      expect(s.clips, isEmpty);
      ok = true;
      await press(t, '存入收藏');
      expect(s.clips.length, 2);
      expect(s.clips.last.note, '无地址的备忘');
      expect(s.clips.first.title, '青砖厨房');
      expect(deck, findsOneWidget);
    },
  );

  testWidgets('storage initially loading, failure allows retry', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: letterTheme(),
        home: WeekendRoot(
          load: () async => throw StateError('storage unavailable'),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.text('暂时没能读取收藏'), findsOneWidget);
    await press(t, '重试');
    expect(find.text('暂时没能读取收藏'), findsOneWidget);
  });
  testWidgets(
    'extension down leaves existing cards usable and provides retry',
    (t) async {
      var calls = 0;
      final s = WeekendStore.demo();
      await start(t, s, retry: () => calls++);
      await press(t, '有资料暂未同步，点此重试');
      expect(calls, 1);
      await press(t, '留到这周末');
      expect(s.candidates.length, 3);
    },
  );

  testWidgets(
    'large type on narrow display, reduced motion and last-card undo',
    (t) async {
      final s = WeekendStore.demo();
      await start(t, s, small: true);
      for (var i = 0; i < 3; i++) {
        await press(t, '留到这周末');
      }
      expect(s.finished, isTrue);
      expect(find.text('今天挑完了'), findsOneWidget);
      await press(t, '撤销上一步');
      expect(s.current!.id, 'tart');
      expect(t.takeException(), isNull);
    },
  );
  for (final name in ['welcome', 'card', 'finish', 'paste', 'feedback']) {
    testWidgets('$name has labeled large targets and readable contrast', (
      t,
    ) async {
      final h = t.ensureSemantics();
      try {
        final s = ['welcome', 'paste'].contains(name)
            ? WeekendStore()
            : WeekendStore.demo(all: name == 'finish');
        await start(t, s);
        if (name == 'paste') await press(t, '粘贴链接');
        if (name == 'feedback') await press(t, '丢弃');
        await accessible(t);
      } finally {
        h.dispose();
      }
    });
  }
}
