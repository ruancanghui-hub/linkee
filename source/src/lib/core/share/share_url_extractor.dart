/// 从分享文本中提取首个 HTTP(S) URL。
abstract final class ShareUrlExtractor {
  static final RegExp _urlPattern = RegExp(
    r'https?://[^\s<>"{}|\\^`\[\]]+',
    caseSensitive: false,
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

  static String _trimTrailingPunctuation(String url) {
    return url.replaceAll(RegExp(r'[)\],.;!?]+$'), '');
  }
}
