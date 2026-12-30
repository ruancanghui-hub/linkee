import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/kit.dart';
import 'package:lianji/features/weekend/lists.dart';
import 'package:lianji/features/weekend/publisher.dart';
import 'package:lianji/features/weekend/store.dart';

Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  double scale = 1,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: letterTheme(),
      home: page,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: child!,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester t, Finder finder) async {
  if (finder.hitTestable().evaluate().isEmpty) await t.ensureVisible(finder);
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pumpAndSettle();
}

Widget tab(WeekendStore store) => Scaffold(
  body: Paper(child: WeekendLists(store: store)),
);
RecordMap addDraft(WeekendStore store) {
  final d = newWeekendDraft(store, store.candidates);
  store.drafts.add(d);
  return d;
}

class _Service extends WeekendPublisher {
  final requests = <String>[];
  final complete = Completer<PublishReceipt>();
  PublishReceipt receipt = PublishReceipt(
    url: 'https://example.com/s/share',
    expiresAt: DateTime.now().add(const Duration(days: 7)),
    active: true,
  );
  bool offline = true;
  @override
  bool get configured => true;
  @override
  String newKey() => 'localManagementCredential';
  @override
  Future<PublishReceipt> publish(String key, RecordMap snapshot) async {
    requests.add('publish/$key');
    return complete.future;
  }

  @override
  Future<PublishReceipt?> lookup(String key) async {
    requests.add('lookup/$key');
    return receipt;
  }

  @override
  Future<void> revoke(String key) async {
    requests.add('revoke/$key');
    if (offline) throw const PublishException('撤回尚未生效');
  }
}

