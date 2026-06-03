import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/platform.dart';
import '../config/env_config.dart';

/// 链接元数据解析结果。
class LinkMetadata {
  const LinkMetadata({
    required this.title,
    this.description,
    this.coverUrl,
    required this.platform,
    this.fromServer = false,
  });

  final String title;
  final String? description;
  final String? coverUrl;
  final Platform platform;
  final bool fromServer;
}

/// 客户端 OG + Supabase Edge Function + 平台兜底。
class LinkMetadataService {
  LinkMetadataService({Dio? dio}) : _dio = dio ?? _createDio();

  final Dio _dio;

  static Dio _createDio() {
    return Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        followRedirects: true,
        maxRedirects: 5,
        headers: <String, dynamic>{
          'User-Agent':
              'Mozilla/5.0 (compatible; LianjiBot/1.0; +https://lianji.app)',
          'Accept': 'text/html,application/xhtml+xml',
        },
      ),
    );
  }

  /// 将 OG 相对路径转为绝对 URL（//cdn、/path/img.jpg 等）
  static String? absolutizeImageUrl(String? imageUrl, String pageUrl) {
    if (imageUrl == null || imageUrl.trim().isEmpty) return null;
    var trimmed = imageUrl.trim();

    // 去掉 B站特有的图片后缀参数（如 @100w_100h_1c.png）
    // 支持 b23.tv 短链接和完整 bilibili 链接
    // 也检查图片 URL 本身是否来自 B站 CDN
    if (trimmed.contains('@') &&
        (pageUrl.contains('bilibili') ||
            pageUrl.contains('hdslb') ||
            pageUrl.contains('b23.tv') ||
            trimmed.contains('hdslb.com'))) {
      final atIndex = trimmed.lastIndexOf('@');
      if (atIndex > 0) {
        trimmed = trimmed.substring(0, atIndex);
      }
    }

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('//')) {
      return 'https:$trimmed';
    }
    try {
      final base = Uri.parse(pageUrl);
      return base.resolve(trimmed).toString();
    } catch (_) {
      return trimmed;
    }
  }

  Future<LinkMetadata> resolve(String url) async {
    debugPrint('LinkMetadataService.resolve: url=$url');
    final platform = Platform.fromUrl(url);
    final client = await _resolveClientOg(url, platform);
    debugPrint('LinkMetadataService: client result - title=${client?.title}, coverUrl=${client?.coverUrl}');
    if (client != null && client.title.isNotEmpty) return client;

    final server = await _resolveSupabase(url, platform);
    debugPrint('LinkMetadataService: server result - title=${server?.title}, coverUrl=${server?.coverUrl}');
    if (server != null && server.title.isNotEmpty) return server;

    return LinkMetadata(
      title: _fallbackTitle(url, platform),
      description: _fallbackDescription(platform),
      platform: platform,
    );
  }

  Future<LinkMetadata?> _resolveClientOg(String url, Platform platform) async {
    try {
      final res = await _dio.get<String>(
        url,
        options: Options(responseType: ResponseType.plain, validateStatus: (s) => s != null && s < 500),
      );
      final body = res.data;
      debugPrint('LinkMetadataService: HTTP response status=${res.statusCode}, body length=${body?.length ?? 0}');
      if (body == null || body.isEmpty) return null;
      final doc = html_parser.parse(body);
      String? meta(String property) {
        final el = doc.querySelector('meta[property="$property"]') ??
            doc.querySelector('meta[name="$property"]');
        return el?.attributes['content']?.trim();
      }

      final title = meta('og:title') ??
          meta('twitter:title') ??
          doc.querySelector('title')?.text.trim();
      final description = meta('og:description') ?? meta('twitter:description') ?? meta('description');
      final coverRaw = meta('og:image') ??
          meta('twitter:image') ??
          meta('twitter:image:src') ??
          meta('image');
      debugPrint('LinkMetadataService: raw meta - title=$title, coverRaw=$coverRaw');
      final cover = absolutizeImageUrl(coverRaw, url) ??
          _extractEmbeddedCover(body, url);
      debugPrint('LinkMetadataService: absolutized cover=$cover');

      if (title == null || title.isEmpty) return null;
      return LinkMetadata(
        title: _cleanTitle(title),
        description: description?.isNotEmpty == true ? description : null,
        coverUrl: cover,
        platform: platform,
      );
    } catch (_) {
      return null;
    }
  }

  Future<LinkMetadata?> _resolveSupabase(String url, Platform platform) async {
    if (!EnvConfig.hasSupabaseConfig) return null;
    try {
      final res = await Supabase.instance.client.functions.invoke(
        'resolve_link',
        body: <String, dynamic>{'url': url},
      );
      final data = res.data;
      if (data is! Map) return null;
      final title = data['title']?.toString().trim();
      if (title == null || title.isEmpty) return null;
      final coverRaw = data['coverUrl']?.toString();
      return LinkMetadata(
        title: _cleanTitle(title),
        description: data['description']?.toString(),
        coverUrl: absolutizeImageUrl(coverRaw, url),
        platform: platform,
        fromServer: true,
      );
    } catch (_) {
      return null;
    }
  }

  static String _cleanTitle(String raw) {
    return raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _decodeHtmlEntities(String raw) {
    return raw
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");
  }

  /// 部分平台（如快手 H5）不在 OG 里放封面，需从 SSR HTML 提取。
  static String? _extractEmbeddedCover(String body, String url) {
    final lower = url.toLowerCase();
    if (!lower.contains('kuaishou') &&
        !lower.contains('chenzhongtech') &&
        !body.contains('yximgs.com')) {
      return null;
    }

    final jpgPattern = RegExp(
      r'https?://p\d+\.a\.yximgs\.com/upic/[^"\s<>]+\.jpg[^"\s<>]*',
      caseSensitive: false,
    );
    final jpg = jpgPattern.firstMatch(body)?.group(0);
    if (jpg != null) return _decodeHtmlEntities(jpg);

    final anyUpic = RegExp(
      r'https?://[^"\s<>]*yximgs\.com/upic/[^"\s<>]+\.(?:jpg|jpeg|webp)[^"\s<>]*',
      caseSensitive: false,
    );
    final fallback = anyUpic.firstMatch(body)?.group(0);
    return fallback == null ? null : _decodeHtmlEntities(fallback);
  }

  static String fallbackTitleFor(String url) =>
      _fallbackTitle(url, Platform.fromUrl(url));

  static String _fallbackTitle(String url, Platform platform) {
    final lower = url.toLowerCase();
    if (lower.contains('bilibili')) return 'B站视频收藏';
    if (lower.contains('zhihu')) return '知乎内容收藏';
    if (lower.contains('weixin') || lower.contains('mp.weixin')) return '公众号文章收藏';
    if (lower.contains('weibo')) return '微博内容收藏';
    if (lower.contains('xiaohongshu') || lower.contains('xhslink')) return '小红书笔记收藏';
    if (lower.contains('douyin')) return '抖音内容收藏';
    if (lower.contains('kuaishou')) return '快手内容收藏';

    try {
      final uri = Uri.parse(url);
      final host = uri.host.replaceFirst(RegExp(r'^www\.'), '');
      final path = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (path.isNotEmpty) {
        final last = Uri.decodeComponent(path.last);
        if (last.length > 2 && last.length < 80) {
          return '$host · $last';
        }
      }
      return '${platform.displayName} · $host';
    } catch (_) {
      return '${platform.displayName}收藏';
    }
  }

  static String? _fallbackDescription(Platform platform) {
    return '来自${platform.displayName}的分享链接';
  }
}
