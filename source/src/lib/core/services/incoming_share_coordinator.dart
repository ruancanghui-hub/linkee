import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../share/share_url_extractor.dart';

class ShareImportPayload {
  const ShareImportPayload({this.url, this.title, this.text, this.imagePath});

  final String? url;
  final String? title;
  final String? text;
  final String? imagePath;

  bool get isEmpty {
    final noUrl = url == null || url!.trim().isEmpty;
    final noTitle = title == null || title!.trim().isEmpty;
    final noText = text == null || text!.trim().isEmpty;
    final noImage = imagePath == null || imagePath!.trim().isEmpty;
    return noUrl && noTitle && noText && noImage;
  }

  Map<String, String> toMap() {
    final data = <String, String>{};
    if (url != null && url!.trim().isNotEmpty) data['url'] = url!.trim();
    if (title != null && title!.trim().isNotEmpty) {
      data['title'] = title!.trim();
    }
    if (text != null && text!.trim().isNotEmpty) data['text'] = text!.trim();
    if (imagePath != null && imagePath!.trim().isNotEmpty) {
      data['imagePath'] = imagePath!.trim();
    }
    return data;
  }

  ShareImportPayload merge(ShareImportPayload other) {
    return ShareImportPayload(
      url: (other.url?.trim().isNotEmpty == true) ? other.url : url,
      title: (other.title?.trim().isNotEmpty == true) ? other.title : title,
      text: (other.text?.trim().isNotEmpty == true) ? other.text : text,
      imagePath: (other.imagePath?.trim().isNotEmpty == true)
          ? other.imagePath
          : imagePath,
    );
  }

  static ShareImportPayload? fromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final payload = ShareImportPayload(
        url: decoded['url']?.toString(),
        title: decoded['title']?.toString(),
        text: decoded['text']?.toString(),
        imagePath: decoded['imagePath']?.toString(),
      );
      return payload.isEmpty ? null : payload;
    } catch (_) {
      return null;
    }
  }
}

/// 系统分享 / iOS Extension / Deep link 统一入口。
class IncomingShareCoordinator {
  IncomingShareCoordinator._();
  static final IncomingShareCoordinator instance = IncomingShareCoordinator._();

  static const _iosChannel = MethodChannel('com.nightelf.lianji/share');

  StreamSubscription<List<SharedMediaFile>>? _mediaSub;
  final List<VoidCallback> _refreshListeners = [];
  bool _initialized = false;
  ShareImportPayload? _pendingPayload;

  /// 是否有待处理的系统分享链接（剪贴板检测应让路）
  bool get hasPendingShare =>
      _pendingPayload != null && !_pendingPayload!.isEmpty;

  ShareImportPayload? consumePendingPayload() {
    final value = _pendingPayload;
    _pendingPayload = null;
    return value;
  }

  void addRefreshListener(VoidCallback listener) {
    _refreshListeners.add(listener);
  }

  void removeRefreshListener(VoidCallback listener) {
    _refreshListeners.remove(listener);
  }

