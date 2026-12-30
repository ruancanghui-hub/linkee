import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/intake.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/store.dart';

Future<BuildContext> _open(WidgetTester t, {bool reduced = false}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(390, 844);
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: letterTheme(),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: const Scaffold(body: Text('返回入口')),
    ),
  );
  return t.element(find.text('返回入口'));
}

Future<void> _tap(WidgetTester t, String label) async {
  final finder = find.text(label);
  await t.ensureVisible(finder);
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pumpAndSettle();
}

Future<void> _access(WidgetTester t) async {
  final semantics = t.ensureSemantics();
  try {
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(t, meetsGuideline(textContrastGuideline));
  } finally {
    semantics.dispose();
  }
}

void main() {
  testWidgets('粘贴八条链接，逐组核对八、六、五个候选，保留不同分店和全部原件', (t) async {
    final ctx = await _open(t);
    final s = WeekendStore();
    final result = pasteLinks(ctx, s);
    await t.pumpAndSettle();
    const names = [
      '松灯小馆 · 河畔店',
      '巷口小院 · 南门店',
      '松灯小馆 · 北街店',
      '松灯小馆 · 河畔店',
      '橘子餐室',
      '松灯小馆 · 河畔店',
      '巷口小院 · 南门店',
      '青砖厨房',
    ];
    await t.enterText(
      find.byType(TextField),
      [
        for (final (i, n) in names.indexed) '$n https://b23.tv/test$i',
      ].join('\n'),
    );
    await _tap(t, '核对链接');
    expect(find.text('找到 8 条链接'), findsOneWidget);
    expect(s.clips, isEmpty);
    await _access(t);
    await _tap(t, '1. 松灯小馆 · 河畔店');
    expect(find.text('松灯小馆 · 河畔店 https://b23.tv/test0'), findsOneWidget);
    await _tap(t, '关闭');
    await _tap(t, '一键成单');
    expect(find.text('8 条链接 · 8 个候选'), findsOneWidget);
    await _access(t);
    await _tap(t, '确认合并');
    expect(find.text('8 条链接 · 6 个候选'), findsOneWidget);
    expect(find.text('已合并 · 3 条依据'), findsOneWidget);
    await _tap(t, '确认合并');
    final places = (await result)!;
    expect(places, hasLength(5));
    expect(places.map((p) => p.clipIds.length), [3, 2, 1, 1, 1]);
    expect(places[2].name, '松灯小馆 · 北街店');
    expect(s.clips, hasLength(8));
  });

  testWidgets('核对时可退回编辑，取消不保存原文或创建清单', (t) async {
    final ctx = await _open(t);
    var writes = 0;
    final store = WeekendStore(
      write: (_) async {
        writes++;
      },
    );
    final result = pasteLinks(ctx, store);
    await t.pumpAndSettle();
    const raw = '巷口小院 · 南门店 https://b23.tv/abc\n私人备忘';
    await t.enterText(find.byType(TextField), raw);
    await _tap(t, '核对链接');
    expect(find.text('找到 1 条链接'), findsOneWidget);
    expect(find.text('待补资料'), findsOneWidget);
    await _tap(t, '编辑');
    expect(find.text(raw), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(await result, isNull);
    expect(writes, 0);
    expect(store.clips, isEmpty);
    expect(store.drafts, isEmpty);
  });

  for (final reduced in [false, true]) {
    testWidgets('补入资料写盘后收合，减少动态效果=$reduced', (t) async {
      final ctx = await _open(t, reduced: reduced);
      final s = WeekendStore();
      for (final i in [1, 2]) {
        s.ingest(url: 'https://b23.tv/$i', title: '松灯小馆 · 河畔店', image: 'river');
      }
      s.deal();
      await s.decide(s.current!, Destination.weekend);
      final first = s.candidates.single;
      final panel = find.byKey(
        ValueKey('merge-${s.suggestions(first).single.id}'),
      );
      final result = reviewMerge(ctx, s, first, s.suggestions(first));
      await t.pumpAndSettle();
      expect(find.text('新存的 1 条'), findsOneWidget);
      await _access(t);
      await t.tap(find.text('补到这家'));
      await t.pump();
      await t.pump();
      if (!reduced) {
        final height = t.getSize(panel).height;
        expect(find.text('正在保存'), findsOneWidget);
        await t.pump(const Duration(milliseconds: 110));
        expect(find.text('正在保存'), findsOneWidget);
        expect(t.getSize(panel).height, inExclusiveRange(0, height));
      } else {
        expect(find.text('返回入口'), findsOneWidget);
      }
      await t.pumpAndSettle();
      expect(await result, isTrue);
      expect(s.candidates.single.clipIds, hasLength(2));
    });
  }
}
