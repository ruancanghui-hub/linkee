import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/merge.dart';
import 'package:lianji/features/weekend/store.dart';

class _Disk {
  bool fail = false;
  String raw = '';
  Future<void> write(String value) async {
    if (fail) throw StateError('disk full');
    raw = value;
  }
}

Future<WeekendStore> _pair(
  _Disk disk, {
  bool retained = false,
  bool third = false,
}) async {
  final s = WeekendStore(write: disk.write);
  s.ingest(
    url: 'https://www.xiaohongshu.com/explore/abcd',
    title: '松灯小馆 · 河畔店',
    id: 'A1',
  );
  s.ingest(
    url: 'https://www.dianping.com/shop/abc',
    title: '松灯小馆 · 河畔店',
    id: 'A4',
  );
  if (third) {
    s.ingest(
      url: 'https://www.bilibili.com/video/BV345',
      title: '松灯小馆 · 河畔店',
      id: 'A6',
    );
  }
  for (final p in s.places) {
    p.address = '沿河路 8 号';
  }
  s.places.first.question = '窗位能预订吗？';
  s.deal();
  if (retained) await s.decide(s.current!, Destination.weekend);
  await s.save();
  return s;
}

Future<void> _show(
  WidgetTester t,
  WeekendStore store, {
  bool edit = false,
  bool narrow = false,
}) async {
  t.view.physicalSize = narrow ? const Size(320, 568) : const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      theme: letterTheme(),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(
          textScaler: TextScaler.linear(narrow ? 1.8 : 1),
          disableAnimations: narrow,
        ),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (ctx) => TextButton(
            onPressed: () {
              final target = store.places.first;
              if (edit) {
                managePlace(ctx, store, target);
              } else {
                reviewMerge(ctx, store, target, store.suggestions(target));
              }
            },
            child: const Text('进入'),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  await _tap(t, find.text('进入'));
}

Future<void> _tap(WidgetTester t, Finder target) async {
  if (target.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      target,
      150,
      scrollable: find.byType(Scrollable).first,
    );
  }
  if (target.hitTestable().evaluate().isEmpty) await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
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
  testWidgets(
    'two pending places only become one card after confirmed durable merge',
    (t) async {
      final disk = _Disk();
      final s = await _pair(disk);
      final initial = jsonDecode(disk.raw);
      expect(s.total, 2);
      await _show(t, s);
      expect(find.text('合并后，2 条资料放在一张卡里'), findsOneWidget);
      await _access(t);
      disk.fail = true;
      await _tap(t, find.text('合为一家'));
      expect(find.text('保存失败，请重试'), findsOneWidget);
      expect(s.snapshot(), initial);
      expect(s.total, 2);
      disk.fail = false;
      await _tap(t, find.text('合为一家'));
      expect(find.text('进入'), findsOneWidget);
      final restored = WeekendStore.restore(disk.raw);
      expect(restored.total, 1);
      expect(restored.resolved, isEmpty);
      expect(restored.candidates, isEmpty);
      expect(restored.current!.clipIds, ['A1', 'A4']);
      await restored.undo();
      expect(restored.total, 2);
    },
  );

  testWidgets(
    'a deselected source remains pending after supplementing a retained store',
    (t) async {
      final disk = _Disk();
      final s = await _pair(disk, retained: true, third: true);
      await _show(t, s);
      expect(find.text('合并后仍是 1 家，共 3 条依据'), findsOneWidget);
      await _tap(t, find.byType(Checkbox).last);
      expect(find.text('合并后仍是 1 家，共 2 条依据'), findsOneWidget);
      await _tap(t, find.text('补到这家'));
      expect(s.candidates.single.clipIds, ['A1', 'A4']);
      expect(s.clip('A6')!.pending, isTrue);
      expect(s.owner(s.clip('A6')!), s.current);
      expect(s.clips, hasLength(3));
      await s.undo();
      expect(s.candidates.single.clipIds, ['A1']);
      expect(s.pending, 2);
    },
  );

  testWidgets(
    'back does not suppress suggestions, separate is retryable and durable',
    (t) async {
      final disk = _Disk();
      final s = await _pair(disk, third: true);
      await _show(t, s);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(s.ignoredPairs, isEmpty);
      expect(s.suggestions(s.places.first), hasLength(2));
      await _tap(t, find.text('进入'));
      disk.fail = true;
      await _tap(t, find.text('分开保留'));
      expect(find.text('保存失败，请重试'), findsOneWidget);
      expect(s.ignoredPairs, isEmpty);
      disk.fail = false;
      await _tap(t, find.text('分开保留'));
      final restored = WeekendStore.restore(disk.raw);
      expect(restored.total, 3);
      for (final p in restored.places) {
        expect(restored.suggestions(p), isEmpty);
      }
    },
  );

  testWidgets(
    'edit, validate, rollback and retry with entered text; active fields live through pop',
    (t) async {
      final disk = _Disk();
      final s = WeekendStore(write: disk.write);
      s.ingest(url: '', title: '待补资料', note: '存下的口令');
      s.ingest(url: 'https://www.dianping.com/shop/abc', title: '其他门店');
      await s.save();
      final initial = s.snapshot();
      await _show(t, s, edit: true);
      await _access(t);
      Finder field(String key) => find.byKey(ValueKey(key));
      await t.enterText(field('名称'), '松灯小馆');
      await t.enterText(field('补充网址'), 'https://www.dianping.com/shop/abc');
      await _tap(t, find.text('保存修改'));
      expect(find.text('这条链接已经收藏过了'), findsOneWidget);
      await t.enterText(field('补充网址'), 'https://www.dianping.com/shop/def');
      await t.enterText(field('分店地址'), '北街 6 号');
      await t.enterText(field('为什么想去'), '离剧院近');
      await t.enterText(field('想核实的问题'), '周末开门吗？');
      await _tap(t, find.text('这是个去处'));
      disk.fail = true;
      await _tap(t, find.text('保存修改'));
      expect(s.snapshot(), initial);
      expect(find.text('保存失败，请重试'), findsOneWidget);
      expect(find.text('松灯小馆'), findsOneWidget);
      disk.fail = false;
      await _tap(t, field('名称'));
      await t.tap(find.text('保存修改'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(t.takeException(), isNull);
      await t.pumpAndSettle();
      expect(find.text('进入'), findsOneWidget);
      final restored = WeekendStore.restore(disk.raw);
      expect(restored.places.first.name, '松灯小馆');
      expect(restored.places.first.address, '北街 6 号');
      expect(restored.places.first.destination, isTrue);
      expect(restored.places.first.reason, '离剧院近');
      expect(restored.places.first.question, '周末开门吗？');
      expect(restored.clips.first.url, 'https://www.dianping.com/shop/def');
      expect(restored.clips.first.source, '大众点评');
      expect(restored.clips.first.note, '存下的口令');
      expect(restored.clips.first.edited, isTrue);
      await _tap(t, find.text('进入'));
      await t.enterText(field('名称'), '没保存');
      await t.pageBack();
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(s.places.first.name, '松灯小馆');
    },
  );

  testWidgets(
    'link then unlink only one association and handle failed writes',
    (t) async {
      final disk = _Disk();
      final s = await _pair(disk);
      s.places.last.name = '北街店';
      s.clips.last.title = '两店合集';
      await s.save();
      await _show(t, s, edit: true);
      Future<void> link() async {
        await _tap(t, find.text('关联另一条收藏'));
        await _tap(t, find.text('两店合集'));
      }

      disk.fail = true;
      await link();
      expect(find.text('保存失败，请重试'), findsOneWidget);
      expect(s.places.first.clipIds, ['A1']);
      disk.fail = false;
      await link();
      expect(s.places.first.clipIds, ['A1', 'A4']);
      final before = s.snapshot();
      final detach = find.byKey(const ValueKey('detach-A4'));
      disk.fail = true;
      await _tap(t, detach);
      expect(find.text('保存失败，请重试'), findsOneWidget);
      expect(s.snapshot(), before);
      disk.fail = false;
      await _tap(t, detach);
      expect(s.places.first.clipIds, ['A1']);
      expect(s.places.last.clipIds, ['A4']);
      expect(s.owner(s.clip('A4')!), s.places.last);
      expect(s.clips, hasLength(2));
    },
  );

  testWidgets(
    'split a primary source updates draft only, keeps public version and original links',
    (t) async {
      final disk = _Disk();
      final s = await _pair(disk, retained: true);
      await s.combine(s.candidates.first, [s.places.last]);
      final id = s.candidates.first.id;
      s.drafts.add({
        'week': s.week,
        'ids': [id],
      });
      s.versions.add({
        'snapshot': {'title': '不变', 'version': 1},
      });
      await s.save();
      final before = jsonEncode(s.versions);
      await _show(t, s, edit: true);
      await _tap(t, find.byKey(const ValueKey('detach-A4')));
      expect(find.textContaining('原分享未变'), findsOneWidget);
      final restored = WeekendStore.restore(disk.raw);
      expect(restored.candidates, hasLength(2));
      expect(restored.drafts.single['ids'], hasLength(2));
      expect(jsonEncode(restored.versions), before);
      expect(restored.clips.map((c) => c.url), s.clips.map((c) => c.url));
    },
  );

  for (final edit in [false, true]) {
    testWidgets(
      'narrow screen, large type, reduced motion during ${edit ? "edit" : "review"}',
      (t) async {
        final disk = _Disk();
        final s = await _pair(disk, retained: true);
        await _show(t, s, edit: edit, narrow: true);
        await t.scrollUntilVisible(
          edit ? find.text('关联另一条收藏') : find.byType(Checkbox),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        expect(t.takeException(), isNull);
        await _tap(t, find.text(edit ? '保存修改' : '补到这家'));
        expect(find.text('进入'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
}
