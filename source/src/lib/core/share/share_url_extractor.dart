/// 从分享文本中提取首个 HTTP(S) URL。
abstract final class ShareUrlExtractor {
  static final RegExp _urlPattern = RegExp(
    r'https?://[^\s<>"{}|\\^`\[\]]+',
    caseSensitive: false,
  );

  static final RegExp _genericSharePhrase = RegExp(
    r'^(分享一个作品给你|分享了一个作品|快来看看|点击链接|复制此链接|打开快手).*$',
  );

  static String? extract(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    final trimmed = text.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return _trimTrailingPunctuation(trimmed);
    }
    final match = _urlPattern.firstMatch(trimmed);
    if (match == null) return null;
    return _trimTrailingPunctuation(match.group(0)!);
  }

  /// 去掉 URL 后的分享正文（Android 常把「标题+链接」放在同一字段）。
  static String? extractCompanionText(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    final url = extract(text);
    var companion = text.trim();
    if (url != null) {
      companion = companion.replaceAll(url, '').trim();
    }
    companion = companion
        .replaceAll(RegExp(r'^【[^】]+】\s*'), '')
        .replaceAll(RegExp(r'复制此链接.*$', multiLine: true), '')
        .replaceAll(RegExp(r'打开快手.*$', multiLine: true), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (companion.isEmpty) return null;
    if (_genericSharePhrase.hasMatch(companion)) return null;
    return companion;
  }

  static String _trimTrailingPunctuation(String url) {
    return url.replaceAll(RegExp(r'[)\],.;!?]+$'), '');
  }
}
