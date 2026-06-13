import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/services/link_metadata_service.dart';
import 'package:lianji/core/share/share_url_extractor.dart';

void main() {
  group('ShareUrlExtractor', () {
    test('extracts url glued to chinese prefix', () {
      const raw = '分享一个作品给你https://v.kuaishou.com/JmLodiNb';
      expect(
        ShareUrlExtractor.extract(raw),
        'https://v.kuaishou.com/JmLodiNb',
      );
    });

    test('companion text drops url and generic kuaishou phrase', () {
      const raw = '分享一个作品给你https://v.kuaishou.com/JmLodiNb';
      expect(ShareUrlExtractor.extractCompanionText(raw), isNull);
    });

    test('companion text keeps meaningful title', () {
      const raw = '【快手】减压小技巧分享 https://v.kuaishou.com/abc 复制此链接';
      expect(
        ShareUrlExtractor.extractCompanionText(raw),
        '减压小技巧分享',
      );
    });
  });

  group('LinkMetadataService kuaishou SSR', () {
    test('extracts author and cover from ssr snippet', () {
      const snippet = '''
        <img class="image" src="https://p3.a.yximgs.com/upic/2026/06/11/09/demo.jpg?clientCacheKey=demo.jpg&amp;di=d18d36fb">
        "userName":"流光剧场","caption":"带着商超空间穿越到古代"
      ''';

      final result = LinkMetadataService.extractKuaishouFromBodyForTest(snippet);
      expect(result, isNotNull);
      expect(result!.title, '带着商超空间穿越到古代');
      expect(result.description, '@流光剧场');
      expect(result.coverUrl, contains('yximgs.com/upic'));
    });

    test('rejects placeholder admin-center cover', () {
      const snippet = '''
        "coverUrls":[{"url":"https://static.yximgs.com/udata/pkg/admin-center/f97.png"}],
        "userName":"流光剧场","caption":"测试标题"
      ''';

      final result = LinkMetadataService.extractKuaishouFromBodyForTest(snippet);
      expect(result?.title, '测试标题');
      expect(result?.coverUrl, isNull);
    });

    test('parses truncated html with range supplement fixture', () async {
      final fixture = File('/tmp/ks-final.html');
      if (!fixture.existsSync()) return;

      final full = fixture.readAsStringSync();
      final truncated = full.substring(0, 96223);
      expect(
        LinkMetadataService.extractKuaishouFromBodyForTest(truncated),
        isNull,
      );

      final supplemented =
          '${truncated.substring(0, 80000)}${full.substring(80000)}';
      final result =
          LinkMetadataService.extractKuaishouFromBodyForTest(supplemented);
      expect(result?.title, isNotNull);
      expect(result!.title!.isNotEmpty, isTrue);
    });

    test('parses Jk8qcyE8 long-video merged html', () async {
      final fixture = File('/tmp/jk8.html');
      if (!fixture.existsSync()) return;

      final full = fixture.readAsStringSync();
      final merged =
          '${full.substring(0, 80000)}${full.substring(80000)}';
      final result = LinkMetadataService.extractKuaishouFromBodyForTest(merged);
      expect(result, isNotNull);
      expect(result!.title, '带着商超空间穿越到古代');
      expect(result.description, '@流光剧场');
      expect(result.coverUrl, contains('yximgs.com'));
    });

    test('parses KskKjZ7H photo page html', () async {
      final fixture = File('/tmp/ksk.html');
      if (!fixture.existsSync()) return;

      final full = fixture.readAsStringSync();
      final result = LinkMetadataService.extractKuaishouFromBodyForTest(full);
      expect(result, isNotNull);
      expect(result!.title, contains('记录真实生活'));
      expect(result.description, '@集贤宋老三');
      expect(result.coverUrl, contains('yximgs.com/upic'));

      final partial = full.substring(0, 178291);
      final partialResult =
          LinkMetadataService.extractKuaishouFromBodyForTest(partial);
      expect(partialResult?.title, contains('记录真实生活'));

      final withoutInit = full.replaceFirst('window.INIT_STATE', 'window.VOID_STATE');
      final fallbackResult =
          LinkMetadataService.extractKuaishouFromBodyForTest(withoutInit);
      expect(fallbackResult?.title, contains('记录真实生活'));
    });

    test('parses tail-only html from byte 100000', () async {
      final fixture = File('/tmp/jk8.html');
      if (!fixture.existsSync()) return;

      final full = fixture.readAsStringSync();
      if (full.length <= 100000) return;

      final tail = full.substring(100000);
      final result = LinkMetadataService.extractKuaishouFromBodyForTest(tail);
      expect(result?.title, isNotNull);
      expect(result!.title!.trim().length, greaterThan(3));
      expect(result.description, startsWith('@'));
    });
  });
}
