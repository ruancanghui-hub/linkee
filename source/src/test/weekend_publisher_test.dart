import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/features/weekend/publisher.dart';

const publicLink = 'https://www.dianping.com/shop/8HsW7';
const privateText = '私人备注和分享原文不可外发';
const reader = 'AbcdeF0123456789AbcdeF01';
const timestamp = 1800000000000;

Map<String, dynamic> snapshot({String link = publicLink}) => {
  'title': '周六晚饭',
  'version': 1,
  'unknown': privateText,
  'items': [
    {
      'name': '松灯 · 河畔店',
      'reason': '窗边能聊天',
      'privateNote': privateText,
      'sources': [
        {'label': '看分店', 'url': link, 'raw': privateText},
        {'label': '重复', 'url': link},
      ],
    },
  ],
};

void main() {
  test('仅允许审核过的平台和内容路径，禁止凭据、个人邀请与带参数的链接', () {
    for (final link in [
      publicLink,
      'https://www.xiaohongshu.com/explore/1234567890abc',
      'https://xhslink.com/a/23b',
      'https://b23.tv/aB15',
      'https://www.bilibili.com/video/BV123/',
      'https://v.douyin.com/A123/',
      'https://mp.weixin.qq.com/s/ABC_12-34',
    ]) {
      expect(isPublicSource(link), isTrue, reason: link);
    }
    for (final link in [
      '$publicLink?token=private',
      '$publicLink#secret',
      '$publicLink%3Fpassword',
      'https://www.dianping.com@evil.test/shop/123',
      'https://www.dianping.com/invite/test',
      'https://www.dianping.com:4000/shop/1',
      'https://127.0.0.1/path',
      'http://b23.tv/ab12',
      'file:///secret',
      'https://example.com/A1',
    ]) {
      expect(isPublicSource(link), isFalse, reason: link);
    }
  });

  test('未配置或非本机明文地址不会生成链接', () async {
    for (final url in [
      '',
      'http://example.org',
      'https://example.org/?token=1',
    ]) {
      final client = WeekendPublisher(baseUrl: url);
      expect(client.configured, isFalse);
      await expectLater(
        client.publish(client.newKey(), snapshot()),
        throwsA(isA<PublishException>()),
      );
    }
  });

  group('授权发布', () {
    late HttpServer server;
    late WeekendPublisher client;
    late String key;
    late List<HttpRequest> requests;
    late List<String> bodies;
    late int status;
    late bool active;

    setUp(() async {
      requests = [];
      bodies = [];
      status = 200;
      active = true;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      client = WeekendPublisher(baseUrl: 'http://127.0.0.1:${server.port}');
      key = client.newKey();
      server.listen((request) async {
        requests.add(request);
        bodies.add(await utf8.decoder.bind(request).join());
        final response = request.response;
        response.statusCode = status;
        status = 200;
        response.headers.contentType = ContentType.json;
        response.write(
          jsonEncode({'id': reader, 'expiresAt': timestamp, 'active': active}),
        );
        await response.close();
      });
    });

    tearDown(() => server.close(force: true));

    test('只传批准字段，管理密钥只在授权头，阅读链接独立', () async {
      final receipt = await client.publish(key, snapshot());
      expect(receipt.active, isTrue);
      expect(receipt.url, 'http://127.0.0.1:${server.port}/s/$reader');
      expect(receipt.expiresAt.millisecondsSinceEpoch, timestamp);
      expect(key, isNot(client.newKey()));
      expect(requests.single.headers.value('authorization'), 'Bearer $key');
      expect(requests.single.uri.toString(), '/api/share');
      expect(bodies.single, isNot(contains(privateText)));
      expect(bodies.single, isNot(contains(key)));
      expect(jsonDecode(bodies.single)['items'].single['sources'], [
        {'url': publicLink, 'label': '看分店'},
      ]);
    });

    test('有风险的地址在联网前被拒绝', () async {
      await expectLater(
        client.publish(key, snapshot(link: '$publicLink?password=abc')),
        throwsA(isA<PublishException>()),
      );
      final unsafe = snapshot();
      unsafe['items'].first['reason'] = '提取码 1234';
      await expectLater(
        client.publish(key, unsafe),
        throwsA(isA<PublishException>()),
      );
      expect(requests, isEmpty);
    });

    test('网关超时先查询本次结果，只上传一次', () async {
      status = 504;
      final receipt = await client.publish(key, snapshot());
      expect(receipt.active, isTrue);
      expect(requests.map((r) => r.method), ['POST', 'GET']);
      expect(requests.map((r) => r.headers.value('authorization')).toSet(), {
        'Bearer $key',
      });
      expect(bodies.last, isEmpty);
    });

    test('无版本与暂停发布均不显示成功', () async {
      status = 404;
      expect(await client.lookup(key), isNull);
      status = 423;
      await expectLater(
        client.publish(key, snapshot()),
        throwsA(
          isA<PublishException>().having(
            (e) => e.message,
            'message',
            contains('暂停'),
          ),
        ),
      );
    });

    test('未确认的撤回保留重试，服务返回失效才成功', () async {
      for (final code in [200, 404, 503]) {
        status = code;
        await expectLater(
          client.revoke(key),
          throwsA(
            isA<PublishException>().having(
              (e) => e.message,
              'message',
              contains('撤回尚未生效'),
            ),
          ),
        );
      }
      active = false;
      await client.revoke(key);
      expect(requests.map((r) => r.method), everyElement('DELETE'));
    });
  });
}
