import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';

/// Keep in sync with source/weekend-share/server.mjs. Never try to resolve a
/// short link here. That would contact a third party during local preview.
final _publicSource = RegExp(
  r'^https://(?:'
  r'(?:www\.)?xiaohongshu\.com/(?:explore|discovery/item)/[0-9a-fA-F]+|'
  r'(?:www\.|m\.)?dianping\.com/(?:shop|review)/[A-Za-z0-9]+|'
  r'(?:www\.|m\.)?bilibili\.com/video/(?:BV[A-Za-z0-9]+|av[0-9]+)|'
  r'(?:www\.)?douyin\.com/video/[0-9]+|'
  r'mp\.weixin\.qq\.com/s/[A-Za-z0-9_-]+|'
  r'(?:xhslink\.com/(?:a/|o/)?|b23\.tv/|v\.douyin\.com/|m\.tb\.cn/h\.|dpurl\.cn/)[a-zA-Z0-9_-]+'
  r')/?$',
);

bool isPublicSource(String url) =>
    url.length <= 2048 && _publicSource.hasMatch(url);

class PublishReceipt {
  const PublishReceipt({
    required this.url,
    required this.expiresAt,
    required this.active,
  });

  final String url;
  final DateTime expiresAt;
  final bool active;
}

class PublishException implements Exception {
  const PublishException(this.message);

  final String message;

  @override
  String toString() => message;
}

final _sensitiveText = RegExp(
  r'https?://|口令|提取码|邀请码|密码|token=|[\x00-\x1f]',
  caseSensitive: false,
);

const _badPreview = PublishException('请检查清单内容，取消勾选无法公开的出处后重试。');
const _unknown = PublishException('暂时无法确认链接状态，请联网重试或复制编号文字。');

/// Only copy the fields confirmed in the preview. No serialization of domain
/// objects, free-form share text, metadata, file paths or private notes.
Map<String, dynamic> _publicSnapshot(Map<String, dynamic> input) {
  String field(Map row, String key, int limit, {bool required = false}) {
    final value = row[key] ?? '';
    if (value is! String ||
        value.length > limit ||
        (key != 'url' && _sensitiveText.hasMatch(value)) ||
        (required && value.trim().isEmpty)) {
      throw _badPreview;
    }
    return value;
  }

  final items = input['items'];
  final version = input['version'];
  final mode = input['mode'] ?? 'choice';
  if (version is! int ||
      version <= 0 ||
      !const ['choice', 'route'].contains(mode) ||
      items is! List ||
      items.isEmpty ||
      items.length > 200) {
    throw _badPreview;
  }
  return {
    'title': field(input, 'title', 120, required: true),
    'version': version,
    'mode': mode,
    'items': items.map((row) {
      if (row is! Map) throw _badPreview;
      final image = field(row, 'image', 32);
      final sources = row['sources'] ?? [];
      if (!const [
            '',
            'river',
            'courtyard',
            'north',
            'noodles',
            'tart',
            'plate',
          ].contains(image) ||
          sources is! List) {
        throw _badPreview;
      }
      final seen = <String>{};
      final links = <Map<String, String>>[];
      for (final source in sources) {
        if (source is! Map) throw _badPreview;
        final url = field(source, 'url', 2048);
        if (!isPublicSource(url)) throw _badPreview;
        if (seen.add(url)) {
          links.add({
            'url': url,
            'label': field(source, 'label', 120, required: true),
          });
        }
      }
      return {
        'name': field(row, 'name', 120, required: true),
        'reason': field(row, 'reason', 300),
        'question': field(row, 'question', 300),
        'image': image,
        'sources': links,
      };
    }).toList(),
  };
}

class WeekendPublisher {
  WeekendPublisher({
    String baseUrl = const String.fromEnvironment('WEEKEND_SHARE_URL'),
    Dio? client,
  }) : _origin = Uri.tryParse(baseUrl),
       _client = client ?? Dio(BaseOptions(connectTimeout: _timeout));

  static const _timeout = Duration(seconds: 8);
  final Uri? _origin;
  final Dio _client;

  bool get configured {
    final uri = _origin;
    return uri != null &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment &&
        (uri.path == '' || uri.path == '/') &&
        (uri.scheme == 'https' ||
            uri.scheme == 'http' &&
                const ['localhost', '127.0.0.1', '::1'].contains(uri.host));
  }

  /// Persist this secret with the confirmed local snapshot *before* publishing.
  /// Reuse for retries and management only. Never put it in the reader URL.
  String newKey() {
    final random = Random.secure();
    return base64Url
        .encode(List.generate(32, (_) => random.nextInt(256)))
        .replaceAll('=', '');
  }

  Future<PublishReceipt> publish(
    String key,
    Map<String, dynamic> snapshot,
  ) async {
    final data = _publicSnapshot(snapshot);
    try {
      return (await _request('POST', key, data))!;
    } on DioException {
      // A response can be lost after the service committed the snapshot.
      final found = await lookup(key);
      if (found != null) return found;
      throw _unknown;
    }
  }

  Future<PublishReceipt?> lookup(String key) async {
    try {
      return await _request('GET', key);
    } on DioException {
      throw _unknown;
    }
  }

  Future<void> revoke(String key) async {
    try {
      final receipt = await _request('DELETE', key);
      if (receipt?.active == false) return;
    } on DioException {
      // Do not mark the local copy revoked on a transport error.
    } on PublishException {
      // A malformed response is not a confirmation either.
    }
    throw const PublishException('撤回尚未生效，链接可能仍可打开，请联网重试。');
  }

  Future<PublishReceipt?> _request(
    String method,
    String key, [
    Map? data,
  ]) async {
    if (!configured) {
      throw const PublishException('暂未配置发布服务，可以先复制编号文字。');
    }
    if (!RegExp(r'^[a-zA-Z0-9_-]{43}$').hasMatch(key)) throw _unknown;
    final response = await _client.requestUri<dynamic>(
      _origin!.resolve('/api/share'),
      data: data,
      options: Options(
        method: method,
        headers: {'Authorization': 'Bearer $key'},
        contentType: Headers.jsonContentType,
        followRedirects: false,
        sendTimeout: data == null ? null : _timeout,
        receiveTimeout: _timeout,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    switch (response.statusCode) {
      case 404 when method == 'GET':
        return null;
      case 423:
        throw const PublishException('已暂停新发布，仍可复制文字或撤回旧链接。');
      case 429:
        throw const PublishException('发布过于频繁，请稍后再试。');
      case 400:
      case 413:
      case 422:
        throw _badPreview;
      case 200:
      case 201:
        final body = response.data;
        if (body is Map &&
            body['id'] is String &&
            RegExp(r'^[a-zA-Z0-9_-]{24}$').hasMatch(body['id']) &&
            body['expiresAt'] is int &&
            body['expiresAt'] > 0 &&
            body['expiresAt'] <= 8640000000000000 &&
            body['active'] is bool) {
          return PublishReceipt(
            url: _origin.resolve('/s/${body['id']}').toString(),
            expiresAt: DateTime.fromMillisecondsSinceEpoch(body['expiresAt']),
            active: body['active'],
          );
        }
    }
    throw _unknown;
  }
}
