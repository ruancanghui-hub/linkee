import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/services/cache_clear_service.dart';

void main() {
  group('CacheClearService.formatBytes', () {
    test('formats zero and small sizes', () {
      expect(CacheClearService.formatBytes(0), '0 B');
      expect(CacheClearService.formatBytes(512), '512 B');
    });

    test('formats KB and MB', () {
      expect(CacheClearService.formatBytes(2048), '2.0 KB');
      expect(CacheClearService.formatBytes(3 * 1024 * 1024), '3.0 MB');
    });
  });
}