void main() {
  testWidgets(
    'restored management access survives clock skew until server confirms expiry',
    (t) async {
      final service = _Service();
      final now = DateTime.now();
      final store = WeekendStore(
        clock: () => now.add(const Duration(days: 10)),
      );
      store.ingest(url: 'https://example.com/1', title: '河畔店');
      await store.usePlaces(store.places, keep: true);
      final d = addDraft(store);
      final first = WeekendPreview(store: store, data: d, publisher: service);
      await pumpPage(t, first);
      await tap(t, find.text('已核对分店和全部公开内容'));
      await tap(t, find.text('确认发布'));
      service.complete.complete(service.receipt);
      await t.pumpAndSettle();
      final restored = WeekendStore.restore(
        jsonEncode(store.snapshot()),
        clock: () => store.now,
      );
      final record = restored.versions.single;
      expect(record['key'], service.newKey());
      final nav = Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                openSharedVersions(context, restored, publisher: service),
            child: const Text('管理分享链接'),
          ),
        ),
      );
      await t.pumpWidget(const SizedBox.shrink());
      await pumpPage(t, nav);
      await tap(t, find.text('管理分享链接'));
      await tap(t, find.textContaining('第 1 版'));
      expect(find.text('撤回链接'), findsOneWidget);
      expect(record['key'], service.newKey());
      await t.pageBack();
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      service.receipt = PublishReceipt(
        url: service.receipt.url,
        expiresAt: service.receipt.expiresAt,
        active: false,
      );
      await tap(t, find.text('管理分享链接'));
      expect(find.text('链接已到期'), findsOneWidget);
      expect(record.containsKey('key'), isFalse);
    },
  );

  testWidgets(
    'uncertain publication survives restart and duplicate confirmation recovers original version',
    (t) async {
      final s = WeekendStore();
      s.ingest(url: 'https://example.com/post', title: '河畔店');
      await s.usePlaces(s.places, keep: true);
      final d = addDraft(s);
      final service = _Service();
      await pumpPage(t, WeekendPreview(store: s, data: d, publisher: service));
      await tap(t, find.text('已核对分店和全部公开内容'));
      await tap(t, find.text('确认发布'));
      service.complete.completeError(const PublishException('离线'));
      await t.pumpAndSettle();
      final restored = WeekendStore.restore(jsonEncode(s.snapshot()));
      await t.pumpWidget(const SizedBox.shrink());
      await pumpPage(
        t,
        WeekendPreview(
          store: restored,
          data: restored.drafts.single,
          publisher: service,
        ),
      );
      await tap(t, find.text('已核对分店和全部公开内容'));
      await tap(t, find.text('确认发布'));
      expect(service.requests, [
        'publish/${service.newKey()}',
        'lookup/${service.newKey()}',
      ]);
      expect(find.text('链接已生成'), findsOneWidget);
      expect(restored.versions, hasLength(1));
      expect(restored.versions.single['snapshot']['version'], 1);
      final handle = t.ensureSemantics();
      try {
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(t, meetsGuideline(textContrastGuideline));
      } finally {
        handle.dispose();
      }
    },
  );

  testWidgets('drag by handle and keyboard-accessible order actions agree', (
    t,
  ) async {
    final s = WeekendStore.demo();
    final d = addDraft(s);
    await pumpPage(t, WeekendDraftPage(store: s, data: d));
    final handle = find.byTooltip('调整顺序和编辑松灯小馆 · 河畔店');
    final drag = await t.startGesture(t.getCenter(handle));
    await t.pump(const Duration(milliseconds: 210));
    for (int i = 0; i < 8; i++) {
      await drag.moveBy(const Offset(0, 12));
      await t.pump(const Duration(milliseconds: 20));
    }
    await t.pump(const Duration(milliseconds: 300));
    await drag.up();
    await t.pumpAndSettle();
    expect(d['ids'], ['courtyard', 'river']);
    await tap(t, handle);
    await tap(t, find.text('上移'));
    expect(d['ids'], ['river', 'courtyard']);
  });

  testWidgets('storing an intent fails safely without starting upload', (
    t,
  ) async {
    final s = WeekendStore(write: (_) => throw StateError('storage full'));
    s.ingest(url: 'https://www.dianping.com/shop/abc123', title: '河畔店');
    s.weeks[s.week] = [s.places.first.id];
    final d = addDraft(s);
    final service = _Service();
    await pumpPage(t, WeekendPreview(store: s, data: d, publisher: service));
    await tap(t, find.text('已核对分店和全部公开内容'));
    await tap(t, find.text('确认发布'));
    expect(find.text('本机保存失败，没有上传，请重试'), findsOneWidget);
    expect(service.requests, isEmpty);
    expect(s.versions, isEmpty);
  });

  testWidgets(
    'risky keywords and links never reach the copy or publish actions',
    (t) async {
      final s = WeekendStore();
      s.ingest(url: 'https://example.com/post?token=private', title: '河畔店');
      await s.usePlaces(s.places, keep: true);
      final d = addDraft(s);
      d['questions'][s.places.first.id] = '提取码 test';
      final service = _Service();
      await pumpPage(t, WeekendPreview(store: s, data: d, publisher: service));
      expect(find.textContaining('可能含有私密信息'), findsOneWidget);
      expect(find.text('复制编号文字'), findsNothing);
      expect(find.textContaining('token='), findsNothing);
      await tap(t, find.text('提取码 test'));
      expect(find.text('复制编号文字'), findsOneWidget);
      expect(service.requests, isEmpty);
    },
  );

  testWidgets(
    'empty candidates and zero rows offer adding and block publishing',
    (t) async {
      final s = WeekendStore();
      await pumpPage(t, tab(s));
      expect(find.textContaining('这周还没留候选'), findsOneWidget);
      final d = addDraft(s);
      await pumpPage(t, WeekendDraftPage(store: s, data: d));
      expect(find.text('添加候选'), findsOneWidget);
      expect(
        t
            .widget<LetterButton>(find.widgetWithText(LetterButton, '发到群里'))
            .onPressed,
        isNull,
      );
      await tap(t, find.text('按顺序去'));
      expect(find.text('还没有站点'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    },
  );

  testWidgets(
    'select, edit, exclude, undo, choose and reopen same-week draft',
    (t) async {
      final s = WeekendStore.demo();
      await pumpPage(t, tab(s));
      await tap(t, find.byTooltip('取消选择松灯小馆 · 河畔店'));
      expect(find.text('做成去处卡'), findsOneWidget);
      await tap(t, find.byTooltip('选择松灯小馆 · 河畔店'));
      await tap(t, find.text('一键成单'));
      final d = s.drafts.single;
      await tap(t, find.byTooltip('编辑标题和人数'));
      await t.enterText(find.byKey(const ValueKey('标题')), '周四聚会');
      await t.enterText(find.byKey(const ValueKey('人数')), '7');
      await tap(t, find.text('保存'));
      expect(find.text('周四聚会'), findsOneWidget);
      expect(d['people'], '7');
      await tap(t, find.text('巷口小院 · 南门店'));
      await tap(t, find.text('编辑店名、理由和问题'));
      await tap(t, find.text('想坐院子'));
      await t.enterText(find.byKey(const ValueKey('问题')), '下雨有无室内位');
      await tap(t, find.text('保存'));
      expect(d['reasons']['courtyard'], '想坐院子');
      expect(d['questions']['courtyard'], '下雨有无室内位');
      await tap(t, find.text('巷口小院 · 南门店'));
      await tap(t, find.text('排除'));
      await tap(t, find.text('发去处卡'));
      expect(find.text('1 家候选 · 3 条公开依据'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(t, find.text('撤销排除'));
      await tap(t, find.text('巷口小院 · 南门店'));
      await tap(t, find.text('就这家'));
      expect(d['chosen'], 'courtyard');
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(t, find.text('一键成单'));
      expect(s.drafts, hasLength(1));
      expect(find.text('就这家 · 仅自己可见'), findsOneWidget);
    },
  );

  testWidgets(
    'route follows place IDs during reorder and remove, survives restart, stays local',
    (t) async {
      final s = WeekendStore.demo(all: true);
      final d = addDraft(s);
      final other = addDraft(s);
      await pumpPage(t, WeekendDraftPage(store: s, data: d));
      await tap(t, find.text('按顺序去'));
      for (final p in s.candidates.take(3)) {
        await tap(t, find.byTooltip('标为到访${p.name}'));
      }
      expect(find.text('已完成 3/5'), findsOneWidget);
      await tap(t, find.text('松灯小馆 · 河畔店'));
      await tap(t, find.text('下移'));
      expect(d['ids'].first, 'courtyard');
      await tap(t, find.text('青砖厨房'));
      await tap(t, find.text('移除这站'));
      expect(find.text('已完成 3/4'), findsOneWidget);
      await tap(t, find.text('选一家'));
      expect(find.byType(LinearProgressIndicator), findsNothing);
      await tap(t, find.text('按顺序去'));
      expect(find.text('已完成 3/4'), findsOneWidget);
      final restored = WeekendStore.restore(jsonEncode(s.snapshot()));
      expect(restored.drafts.first['checked'], ['river', 'courtyard', 'north']);
      expect(restored.drafts.first['ids'], [
        'courtyard',
        'river',
        'north',
        'tart',
      ]);
      expect(other['checked'], isEmpty);
      expect(s.candidates, hasLength(5));
    },
  );

  testWidgets(
    'hide one source, expand public items and cancel without upload',
    (t) async {
      final s = WeekendStore.demo(all: true);
      await pumpPage(t, WeekendPreview(store: s, data: addDraft(s)));
      expect(find.text('5 家候选 · 8 条公开依据'), findsOneWidget);
      await tap(t, find.text('B站 · 双人晚饭'));
      expect(find.text('5 家候选 · 7 条公开依据'), findsOneWidget);
      expect(s.sources(s.candidates.first), hasLength(3));
      await t.scrollUntilVisible(find.text('查看朋友看到的内容'), 180);
      await tap(t, find.text('查看朋友看到的内容'));
      expect(find.text('看依据 · 2'), findsNWidgets(2));
      await tap(t, find.text('看依据 · 2').at(1));
      expect(find.text('小红书 · 看院子环境'), findsOneWidget);
      expect(find.text('大众点评 · 核对分店'), findsOneWidget);
      expect(find.text('B站 · 双人晚饭'), findsNothing);
      expect(s.versions, isEmpty);
    },
  );

  testWidgets(
    'publication persists key before upload, retries once, copies fixed version and requires revocation receipt',
    (t) async {
      String copied = '';
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = call.arguments['text'];
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final s = WeekendStore();
      const url = 'https://www.dianping.com/shop/abc123';
      s.ingest(url: url, title: '河畔店', note: '私人备注');
      s.ingest(url: 'https://example.com/post?token=private', title: '南门店');
      await s.usePlaces(s.places, keep: true);
      final d = addDraft(s);
      d['reasons'][s.places.first.id] = '想坐窗边';
      final service = _Service();
      await pumpPage(t, WeekendPreview(store: s, data: d, publisher: service));
      expect(s.versions, isEmpty);
      await tap(t, find.text(url));
      await t.scrollUntilVisible(find.text('② 南门店'), 150);
      expect(find.text('② 南门店'), findsOneWidget);
      await t.scrollUntilVisible(find.text('已核对分店和全部公开内容'), 180);
      await tap(t, find.text('已核对分店和全部公开内容'));
      await tap(t, find.text('确认发布'));
      expect(find.text('正在确认链接是否生成'), findsOneWidget);
      final record = s.versions.single;
      expect(service.requests, ['publish/${record["key"]}']);
      expect(record['clipIds'], [s.clips.first.id]);
      expect(jsonEncode(record['snapshot']), isNot(contains('private')));
      expect(jsonEncode(record['snapshot']), isNot(contains('私人备注')));
      expect(s.exportData(), isNot(contains('localManagementCredential')));
      service.complete.completeError(const PublishException('暂时无法确认链接状态'));
      await t.pumpAndSettle();
      await tap(t, find.text('查询并重试'));
      expect(service.requests, [
        'publish/${record["key"]}',
        'lookup/${record["key"]}',
      ]);
      expect(find.text('链接已生成'), findsOneWidget);
      d['ids'] = (d['ids'] as List).reversed.toList();
      d['names'][s.places.first.id] = '改名后';
      await tap(t, find.text('复制编号文字'));
      await tap(t, find.text('确认复制'));
      expect(copied, contains('① 河畔店 想坐窗边\n② 南门店'));
      expect(copied, isNot(contains('改名后')));
      await tap(t, find.text('撤回链接'));
      await tap(t, find.text('确认撤回'));
      expect(find.text('撤回尚未生效'), findsOneWidget);
      expect(record['revoked'], false);
      service.offline = false;
      await tap(t, find.text('撤回链接'));
      await tap(t, find.text('确认撤回'));
      expect(find.text('链接已撤回'), findsOneWidget);
      expect(record.containsKey('key'), isFalse);
      expect(find.text('分享链接'), findsNothing);
    },
  );

  testWidgets('large type and reduced motion fit narrow screens', (t) async {
    final s = WeekendStore.demo(all: true);
    final d = addDraft(s);
    for (final w in [
      tab(s),
      WeekendDraftPage(store: s, data: d),
      WeekendPreview(store: s, data: d),
      WeekendReader.example(),
    ]) {
      await pumpPage(t, w, scale: 2, size: const Size(320, 568));
      expect(t.takeException(), isNull);
    }
  });

  for (final page in ['清单', '草稿', '行程', '预览', '示例']) {
    testWidgets('$page meets accessibility guidelines', (t) async {
      final handle = t.ensureSemantics();
      try {
        final s = WeekendStore.demo();
        final d = addDraft(s);
        d['route'] = page == '行程';
        await pumpPage(t, switch (page) {
          '清单' => tab(s),
          '预览' => WeekendPreview(store: s, data: d),
          '示例' => WeekendReader.example(),
          _ => WeekendDraftPage(store: s, data: d),
        });
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(t, meetsGuideline(textContrastGuideline));
      } finally {
        handle.dispose();
      }
    });
  }
}
