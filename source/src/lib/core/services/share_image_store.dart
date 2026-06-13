import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// 将系统分享得到的临时图片复制到应用文档目录，避免路径失效。
class ShareImageStore {
  static const _subdir = 'fragment_covers';
  static const _mobileUserAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0 Mobile Safari/537.36';

  Future<String?> persistIfNeeded(String? sourcePath) async {
    final trimmed = sourcePath?.trim() ?? '';
    if (trimmed.isEmpty) return null;

    final source = File(trimmed);
    if (!await source.exists()) return null;

    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$_subdir');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final ext = _safeExt(trimmed);
    final dest = File('${dir.path}/${const Uuid().v4()}.$ext');
    await source.copy(dest.path);
    return dest.path;
  }

  String _safeExt(String path) {
    final dot = path.lastIndexOf('.');
    if (dot <= 0 || dot >= path.length - 1) return 'jpg';
    final ext = path.substring(dot + 1).toLowerCase();
    const allowed = {'jpg', 'jpeg', 'png', 'webp', 'heic'};
    if (allowed.contains(ext)) return ext;
    return 'jpg';
  }

  /// 下载远程封面到本地，避免 CDN Referer 导致列表/审核页裂图。
  Future<String?> cacheRemoteCover(
    String imageUrl, {
    String? refererUrl,
  }) async {
    final url = imageUrl.trim();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      return null;
    }

    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          responseType: ResponseType.bytes,
        ),
      );
      final headers = <String, String>{
        'User-Agent': _mobileUserAgent,
        'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
      };
      final referer = _refererForImage(url, refererUrl);
      if (referer != null) headers['Referer'] = referer;

      final res = await dio.get<List<int>>(url, options: Options(headers: headers));
      final bytes = res.data;
      if (bytes == null || bytes.isEmpty) return null;

      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/$_subdir');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final ext = _safeExt(url);
      final dest = File('${dir.path}/${const Uuid().v4()}.$ext');
      await dest.writeAsBytes(bytes, flush: true);
      return dest.path;
    } catch (_) {
      return null;
    }
  }

  String? _refererForImage(String imageUrl, String? pageUrl) {
    final page = pageUrl?.trim() ?? '';
    if (page.startsWith('http://') || page.startsWith('https://')) {
      return page;
    }
    final host = Uri.tryParse(imageUrl)?.host.toLowerCase() ?? '';
    if (host.contains('yximgs.com') || host.contains('kwimgs.com')) {
      return 'https://www.kuaishou.com/';
    }
    if (host.contains('hdslb.com')) return 'https://www.bilibili.com';
    if (host.contains('xhscdn.com')) return 'https://www.xiaohongshu.com/';
    return null;
  }
}
