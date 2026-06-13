import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/platform.dart';
import '../config/env_config.dart';
import '../share/share_url_extractor.dart';

/// 元数据解析来源（用于监控与置信度）。
enum LinkParseSource {
  initState,
  og,
  kuaishouJson,
  kuaishouDom,
  shareText,
  server,
  fallback,
}

/// 链接元数据解析结果。
class LinkMetadata {
  const LinkMetadata({
    required this.title,
    this.description,
    this.coverUrl,
    required this.platform,
    this.fromServer = false,
    this.confidence = 0,
    this.source = LinkParseSource.fallback,
    this.needsReview = true,
  });

  final String title;
  final String? description;
  final String? coverUrl;
  final Platform platform;
  final bool fromServer;
  /// 0.0–1.0，低于 0.55 建议用户确认。
  final double confidence;
  final LinkParseSource source;
  final bool needsReview;

  bool get isHighConfidence => confidence >= 0.55 && !needsReview;
}

/// 客户端 OG + Supabase Edge Function + 平台兜底。
class LinkMetadataService {
  LinkMetadataService({Dio? dio}) : _dio = dio ?? _createDio();

  final Dio _dio;

  static const _mobileUserAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0 Mobile Safari/537.36';

  static Dio _createDio() {
    return Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 20),
        followRedirects: true,
        maxRedirects: 8,
        headers: <String, dynamic>{
          'User-Agent': _mobileUserAgent,
          'Accept': 'text/html,application/xhtml+xml',
          'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
        },
      ),
    );
  }

  /// 将 OG 相对路径转为绝对 URL（//cdn、/path/img.jpg 等）
  static String? absolutizeImageUrl(String? imageUrl, String pageUrl) {
    if (imageUrl == null || imageUrl.trim().isEmpty) return null;
    var trimmed = imageUrl.trim();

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

  Future<LinkMetadata> resolve(String url, {String? shareText}) async {
    debugPrint('LinkMetadataService.resolve: url=$url');
    final platform = Platform.fromUrl(url);

    final client = await _resolveClientOg(url, platform);
    debugPrint(
      'LinkMetadataService: client result - title=${client?.title}, coverUrl=${client?.coverUrl}',
    );
    if (client != null && _isUsefulMetadata(client, url)) {
      return _applyShareTextFallback(client, shareText, url);
    }

    final server = await _resolveSupabase(url, platform);
    debugPrint(
      'LinkMetadataService: server result - title=${server?.title}, coverUrl=${server?.coverUrl}',
    );
    if (server != null && _isUsefulMetadata(server, url)) {
      return _applyShareTextFallback(server, shareText, url);
    }

    final merged = _mergePartial(client, server, url, platform);
    if (merged != null && _isUsefulMetadata(merged, url)) {
      return _applyShareTextFallback(merged, shareText, url);
    }

    final fallback = _buildMetadata(
      title: _fallbackTitle(url, platform),
      description: _fallbackDescription(platform),
      coverUrl: null,
      url: url,
      platform: platform,
      source: LinkParseSource.fallback,
    );
    return _applyShareTextFallback(fallback, shareText, url);
  }

  static LinkMetadata _buildMetadata({
    required String? title,
    String? description,
    String? coverUrl,
    required String url,
    required Platform platform,
    required LinkParseSource source,
    bool fromServer = false,
  }) {
    final resolvedTitle = (title != null && title.trim().isNotEmpty)
        ? _cleanTitle(title)
        : _fallbackTitle(url, platform);
    final confidence = _computeConfidence(
      title: resolvedTitle,
      description: description,
      coverUrl: coverUrl,
      url: url,
      source: source,
    );
    final lowTitle = _isLowQualityTitle(resolvedTitle, url);
    return LinkMetadata(
      title: resolvedTitle,
      description: description?.trim().isNotEmpty == true
          ? description!.trim()
          : null,
      coverUrl: coverUrl,
      platform: platform,
      fromServer: fromServer,
      confidence: confidence,
      source: source,
      needsReview: confidence < 0.55 || lowTitle,
    );
  }

  static double _computeConfidence({
    required String? title,
    String? description,
    String? coverUrl,
    required String url,
    required LinkParseSource source,
  }) {
    var score = 0.0;
    if (title != null && !_isLowQualityTitle(title, url)) {
      score += 0.45;
    } else if (title != null && title.trim().isNotEmpty) {
      score += 0.12;
    }
    if (description != null && description.trim().isNotEmpty) {
      score += 0.15;
    }
    if (coverUrl != null && coverUrl.trim().isNotEmpty) {
      score += 0.3;
    }
    switch (source) {
      case LinkParseSource.initState:
        score += 0.08;
      case LinkParseSource.kuaishouJson:
      case LinkParseSource.kuaishouDom:
        score += 0.05;
      case LinkParseSource.og:
        score += 0.04;
      case LinkParseSource.server:
        score += 0.06;
      case LinkParseSource.shareText:
        score += 0.02;
      case LinkParseSource.fallback:
        return score.clamp(0.0, 0.3);
    }
    return score.clamp(0.0, 1.0);
  }

  Future<LinkMetadata?> _resolveClientOg(String url, Platform platform) async {
    try {
      final fetched = await _fetchPageHtml(url);
      final body = fetched.body;
      final pageUrl = fetched.finalUrl;
      debugPrint(
        'LinkMetadataService: HTTP finalUrl=$pageUrl, body length=${body.length}',
      );
      if (body.isEmpty) return null;

      return _parseHtmlMetadata(body, pageUrl, platform);
    } catch (e) {
      debugPrint('LinkMetadataService: client fetch failed $e');
      return null;
    }
  }

  Future<({String body, String finalUrl})> _fetchPageHtml(String url) async {
    final headers = _buildFetchHeaders(url);
    final res = await _dio.get<String>(
      url,
      options: Options(
        responseType: ResponseType.plain,
        validateStatus: (s) => s != null && s < 500,
        headers: {
          ...headers,
          'Accept-Encoding': 'identity',
        },
      ),
    );
    var body = res.data ?? '';
    final finalUrl = res.realUri.toString();

    if (!_isKuaishouUrl(url) && !_isKuaishouUrl(finalUrl)) {
      return (body: body, finalUrl: finalUrl);
    }

    // Android/OkHttp 常把首包截在 ~96KB；对落地页再拉完整 HTML。
    final full = await _fetchKuaishouFullHtml(finalUrl);
    if (full.isNotEmpty && full.length >= body.length) {
      body = full;
    }

    return (body: body, finalUrl: finalUrl);
  }

  Future<String> _fetchKuaishouFullHtml(String pageUrl) async {
    try {
      final res = await _dio.get<String>(
        pageUrl,
        options: Options(
          responseType: ResponseType.plain,
          validateStatus: (s) => s != null && s < 500,
          headers: {
            ..._buildFetchHeaders(pageUrl),
            'Accept-Encoding': 'identity',
          },
        ),
      );
      var body = res.data ?? '';
      debugPrint(
        'LinkMetadataService: kuaishou full fetch (${body.length} bytes)',
      );
      if (_isIncompleteKuaishouHtml(body)) {
        debugPrint(
          'LinkMetadataService: kuaishou html incomplete (${body.length} bytes), supplementing',
        );
        body = await _supplementKuaishouHtml(pageUrl, body);
      }
      return body;
    } catch (e) {
      debugPrint('LinkMetadataService: kuaishou full fetch failed $e');
      return '';
    }
  }

  Future<String> _supplementKuaishouHtml(String pageUrl, String body) async {
    for (final range in ['bytes=100000-', 'bytes=80000-']) {
      final tail = await _fetchHtmlRange(pageUrl, range);
      if (tail == null || tail.isEmpty) continue;

      if (!_isIncompleteKuaishouHtml(tail)) {
        debugPrint(
          'LinkMetadataService: kuaishou tail $range ok (${tail.length} bytes)',
        );
        return tail;
      }

      final overlapEnd = body.length < 80000 ? body.length : 80000;
      final merged = '${body.substring(0, overlapEnd)}$tail';
      if (!_isIncompleteKuaishouHtml(merged)) {
        debugPrint(
          'LinkMetadataService: kuaishou merged $range ok (${merged.length} bytes)',
        );
        return merged;
      }
      if (merged.length > body.length) body = merged;
    }

    try {
      final retry = await _dio.get<String>(
        pageUrl,
        options: Options(
          responseType: ResponseType.plain,
          validateStatus: (s) => s != null && s < 500,
          headers: {
            ..._buildFetchHeaders(pageUrl),
            'Accept-Encoding': 'identity',
          },
        ),
      );
      final retryBody = retry.data ?? '';
      if (retryBody.length > body.length && !_isIncompleteKuaishouHtml(retryBody)) {
        debugPrint(
          'LinkMetadataService: kuaishou identity retry (${retryBody.length} bytes)',
        );
        return retryBody;
      }
      if (retryBody.length > body.length) body = retryBody;
    } catch (e) {
      debugPrint('LinkMetadataService: kuaishou identity retry failed $e');
    }

    return body;
  }

  Future<String?> _fetchHtmlRange(String pageUrl, String range) async {
    try {
      final res = await _dio.get<String>(
        pageUrl,
        options: Options(
          responseType: ResponseType.plain,
          validateStatus: (s) => s != null && s < 500,
          headers: {
            ..._buildFetchHeaders(pageUrl),
            'Range': range,
            'Accept-Encoding': 'identity',
          },
        ),
      );
      return res.data;
    } catch (e) {
      debugPrint('LinkMetadataService: range fetch failed $e');
      return null;
    }
  }

  static Map<String, String> _buildFetchHeaders(String url) {
    return {
      'User-Agent': _mobileUserAgent,
      'Accept': 'text/html,application/xhtml+xml',
      'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
      ..._requestHeadersFor(url),
    };
  }

  static bool _hasKuaishouMetadata(String body) {
    if (body.contains('window.INIT_STATE')) return true;
    if (RegExp(r'"photo"\s*:\s*\{').hasMatch(body) &&
        (body.contains('"userName"') || body.contains('"caption"'))) {
      return true;
    }
    if (body.contains('singlePicture') &&
        body.contains('"caption"') &&
        body.contains('"userName"')) {
      return true;
    }
    if (body.contains('class="text txt"') &&
        (body.contains('class="author"') || body.contains('work-info'))) {
      return true;
    }
    return false;
  }

  static bool _isIncompleteKuaishouHtml(String body) {
    if (body.length < 50000) return true;
    return !_hasKuaishouMetadata(body);
  }

  static LinkMetadata? _parseHtmlMetadata(
    String body,
    String url,
    Platform platform,
  ) {
    final doc = html_parser.parse(body);
    String? metaTag(String property) {
      final el = doc.querySelector('meta[property="$property"]') ??
          doc.querySelector('meta[name="$property"]');
      return el?.attributes['content']?.trim();
    }

    final ks = _isKuaishouUrl(url) ? _extractKuaishouFromBody(body) : null;
    debugPrint(
      'LinkMetadataService: ks extract - title=${ks?.title}, cover=${ks?.coverUrl}, '
      'desc=${ks?.description}, source=${ks?.source}',
    );

    var title = metaTag('og:title') ??
        metaTag('twitter:title') ??
        doc.querySelector('title')?.text.trim();
    if (_isLowQualityTitle(title, url)) title = null;
    title ??= ks?.title;

    var description = metaTag('og:description') ??
        metaTag('twitter:description') ??
        metaTag('description') ??
        ks?.description;
    final coverRaw = metaTag('og:image') ??
        metaTag('twitter:image') ??
        metaTag('twitter:image:src') ??
        metaTag('image');
    debugPrint('LinkMetadataService: raw meta - title=$title, coverRaw=$coverRaw');

    var cover = absolutizeImageUrl(coverRaw, url);
    if (!_isValidKuaishouCover(cover)) cover = null;
    cover ??= ks?.coverUrl;
    cover ??= _extractEmbeddedCover(body, url);
    if (!_isValidKuaishouCover(cover)) cover = null;
    debugPrint('LinkMetadataService: absolutized cover=$cover');

    if ((title == null || title.isEmpty) && cover == null) return null;

    final ogTitle = metaTag('og:title') ?? metaTag('twitter:title');
    final usedOgTitle = ogTitle != null &&
        !_isLowQualityTitle(ogTitle, url) &&
        title == _cleanTitle(ogTitle);
    final source = _resolveParseSource(
      ksSource: ks?.source,
      titleFromOg: usedOgTitle,
      hasKs: ks != null,
    );

    return _buildMetadata(
      title: title,
      description: description?.isNotEmpty == true ? description : null,
      coverUrl: cover,
      url: url,
      platform: platform,
      source: source,
    );
  }

  static LinkParseSource _resolveParseSource({
    required LinkParseSource? ksSource,
    required bool titleFromOg,
    required bool hasKs,
  }) {
    if (ksSource != null) return ksSource;
    if (titleFromOg || !hasKs) return LinkParseSource.og;
    return LinkParseSource.kuaishouJson;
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
      if (data['error'] != null) return null;

      final title = data['title']?.toString().trim();
      final coverRaw = data['coverUrl']?.toString();
      final hasTitle = title != null && title.isNotEmpty;
      final hasCover = coverRaw != null && coverRaw.trim().isNotEmpty;
      if (!hasTitle && !hasCover) return null;

      final sourceName = data['source']?.toString() ?? 'server';
      final source = _parseSourceName(sourceName);
      final serverConfidence = (data['confidence'] is num)
          ? (data['confidence'] as num).toDouble()
          : null;

      final meta = _buildMetadata(
        title: hasTitle ? title : null,
        description: data['description']?.toString(),
        coverUrl: absolutizeImageUrl(coverRaw, url),
        url: url,
        platform: platform,
        source: source,
        fromServer: true,
      );

      if (serverConfidence == null) return meta;
      return LinkMetadata(
        title: meta.title,
        description: meta.description,
        coverUrl: meta.coverUrl,
        platform: meta.platform,
        fromServer: true,
        confidence: serverConfidence,
        source: LinkParseSource.server,
        needsReview: serverConfidence < 0.55 ||
            _isLowQualityTitle(meta.title, url),
      );
    } catch (e) {
      debugPrint('LinkMetadataService: server resolve failed $e');
      return null;
    }
  }

  static LinkParseSource _parseSourceName(String name) {
    switch (name) {
      case 'init_state':
        return LinkParseSource.initState;
      case 'og':
        return LinkParseSource.og;
      case 'kuaishou_json':
        return LinkParseSource.kuaishouJson;
      case 'kuaishou_dom':
        return LinkParseSource.kuaishouDom;
      default:
        return LinkParseSource.server;
    }
  }

  static Map<String, String> _requestHeadersFor(String url) {
    final headers = <String, String>{};
    final lower = url.toLowerCase();
    if (lower.contains('kuaishou') ||
        lower.contains('chenzhongtech') ||
        lower.contains('gifshow')) {
      headers['Referer'] = 'https://www.kuaishou.com/';
    } else if (lower.contains('bilibili') || lower.contains('b23.tv')) {
      headers['Referer'] = 'https://www.bilibili.com/';
    } else if (lower.contains('xiaohongshu') || lower.contains('xhslink')) {
      headers['Referer'] = 'https://www.xiaohongshu.com/';
    }
    return headers;
  }

  static LinkMetadata? _mergePartial(
    LinkMetadata? client,
    LinkMetadata? server,
    String url,
    Platform platform,
  ) {
    if (client == null && server == null) return null;
    final title = _pickBetterTitle(
      client?.title,
      server?.title,
      url,
      platform,
    );
    final cover = client?.coverUrl ?? server?.coverUrl;
    final description = client?.description ?? server?.description;
    if (title == null && cover == null) return null;

    final source = server != null
        ? (client != null ? client.source : LinkParseSource.server)
        : (client?.source ?? LinkParseSource.og);

    return _buildMetadata(
      title: title,
      description: description,
      coverUrl: cover,
      url: url,
      platform: platform,
      source: source,
      fromServer: server != null,
    );
  }

  static String? _pickBetterTitle(
    String? a,
    String? b,
    String url,
    Platform platform,
  ) {
    final candidates = [a, b].whereType<String>().where((t) => t.isNotEmpty);
    for (final title in candidates) {
      if (!_isLowQualityTitle(title, url)) return _cleanTitle(title);
    }
    for (final title in candidates) {
      return _cleanTitle(title);
    }
    return null;
  }

  static LinkMetadata _applyShareTextFallback(
    LinkMetadata meta,
    String? shareText,
    String url,
  ) {
    if (!_isLowQualityTitle(meta.title, url)) return meta;
    final fromShare = ShareUrlExtractor.extractCompanionText(shareText);
    if (fromShare == null || fromShare.isEmpty) return meta;
    return _buildMetadata(
      title: fromShare,
      description: meta.description,
      coverUrl: meta.coverUrl,
      url: url,
      platform: meta.platform,
      source: LinkParseSource.shareText,
      fromServer: meta.fromServer,
    );
  }

  static bool _isUsefulMetadata(LinkMetadata meta, String url) {
    if (meta.coverUrl != null && meta.coverUrl!.isNotEmpty) return true;
    return meta.title.isNotEmpty && !_isLowQualityTitle(meta.title, url);
  }

  static bool _isLowQualityTitle(String? title, String url) {
    if (title == null || title.trim().isEmpty) return true;
    final trimmed = title.trim();
    const generic = {
      '快手',
      '快手短视频',
      'kuaishou',
      '抖音',
      '抖音短视频',
      '小红书',
      '微博',
      '知乎',
      'bilibili',
    };
    if (generic.contains(trimmed)) return true;
    if (trimmed == '快手内容收藏' || trimmed.endsWith('内容收藏')) {
      return trimmed.length <= 8;
    }
    final lower = url.toLowerCase();
    if (lower.contains('kuaishou') && trimmed == '快手') return true;
    return false;
  }

  static bool _isKuaishouUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('kuaishou') ||
        lower.contains('chenzhongtech') ||
        lower.contains('gifshow');
  }

  static bool _isValidKuaishouCover(String? url) {
    if (url == null || url.trim().isEmpty) return false;
    final lower = url.toLowerCase();
    if (lower.contains('admin-center')) return false;
    if (lower.contains('/udata/pkg/')) return false;
    if (lower.contains('open-in-browser')) return false;
    return lower.contains('yximgs.com') ||
        lower.contains('kwimgs.com') ||
        lower.contains('kwai.net');
  }

  /// 快手 H5 SSR：从页面 HTML / 内嵌 JSON 提取标题与封面。
  @visibleForTesting
  static ({String? title, String? description, String? coverUrl})?
      extractKuaishouFromBodyForTest(String body) {
    final ks = _extractKuaishouFromBody(body);
    if (ks == null) return null;
    return (title: ks.title, description: ks.description, coverUrl: ks.coverUrl);
  }

  static ({
    String? title,
    String? description,
    String? coverUrl,
    LinkParseSource source,
  })? _extractKuaishouFromBody(String body) {
    final fromInit = _extractKuaishouFromInitState(body);
    if (fromInit != null &&
        (fromInit.title != null || fromInit.coverUrl != null)) {
      return (
        title: fromInit.title,
        description: fromInit.description,
        coverUrl: fromInit.coverUrl,
        source: LinkParseSource.initState,
      );
    }

    final fromJson = _extractKuaishouFromJson(body);
    final fromRegex = _extractKuaishouFromDomRegex(body);
    final fromGlobal = _extractKuaishouFromGlobalRegex(body);
    var merged = _mergeKuaishouPartial(fromJson, fromRegex);
    merged = _mergeKuaishouPartial(merged, fromGlobal);

    if (merged != null &&
        (merged.title != null || merged.coverUrl != null)) {
      return (
        title: merged.title,
        description: merged.description,
        coverUrl: merged.coverUrl,
        source: fromJson != null
            ? LinkParseSource.kuaishouJson
            : LinkParseSource.kuaishouDom,
      );
    }

    try {
      final fromDom =
          _extractKuaishouFromDom(html_parser.parse(body), body);
      merged = _mergeKuaishouPartial(merged, fromDom);
    } catch (e) {
      debugPrint('LinkMetadataService: kuaishou dom parse failed $e');
    }
    if (merged == null) return null;
    return (
      title: merged.title,
      description: merged.description,
      coverUrl: merged.coverUrl,
      source: LinkParseSource.kuaishouDom,
    );
  }

  static Map<String, dynamic>? _parseKuaishouInitState(String body) {
    const marker = 'window.INIT_STATE = ';
    final start = body.indexOf(marker);
    if (start < 0) return null;
    final jsonStart = start + marker.length;
    final scriptEnd = body.indexOf('</script>', jsonStart);
    if (scriptEnd <= jsonStart) return null;
    try {
      final decoded = jsonDecode(body.substring(jsonStart, scriptEnd));
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (e) {
      debugPrint('LinkMetadataService: INIT_STATE json decode failed $e');
    }
    return null;
  }

  static Map<String, dynamic>? _findKuaishouPhotoNode(
    dynamic node, {
    int depth = 0,
  }) {
    if (depth > 8) return null;
    if (node is Map) {
      final photo = node['photo'];
      if (photo is Map &&
          (photo.containsKey('caption') || photo.containsKey('userName'))) {
        return Map<String, dynamic>.from(photo);
      }
      for (final value in node.values) {
        final found = _findKuaishouPhotoNode(value, depth: depth + 1);
        if (found != null) return found;
      }
    } else if (node is List) {
      for (final item in node) {
        final found = _findKuaishouPhotoNode(item, depth: depth + 1);
        if (found != null) return found;
      }
    }
    return null;
  }

  static String? _coverFromPhotoMap(Map<String, dynamic> photo) {
    final coverUrls = photo['coverUrls'];
    if (coverUrls is List) {
      for (final item in coverUrls) {
        if (item is Map) {
          final url = item['url']?.toString();
          if (_isValidKuaishouCover(url)) return _decodeHtmlEntities(url!);
        }
      }
    }
    final headUrls = photo['headUrls'];
    if (headUrls is List) {
      for (final item in headUrls) {
        if (item is Map) {
          final url = item['url']?.toString();
          if (_isValidKuaishouCover(url)) return _decodeHtmlEntities(url!);
        }
      }
    }
    for (final key in ['headUrl', 'headurl']) {
      final url = photo[key]?.toString();
      if (_isValidKuaishouCover(url)) return _decodeHtmlEntities(url!);
    }
    return null;
  }

  static ({String? title, String? description, String? coverUrl})?
      _extractKuaishouFromInitState(String body) {
    final state = _parseKuaishouInitState(body);
    if (state == null) return null;
    final photo = _findKuaishouPhotoNode(state);
    if (photo == null) return null;

    final titled = _kuaishouTitleFromFields(
      body: body,
      caption: photo['caption']?.toString(),
      userName: photo['userName']?.toString(),
    );
    final cover = _coverFromPhotoMap(photo) ?? _extractEmbeddedCover(body, '');
    if (titled.title == null && cover == null) return null;
    return (
      title: titled.title,
      description: titled.description,
      coverUrl: cover,
    );
  }

  static ({String? title, String? description, String? coverUrl})?
      _extractKuaishouFromGlobalRegex(String body) {
    if (!body.contains('singlePicture') &&
        !body.contains('window.INIT_STATE')) {
      return null;
    }

    final captions = _allMatches(
      body,
      RegExp(r'"caption"\s*:\s*"([^"]*)"'),
    );
    final users = _allMatches(
      body,
      RegExp(r'"userName"\s*:\s*"([^"]+)"'),
    );
    final caption = captions.isNotEmpty ? captions.last : null;
    final userName = users.isNotEmpty ? users.last : null;

    final titled = _kuaishouTitleFromFields(
      body: body,
      caption: caption,
      userName: userName,
    );
    final cover = _firstValidKuaishouCover([
      ..._allMatches(
        body,
        RegExp(
          r'"coverUrls"\s*:\s*\[[^\]]*"url"\s*:\s*"(https://[^"]*yximgs\.com/upic/[^"]+)"',
        ),
      ),
      _extractEmbeddedCover(body, 'kuaishou.com'),
      ..._allMatches(
        body,
        RegExp(r'"headUrl"\s*:\s*"(https://[^"]+)"', caseSensitive: false),
      ),
    ]);

    if (titled.title == null && cover == null) return null;
    return (
      title: titled.title,
      description: titled.description,
      coverUrl: cover,
    );
  }

  static ({String? title, String? description, String? coverUrl})?
      _extractKuaishouFromJson(String body) {
    final photoSlice = _extractPhotoJsonSlice(body);
    if (photoSlice == null &&
        !body.contains('singlePicture') &&
        !body.contains('"caption"')) {
      return null;
    }
    final searchIn = photoSlice ?? body;

    final cover = _firstValidKuaishouCover([
      ..._allMatches(
        searchIn,
        RegExp(
          r'"url"\s*:\s*"(https://[^"]*yximgs\.com/upic/[^"]+)"',
          caseSensitive: false,
        ),
      ),
      ..._allMatches(
        searchIn,
        RegExp(
          r'"url"\s*:\s*"(https://[^"]*yximgs\.com/[^"]+)"',
          caseSensitive: false,
        ),
      ),
      _extractEmbeddedCover(body, 'kuaishou.com'),
      _firstMatch(
        searchIn,
        RegExp(r'"headurl"\s*:\s*"(https://[^"]+)"', caseSensitive: false),
      ),
      _firstMatch(
        searchIn,
        RegExp(r'"headUrl"\s*:\s*"(https://[^"]+)"', caseSensitive: false),
      ),
    ]);

    final userName = _firstMatch(
      searchIn,
      RegExp(r'"userName"\s*:\s*"([^"]+)"'),
    );
    final caption = _firstMatch(
      searchIn,
      RegExp(r'"caption"\s*:\s*"([^"]*)"'),
    );

    final titled = _kuaishouTitleFromFields(
      body: body,
      caption: caption,
      userName: userName,
    );
    if (titled.title == null && cover == null) return null;
    return (
      title: titled.title,
      description: titled.description,
      coverUrl: cover,
    );
  }

  static ({String? title, String? description, String? coverUrl})?
      _extractKuaishouFromDomRegex(String body) {
    final desc = _firstMatch(
      body,
      RegExp(r'class="text txt"[^>]*>([^<]+)', caseSensitive: false),
    );
    final author = _firstMatch(
      body,
      RegExp(
        r'class="author"[\s\S]{0,400}?class="txt"[^>]*>([^<]+)',
        caseSensitive: false,
      ),
    );

    final titled = _kuaishouTitleFromFields(
      body: body,
      caption: desc,
      userName: author,
    );

    final cover = _firstValidKuaishouCover([
      _firstMatch(
        body,
        RegExp(
          r'<img[^>]*class="image"[^>]*src="(https://[^"]+)"',
          caseSensitive: false,
        ),
      ),
      _firstMatch(
        body,
        RegExp(
          r'<img[^>]*class="avatar-image"[^>]*src="(https://[^"]+)"',
          caseSensitive: false,
        ),
      ),
      _firstMatch(
        body,
        RegExp(
          r'background-image:url\((https://[^)]*yximgs\.com[^)]*)\)',
          caseSensitive: false,
        ),
      ),
    ]);

    if (titled.title == null && cover == null) return null;
    return (
      title: titled.title,
      description: titled.description,
      coverUrl: cover,
    );
  }

  static ({String? title, String? description, String? coverUrl})?
      _extractKuaishouFromDom(dynamic doc, String body) {
    String? pickText(String selector) {
      final el = doc.querySelector(selector);
      final text = el?.text.trim();
      if (text == null || text.isEmpty) return null;
      return text;
    }

    final desc =
        pickText('span.text.txt') ?? pickText('.desc span.text') ?? pickText('.desc .text');
    final author =
        pickText('.author .txt') ?? pickText('.work-info .txt');

    final titled = _kuaishouTitleFromFields(
      body: body,
      caption: desc,
      userName: author,
    );

    final cover = _firstValidKuaishouCover([
      doc.querySelector('img.image')?.attributes['src'],
      doc.querySelector('img.avatar-image')?.attributes['src'],
      RegExp(
        r'<img[^>]*class="image"[^>]*src="(https://[^"]+)"',
        caseSensitive: false,
      ).firstMatch(body)?.group(1),
      RegExp(
        r'<img[^>]*class="avatar-image"[^>]*src="(https://[^"]+)"',
        caseSensitive: false,
      ).firstMatch(body)?.group(1),
    ]);

    if (titled.title == null && cover == null) return null;
    return (
      title: titled.title,
      description: titled.description,
      coverUrl: cover,
    );
  }

  static ({String? title, String? description}) _kuaishouTitleFromFields({
    required String body,
    String? caption,
    String? userName,
  }) {
    String? title;
    String? description;
    if (_isMeaningfulCaption(caption)) {
      title = caption;
      if (userName != null && userName.isNotEmpty) {
        description = userName.startsWith('@') ? userName : '@$userName';
      }
    } else if (userName != null && userName.isNotEmpty) {
      title = userName.startsWith('@') ? userName : '@$userName';
    } else {
      final shareUser = _firstMatch(
        body,
        RegExp(r'"shareTitle"\s*:\s*"分享了@([^"\s]+)'),
      );
      if (shareUser != null && shareUser.isNotEmpty) {
        title = '@$shareUser';
      }
    }
    return (title: title, description: description);
  }

  static ({String? title, String? description, String? coverUrl})?
      _mergeKuaishouPartial(
    ({String? title, String? description, String? coverUrl})? a,
    ({String? title, String? description, String? coverUrl})? b,
  ) {
    if (a == null) return b;
    if (b == null) return a;
    return (
      title: a.title ?? b.title,
      description: a.description ?? b.description,
      coverUrl: a.coverUrl ?? b.coverUrl,
    );
  }

  static String? _extractPhotoJsonSlice(String body) {
    for (final match in RegExp(r'"photo"\s*:\s*\{').allMatches(body)) {
      final slice = _sliceUntilSerialInfo(body, match.start);
      if (slice.contains('"singlePicture"') ||
          slice.contains('"userName"') ||
          slice.contains('"caption"')) {
        return slice;
      }
    }
    return null;
  }

  static String _sliceUntilSerialInfo(String body, int start) {
    final end = body.indexOf('"serialInfo"', start);
    if (end > start) return body.substring(start, end);
    final safeEnd = (start + 15000).clamp(0, body.length);
    return body.substring(start, safeEnd);
  }

  static bool _isMeaningfulCaption(String? caption) {
    if (caption == null || caption.trim().isEmpty) return false;
    if (caption == '...') return false;
    return caption.trim().length > 2;
  }

  static String? _firstValidKuaishouCover(List<String?> candidates) {
    for (final raw in candidates) {
      if (raw == null) continue;
      final decoded = _decodeHtmlEntities(raw);
      if (_isValidKuaishouCover(decoded)) return decoded;
    }
    return null;
  }

  static String? _firstMatch(String body, RegExp pattern) {
    return pattern.firstMatch(body)?.group(1);
  }

  static List<String> _allMatches(String body, RegExp pattern) {
    return pattern
        .allMatches(body)
        .map((m) => m.group(1))
        .whereType<String>()
        .toList();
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
      r'https?://p\d+\.a\.yximgs\.com/upic/[^"\s<>]+\.jpg',
      caseSensitive: false,
    );
    final jpg = jpgPattern.firstMatch(body)?.group(0);
    if (jpg != null) return _decodeHtmlEntities(jpg);

    final anyUpic = RegExp(
      r'https?://[^"\s<>]*yximgs\.com/upic/[^"\s<>]+\.(?:jpg|jpeg|webp)',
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
