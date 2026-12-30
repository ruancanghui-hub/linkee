import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/lists.dart';
import 'package:lianji/features/weekend/publisher.dart';
import 'package:lianji/features/weekend/store.dart';

import 'support/quality_harness.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget screen) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(MaterialApp(theme: letterTheme(), home: screen));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final finder = find.text(label);
    if (finder.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(finder);
    }
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('公开依据在原位展开，标题不跳动，第三家随动后复原', (tester) async {
    await open(tester, WeekendReader.example());
    final second = find.text('② 巷口小院 · 南门店');
    final third = find.text('③ 松灯小馆 · 北街店');
    final anchor = tester.getTopLeft(second);
    final below = tester.getTopLeft(third);
    await tester.tap(find.text('看依据 · 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final halfway = tester.getTopLeft(third).dy;
    expect(halfway, greaterThan(below.dy));
    expect(tester.getTopLeft(second), anchor);
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getTopLeft(third).dy, greaterThan(halfway));
    expect(tester.getTopLeft(second), anchor);
    expect(find.text('小红书 · 看院子环境'), findsOneWidget);
    await tester.tap(find.text('收起依据 · 2'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(third), below);
    expect(find.text('小红书 · 看院子环境'), findsNothing);
  });

  testWidgets('其余候选核对后同步公开数量，不修改收藏或创建链接', (tester) async {
    final store = WeekendStore.demo(all: true);
    await open(
      tester,
      WeekendPreview(
        store: store,
        data: newWeekendDraft(store, store.candidates),
      ),
    );
    await tap(tester, '其余 4 家');
    expect(find.text('已选 5 条公开依据'), findsOneWidget);
    await tap(tester, '② 巷口小院 · 南门店');
    expect(find.text('已选 3 条公开依据'), findsOneWidget);
    expect(find.text('② 松灯小馆 · 北街店'), findsOneWidget);
    await tap(tester, '完成核对');
    expect(find.text('4 家候选 · 6 条公开依据'), findsOneWidget);
    expect(store.candidates, hasLength(5));
    expect(store.versions, isEmpty);
  });

  testWidgets('取消系统分享后可直接复制只读链接，返回时已过期则不再复制', (tester) async {
    var now = DateTime(2026, 12, 1);
    final store = WeekendStore(clock: () => now);
    const url = 'https://example.com/s/AbcdeF0123456789AbcdeF01';
    final record = <String, dynamic>{
      'id': 'v3',
      'snapshot': WeekendReader.example().snapshot..['version'] = 3,
      'expires': now.add(const Duration(days: 7)).toIso8601String(),
      'url': url,
      'key': 'private-management-key',
      'revoked': false,
    };
    store.versions.add(record);
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final copied = <String>[];
    final shared = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      shared.add(call);
      return '';
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add(call.arguments['text']);
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await open(
      tester,
      WeekendVersion(store: store, publisher: WeekendPublisher(), data: record),
    );
    await tap(tester, '分享链接');
    expect(shared.single.method, 'share');
    expect(
      shared.single.arguments['text'],
      '${record["snapshot"]["title"]} · 第 3 版\n看中哪家，回群说编号就好\n$url',
    );
    expect(shared.single.arguments['originWidth'], greaterThan(0));
    expect(shared.single.arguments['originHeight'], greaterThan(0));
    expect(copied, isEmpty);
    expect(record['key'], 'private-management-key');
    await tap(tester, '复制链接');
    expect(copied, [url]);
    expect(find.text('已复制链接，可粘贴到微信'), findsOneWidget);
    now = now.add(const Duration(days: 7));
    await tap(tester, '复制链接');
    expect(copied, [url]);
    expect(find.text('分享链接'), findsNothing);
    expect(find.text('复制链接'), findsNothing);
  });

  testWidgets('复制核对页只列本版编号、店名与理由，撤回前说明版本并可取消', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      final store = WeekendStore.demo(all: true);
      final record = <String, dynamic>{
        'id': 'v3',
        'snapshot': WeekendReader.example().snapshot..['version'] = 3,
        'expires': store.now.add(const Duration(days: 7)).toIso8601String(),
        'key': 'test',
        'revoked': false,
      };
      store.versions.add(record);
      await open(
        tester,
        WeekendVersion(
          store: store,
          publisher: WeekendPublisher(),
          data: record,
        ),
      );
      await tap(tester, '复制编号文字');
      expect(find.text('第 3 版'), findsOneWidget);
      expect(find.text('想坐窗边，好聊天'), findsOneWidget);
      expect(find.text('窗位能预订吗？'), findsNothing);
      expect(find.textContaining('小红书'), findsNothing);
      await expectAccessibilityGuidelines(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, '撤回链接');
      expect(find.textContaining('第 3 版将无法再次打开'), findsOneWidget);
      await tap(tester, '取消');
      expect(record['revoked'], false);
      expect(find.text('链接已生成'), findsOneWidget);
    } finally {
      handle.dispose();
    }
  });
}
