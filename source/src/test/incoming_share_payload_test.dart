import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/services/incoming_share_coordinator.dart';

void main() {
  group('ShareImportPayload', () {
    test('decodes the complete iOS App Group payload', () {
      final payload = ShareImportPayload.fromJsonString(
        '{"url":"https://example.com/article",'
        '"title":"分享标题",'
        '"text":"分享标题\\n分享正文",'
        '"imagePath":"/shared/share_123.jpg"}',
      );

      expect(payload, isNotNull);
      expect(payload!.url, 'https://example.com/article');
      expect(payload.title, '分享标题');
      expect(payload.text, '分享标题\n分享正文');
      expect(payload.imagePath, '/shared/share_123.jpg');
    });

    test(
      'merging a route url keeps text and image from the native payload',
      () {
        const nativePayload = ShareImportPayload(
          url: 'https://example.com/article',
          title: '分享标题',
          text: '分享标题\n分享正文',
          imagePath: '/shared/share_123.jpg',
        );

        final merged = nativePayload.merge(
          const ShareImportPayload(url: 'https://example.com/article'),
        );

        expect(merged.url, 'https://example.com/article');
        expect(merged.title, '分享标题');
        expect(merged.text, '分享标题\n分享正文');
        expect(merged.imagePath, '/shared/share_123.jpg');
      },
    );
  });
}