  void notifyRefreshed() {
    for (final l in List<VoidCallback>.from(_refreshListeners)) {
      l();
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    _iosChannel.setMethodCallHandler(_onIosMethod);

    try {
      final initial = await ReceiveSharingIntent.instance.getInitialMedia();
      debugPrint('IncomingShareCoordinator: getInitialMedia() = $initial');
      _handleMediaList(initial);
      _mediaSub = ReceiveSharingIntent.instance.getMediaStream().listen(
        _handleMediaList,
      );
    } catch (e) {
      debugPrint('IncomingShareCoordinator: receive_sharing_intent $e');
    }

    await _consumeIosPendingShare();
  }

  Future<void> _onIosMethod(MethodCall call) async {
    if (call.method == 'weekendWidgetOpened') {
      notifyRefreshed();
      return;
    }
    if (call.method == 'pendingShareUrl') {
      final url = ShareUrlExtractor.extract(call.arguments as String?);
      if (url != null) _openReviewPayload(ShareImportPayload(url: url));
    }
  }

  Future<void> _consumeIosPendingShare() async {
    try {
      final rawPayload = await _iosChannel.invokeMethod<String>(
        'consumePendingSharePayload',
      );
      final payload = ShareImportPayload.fromJsonString(rawPayload);
      if (payload != null) {
        _pendingPayload = payload;
        _scheduleOpenReview();
        return;
      }

      final raw = await _iosChannel.invokeMethod<String>(
        'consumePendingShareUrl',
      );
      final url = ShareUrlExtractor.extract(raw);
      if (url != null) {
        _pendingPayload = ShareImportPayload(url: url);
        _scheduleOpenReview();
      }
    } catch (_) {}
  }

  void handleAppLinkUri(Uri? uri) {
    if (uri == null) return;
    if (uri.scheme != 'lianji') return;
    final url =
        ShareUrlExtractor.extract(uri.queryParameters['url']) ??
        ShareUrlExtractor.extract(uri.toString());
    if (url != null) _openReviewPayload(ShareImportPayload(url: url));
  }

  void _handleMediaList(List<SharedMediaFile> files) {
    debugPrint(
      'IncomingShareCoordinator: _handleMediaList() called with ${files.length} files',
    );
    // 合并所有文件的数据，避免只取第一个导致图片丢失
    String? mergedUrl;
    String? mergedText;
    String? mergedImagePath;

    for (final file in files) {
      debugPrint(
        'IncomingShareCoordinator: file - path=${file.path}, message=${file.message}, type=${file.type}',
      );
      // URL: 优先取第一个找到的
      if (mergedUrl == null) {
        mergedUrl =
            ShareUrlExtractor.extract(file.path) ??
            ShareUrlExtractor.extract(file.message);
      }
      // Android 常把「正文+链接」放在 path，需剥离 URL 后保留标题文案
      final pathCompanion = ShareUrlExtractor.extractCompanionText(file.path);
      if (pathCompanion != null) {
        mergedText = mergedText == null
            ? pathCompanion
            : '$mergedText\n$pathCompanion';
      }
      // 图片: 优先取第一个找到的图片
      if (mergedImagePath == null && _looksLikeImagePath(file.path)) {
        mergedImagePath = file.path;
      }
      // 文本: 合并 message 字段
      if (file.message?.trim().isNotEmpty == true) {
        final messageCompanion =
            ShareUrlExtractor.extractCompanionText(file.message) ??
            file.message!.trim();
        mergedText = mergedText == null
            ? messageCompanion
            : '$mergedText\n$messageCompanion';
      }
    }

    debugPrint(
      'IncomingShareCoordinator: merged - url=$mergedUrl, imagePath=$mergedImagePath',
    );
    if (mergedUrl != null || mergedImagePath != null || mergedText != null) {
      _openReviewPayload(
        ShareImportPayload(
          url: mergedUrl,
          text: mergedText?.trim(),
          imagePath: mergedImagePath,
        ),
      );
    }
  }

  bool _looksLikeImagePath(String? path) {
    if (path == null || path.isEmpty) return false;
    final lower = path.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.heic');
  }

  void _openReviewPayload(ShareImportPayload payload) {
    if (payload.isEmpty) return;
    if (_pendingPayload == null) {
      _pendingPayload = payload;
    } else {
      _pendingPayload = _pendingPayload!.merge(payload);
    }
    _scheduleOpenReview();
  }

  void _scheduleOpenReview() {
    final payload = _pendingPayload;
    if (payload == null || payload.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final current = _pendingPayload;
      if (current == null) return;
      final encodedUrl = current.url == null
          ? null
          : Uri.encodeComponent(current.url!);
      try {
        final route = encodedUrl == null
            ? '/share/review'
            : '/share/review?url=$encodedUrl';
        if (Modular.to.path.contains('/share/review')) {
          Modular.to.pushReplacementNamed(route);
        } else {
          Modular.to.pushNamed(route);
        }
      } catch (e) {
        debugPrint('IncomingShareCoordinator navigate failed: $e');
        _pendingPayload = current;
      }
    });
  }

  Future<void> onAppResumed() async {
    await _consumeIosPendingShare();
  }

  void dispose() {
    _mediaSub?.cancel();
    _iosChannel.setMethodCallHandler(null);
    _initialized = false;
  }
}
