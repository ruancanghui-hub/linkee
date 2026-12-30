import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/domain/models/fragment.dart';
import 'package:lianji/domain/models/learn_status.dart';
import 'package:lianji/features/weekend/import_service.dart';
import 'package:lianji/features/weekend/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const first = 'https://xhslink.com/p?x=1#view';
  const other = 'https://xhslink.com/p?x=2#view';

  test('整批原件入库再抽卡，原链保留参数，重复可定位，无网址不丢失', () async {
    String? saved;
    final store = WeekendStore(
      write: (raw) async {
        saved = raw;
      },
    );
    final receipts = [
      {'id': '1', 'url': first, 'text': '松灯小馆 $first'},
      {'id': '2', 'url': other, 'title': '北街店'},
      {'id': '3', 'text': '￥口令￥'},
      {'id': '4', 'imagePath': '/shared/source.jpg'},
      {'id': '5', 'url': first, 'duplicate': 'true'},
    ];
    final acknowledged = <String>[];
    final imports = WeekendImports(
      store,
      pending: () async => receipts,
      ack: (id) async {
        expect(WeekendStore.restore(saved!).clips, hasLength(4));
        acknowledged.add(id);
      },
    );
    expect(await imports.refresh(), 4);
    expect(store.total, 3);
    expect(imports.duplicate, same(store.byUrl(first)));
    expect(store.byUrl(first)?.title, '松灯小馆');
    expect(store.byUrl(other)?.title, '北街店');
    expect(store.clip('3')?.note, '￥口令￥');
    expect(store.clip('3')?.source, '待补资料');
    expect(store.clip('4')?.image, '/shared/source.jpg');
    expect(acknowledged, ['1', '2', '3', '4', '5']);
    expect(await imports.refresh(), 0);
    expect(store.clips, hasLength(4));
    expect(imports.duplicate, isNull);
  });

  test('落盘失败不确认，确认失败重开也不插入两次', () async {
    var failWrite = true;
    var acks = 0;
    String? saved;
    final store = WeekendStore(
      write: (raw) async {
        if (failWrite) throw StateError('disk full');
        saved = raw;
      },
    );
    Future<List<Map<String, String>>> pending() async => [
      {'id': 'abc', 'text': '只在设备内'},
    ];
    final imports = WeekendImports(
      store,
      pending: pending,
      ack: (_) async {
        acks++;
        throw StateError('interrupted');
      },
    );
    await expectLater(imports.refresh(), throwsStateError);
    expect(acks, 0);
    failWrite = false;
    await expectLater(imports.refresh(), throwsStateError);
    expect(acks, 1);
    final restored = WeekendStore.restore(saved!);
    expect(
      await WeekendImports(
        restored,
        pending: pending,
        ack: (_) async {
          acks++;
        },
      ).refresh(),
      0,
    );
    expect(acks, 2);
    expect(restored.clips.single.note, '只在设备内');
  });

  test('旧库只读，过滤历史示例，永久删除后旧记录与重放事件不复活', () async {
    final old = Fragment.create(
      url: first,
      title: '我的笔记',
      note: '学习心得',
    ).copyWith(learnStatus: LearnStatus.mastered, openCount: 3);
    final items = [
      old,
      Fragment.create(
        url: 'https://www.bilibili.com/video/BVdemo1',
        title: '示例1',
      ),
      Fragment.create(
        url: 'https://www.xiaohongshu.com/explore/demo2',
        title: '示例2',
      ),
      Fragment.create(
        url: 'https://www.xiachufang.com/recipe/demo3',
        title: '示例3',
      ),
    ];
    final store = WeekendStore();
    final rows = [
      {'id': 'old', 'url': first},
    ];
    final imports = WeekendImports(
      store,
      readLegacy: () async => items,
      pending: () async => rows,
      ack: (_) async {},
    );
    expect(await imports.refresh(), 1);
    final clip = store.clips.single;
    expect(clip.legacy, isTrue);
    expect(clip.opened, 3);
    expect(clip.note, '学习心得');
    expect(clip.pending, isFalse);
    expect(imports.duplicate, same(clip));
    await store.purge([clip]);
    expect(await imports.refresh(), 0);
    expect(store.clips, isEmpty);
    rows.add({'id': 'new', 'url': first});
    expect(await imports.refresh(), 1);
    expect(store.clips.single.legacy, isFalse);
    expect(old.learnStatus, LearnStatus.mastered);
  });

  test('仅主动打开补全时直读公开原站，补充标题，不请求私有 URL', () async {
    final store = WeekendStore();
    final clip = store.ingest(url: first);
    store.ingest(url: 'https://127.0.0.1/private');
    store.ingest(url: 'https://host.example/p?token=pass');
    store.ingest(url: 'https://user:pass@host.example');
    final calls = <Uri>[];
    final imports = WeekendImports(
      store,
      readPublic: (url, {required image}) async {
        calls.add(url);
        return utf8.encode('<meta property="og:title" content="河畔店">');
      },
    );
    imports.enrichPending();
    await pumpEventQueue();
    expect(calls, isEmpty);
    store.enrich = true;
    imports.enrichPending();
    imports.enrichPending();
    await pumpEventQueue();
    expect(calls, [Uri.parse(first)]);
    expect(clip.title, '河畔店');
    expect(store.owner(clip)?.name, '河畔店');
  });

  for (final action in ['改名', '关闭补全', '销毁', '断网']) {
    test('$action 后迟到的补全不改动本机内容', () async {
      final store = WeekendStore()..enrich = true;
      final clip = store.ingest(url: first);
      final response = Completer<Uint8List>();
      final imports = WeekendImports(
        store,
        readPublic: (_, {required image}) => response.future,
      );
      imports.enrichPending();
      await pumpEventQueue();
      if (action == '改名') {
        clip.edited = true;
        clip.title = '自己取的名字';
      } else if (action == '关闭补全') {
        store.enrich = false;
      } else if (action == '销毁') {
        imports.dispose();
      }
      if (action == '断网') {
        response.completeError(TimeoutException('offline'));
      } else {
        response.complete(
          utf8.encode('<meta property="og:title" content="外部标题">'),
        );
      }
      await pumpEventQueue();
      expect(clip.title, action == '改名' ? '自己取的名字' : '小红书');
      expect(clip.url, first);
    });
  }

  test('组件默认只显示数量，封面需主动开启，示例永不同步', () async {
    const channel = MethodChannel('com.nightelf.lianji/share');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <Map>[];
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'weekendSync');
      calls.add(call.arguments as Map);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    });
    final store = WeekendStore();
    store.ingest(url: first, title: '原帖', image: '/local/a.jpg', note: '私密备注');
    store.deal();
    final imports = WeekendImports(store);
    await imports.sync();
    expect(calls.single['pending'], 1);
    expect(calls.single['remaining'], 1);
    expect(calls.single.keys, isNot(contains('coverPath')));
    expect(calls.single.toString(), isNot(contains('私密备注')));
    store.showCover = true;
    await imports.sync();
    expect(calls.last['coverPath'], '/local/a.jpg');
    await store.decide(store.current!, Destination.weekend);
    await imports.sync();
    expect(calls.last['remaining'], 0);
    expect(calls.last['candidates'], 1);
    expect(calls.last['total'], 1);
    await WeekendImports(WeekendStore.demo()).sync();
    expect(calls, hasLength(3));
  });

  test('下载 OG 封面后只存本机文件，图片地址相对原站解析', () async {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final directory = await Directory.systemTemp.createTemp('weekend-cover-');
    messenger.setMockMethodCallHandler(channel, (call) async => directory.path);
    addTearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      await directory.delete(recursive: true);
    });
    final saved = Completer<void>();
    final store = WeekendStore()..enrich = true;
    final clip = store.ingest(url: first);
    store.addListener(() => saved.complete());
    final calls = <Uri>[];
    final imports = WeekendImports(
      store,
      readPublic: (uri, {required image}) async {
        calls.add(uri);
        if (image) return Uint8List.fromList([1, 2, 3]);
        return utf8.encode('<meta property="og:image" content="/cover.jpg">');
      },
    );
    imports.enrichPending();
    await saved.future.timeout(const Duration(seconds: 3));
    expect(calls, [
      Uri.parse(first),
      Uri.parse('https://xhslink.com/cover.jpg'),
    ]);
    expect(store.owner(clip)?.image, clip.image);
    expect(await File(clip.image).readAsBytes(), [1, 2, 3]);
  });

  test('确认中断后只补交已落盘且未确认的条目，组件同步失败仍可重试', () async {
    const channel = MethodChannel('com.nightelf.lianji/share');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <Map>[];
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'weekendSync');
      calls.add(call.arguments as Map);
      if (calls.length == 2) throw PlatformException(code: 'offline');
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    });
    var fail = true;
    final store = WeekendStore(
      write: (_) async {
        if (fail) throw StateError('disk');
      },
    );
    final imports = WeekendImports(
      store,
      pending: () async => [
        {'id': 'a', 'url': first},
        {'id': 'b', 'text': '口令'},
        {'id': 'c', 'imagePath': '/shared/c.jpg'},
      ],
      ack: (id) async {
        if (id == 'b') throw StateError('interrupted');
      },
    );
    await expectLater(imports.refresh(), throwsStateError);
    await imports.sync();
    expect(calls.single.containsKey('confirmedIDs'), isFalse);
    fail = false;
    await expectLater(imports.refresh(), throwsStateError);
    await imports.sync();
    await imports.sync();
    await imports.sync();
    for (final call in calls.skip(1).take(2)) {
      expect(call['confirmedIDs'], ['b', 'c']);
      expect(call['pending'], 3);
      expect(call.toString(), isNot(contains('口令')));
    }
    expect(calls.last.containsKey('confirmedIDs'), isFalse);
  });

  test('保存通知触发的组件同步排在批量确认之后', () async {
    const channel = MethodChannel('com.nightelf.lianji/share');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final events = <String>[];
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(channel, (call) async {
      events.add(call.method);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    });
    final store = WeekendStore();
    final imports = WeekendImports(
      store,
      pending: () async => [
        {'id': '1', 'imagePath': '/shared/a.png'},
        {'id': '2', 'text': '纯口令'},
      ],
      ack: (id) async => events.add(id),
    );
    late Future<void> synced;
    store.addListener(() {
      synced = imports.sync();
    });
    await imports.refresh();
    await synced;
    expect(events, ['1', '2', 'weekendSync']);
  });
}
