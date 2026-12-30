import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/library.dart';
import 'package:lianji/features/weekend/lists.dart';
import 'package:lianji/features/weekend/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(
  WidgetTester t,
  WeekendStore s, {
  bool settings = false,
  double scale = 1,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = Size(scale > 1 ? 320 : 390, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      theme: letterTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: child!,
      ),
      home: settings
          ? WeekendSettings(store: s)
          : Scaffold(
              body: Paper(child: WeekendLibrary(store: s)),
            ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder finder) async {
  if (finder.hitTestable().evaluate().isEmpty) await t.ensureVisible(finder);
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('可按分店搜索，按时间与来源交叉筛选', (t) async {
    final s = WeekendStore.demo(all: true);
    s.ingest(
      url: 'https://b23.tv/old',
      title: '过去的剧院',
      created: s.now.subtract(const Duration(days: 10)),
    );
    await _pump(t, s);
    await t.enterText(find.byType(TextField), '松灯');
    await t.pumpAndSettle();
    expect(find.text('松灯小馆 · 北街店'), findsOneWidget);
    expect(find.text('松灯小馆 · 河畔店'), findsWidgets);
    expect(find.text('巷口小院 · 南门店'), findsNothing);
    await _tap(t, find.byTooltip('清除搜索'));
    await _tap(t, find.byTooltip('筛选时间和来源'));
    await _tap(t, find.widgetWithText(ChoiceChip, 'B站'));
    await _tap(t, find.widgetWithText(ChoiceChip, '今天'));
    await _tap(t, find.text('应用筛选'));
    expect(find.text('松灯小馆 · 北街店'), findsOneWidget);
    expect(find.text('过去的剧院'), findsNothing);
    expect(find.text('B站'), findsNWidgets(2));
  });

  testWidgets('25 条批量归档和撤销只影响原有三张今日卡', (t) async {
    final s = WeekendStore();
    for (var i = 0; i < 25; i++) {
      s.ingest(url: 'https://b23.tv/abc$i', title: '第 $i 家店');
    }
    s.deal();
    final before = [...s.queue];
    await _pump(t, s);
    await _tap(t, find.text('多选'));
    await _tap(t, find.text('全选'));
    await _tap(t, find.text('处理 25 条'));
    await _tap(t, find.text('归档'));
    expect(s.clips.where((c) => c.state == 'archive'), hasLength(25));
    expect(s.resolved, hasLength(3));
    expect(s.total, 3);
    await _tap(t, find.text('撤销'));
    expect(s.pending, 25);
    expect(s.queue, before);
    expect(s.resolved, isEmpty);
  });

  testWidgets('分别从归档与废纸篓恢复，保留原件', (t) async {
    final s = WeekendStore();
    final a = s.ingest(url: 'https://b23.tv/abc1', title: '河畔小馆')
      ..state = 'archive';
    final b = s.ingest(url: 'https://b23.tv/abc2', title: '青砖厨房')
      ..state = 'trash';
    s.deal();
    await _pump(t, s);
    for (final (label, item) in [('已归档', a), ('废纸篓', b)]) {
      await _tap(t, find.text(label).first);
      await _tap(t, find.text(item.title));
      await _tap(t, find.text('恢复到收藏'));
      expect(item.pending, isTrue);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    }
    await _tap(t, find.text('全部'));
    expect(find.text(a.title), findsOneWidget);
    expect(find.text(b.title), findsOneWidget);
  });

  testWidgets('删除前列出清单和生效分享，取消不删除，确认不撤回链接', (t) async {
    final s = WeekendStore.demo(all: true);
    final target = s.clip('A3')!..state = 'trash';
    final draft = newWeekendDraft(s, s.candidates);
    s.drafts.add(draft);
    s.versions.add({
      'id': 'v1',
      'key': 'do-not-export',
      'draftId': draft['id'],
      'clipIds': [target.id],
      'expires': s.now.add(const Duration(days: 7)).toIso8601String(),
      'snapshot': {'title': '吃饭去哪', 'version': 1},
      'revoked': false,
    });
    expect(s.exportData(), isNot(contains('do-not-export')));
    expect(jsonDecode(s.exportData())['drafts'], hasLength(1));
    await _pump(t, s, settings: true);
    await _tap(t, find.text('清空废纸篓'));
    expect(find.textContaining('周六晚饭'), findsOneWidget);
    expect(find.textContaining('吃饭去哪'), findsOneWidget);
    expect(find.text('管理分享链接，先去撤回'), findsOneWidget);
    await _tap(t, find.text('取消'));
    expect(s.clip('A3'), isNotNull);
    await _tap(t, find.text('清空废纸篓'));
    await _tap(t, find.text('确认永久删除'));
    expect(s.clip('A3'), isNull);
    expect(draft['ids'], isNot(contains('north')));
    expect(s.versions.single['revoked'], isFalse);
  });

  testWidgets('空收藏可进入设置和示例，封面及自动补全独立开关', (t) async {
    final s = WeekendStore();
    await _pump(t, s);
    expect(find.text('看看示例'), findsOneWidget);
    expect(find.text('学习路线'), findsOneWidget);
    await _tap(t, find.byTooltip('设置'));
    await _tap(t, find.text('小组件显示封面'));
    expect(s.showCover, isTrue);
    await _tap(t, find.text('自动补全资料'));
    expect(s.enrich, isFalse);
    await _tap(t, find.text('允许补全'));
    expect(s.enrich, isTrue);
    await _tap(t, find.text('自动补全资料'));
    expect(s.enrich, isFalse);
    await _tap(t, find.text('昵称'));
    await t.enterText(find.byType(TextFormField), '小满');
    await _tap(t, find.text('保存昵称'));
    expect(s.nickname, '小满');
  });

  testWidgets('小屏大字可多选和访问旧版提示', (t) async {
    final s = WeekendStore();
    s.ingest(url: 'https://b23.tv/abc', title: '好好吃饭', legacy: true);
    s.deal();
    await _pump(t, s, scale: 1.8);
    await _tap(t, find.byTooltip('关闭旧版提示'));
    expect(find.text('旧收藏与学习进度已保留'), findsNothing);
    await _tap(t, find.text('多选'));
    await _tap(t, find.text('全选'));
    await _tap(t, find.text('处理 1 条'));
    expect(find.text('一键成单'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('清空废纸篓只删除不再使用的本地副本，保留旧版图片', (t) async {
    final folder = Directory.systemTemp.createTempSync('weekend_library_');
    addTearDown(() => folder.deleteSync(recursive: true));
    File create(int i) =>
        File('${folder.path}/weekend-9a7f257e-a844-4c2c-8492-612e456f0cf$i.img')
          ..writeAsStringSync('sample');
    final unused = create(0), shared = create(1), legacy = create(2);
    final s = WeekendStore();
    for (final (index, item) in [unused, shared, legacy].indexed) {
      s
              .ingest(
                url: 'https://b23.tv/abc$index',
                image: item.path,
                legacy: index == 2,
              )
              .state =
          'trash';
    }
    s.ingest(url: 'https://b23.tv/abc3', image: shared.path);
    await _pump(t, s, settings: true);
    await _tap(t, find.text('清空废纸篓'));
    await _tap(t, find.text('确认永久删除'));
    // Alternate the real file I/O queue and Flutter's fake clock. Observe the
    // completion notice as well as the disk result before tearing down the test.
    final receipt = find.text('已永久删除 3 条');
    for (var i = 0; i < 100 && receipt.evaluate().isEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(receipt, findsOneWidget);
    expect(s.clips, hasLength(1));
    expect(unused.existsSync(), isFalse);
    expect(shared.existsSync(), isTrue);
    expect(legacy.existsSync(), isTrue);
  });

  testWidgets('小屏大字设置可达分享管理和帮助，关闭前不上传资料', (t) async {
    final s = WeekendStore();
    await _pump(t, s, settings: true, scale: 1.8);
    expect(find.text('管理分享链接'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('帮助与反馈'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(t, find.text('帮助与反馈'));
    expect(find.textContaining('换机或卸载'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
