import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../share/share_url_extractor.dart';

/// 系统分享 / iOS Extension / Deep link 统一入口。
class IncomingShareCoordinator {
  IncomingShareCoordinator._();
  static final IncomingShareCoordinator instance = IncomingShareCoordinator._();

  static const _iosChannel = MethodChannel('com.nightelf.lianji/share');

  StreamSubscription<List<SharedMediaFile>>? _mediaSub;
  final List<VoidCallback> _refreshListeners = [];
  bool _initialized = false;
  String? _pendingUrl;

  /// 是否有待处理的系统分享链接（剪贴板检测应让路）
  bool get hasPendingShare =>
      _pendingUrl != null && _pendingUrl!.trim().isNotEmpty;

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

    try {
      final initial = await ReceiveSharingIntent.instance.getInitialMedia();
      _handleMediaList(initial);
      _mediaSub =
          ReceiveSharingIntent.instance.getMediaStream().listen(_handleMediaList);
    } catch (e) {
      debugPrint('IncomingShareCoordinator: receive_sharing_intent $e');
    }

    _iosChannel.setMethodCallHandler(_onIosMethod);
    await _consumeIosPendingShare();
  }

  Future<void> _onIosMethod(MethodCall call) async {
    if (call.method == 'pendingShareUrl') {
      final url = ShareUrlExtractor.extract(call.arguments as String?);
      if (url != null) _openReview(url);
    }
  }

  Future<void> _consumeIosPendingShare() async {
    try {
      final raw =
          await _iosChannel.invokeMethod<String>('consumePendingShareUrl');
      final url = ShareUrlExtractor.extract(raw);
      if (url != null) {
        _pendingUrl = url;
        _scheduleOpenReview();
      }
    } catch (_) {}
  }

  void handleAppLinkUri(Uri? uri) {
    if (uri == null) return;
    if (uri.scheme != 'lianji') return;
    final url = ShareUrlExtractor.extract(uri.queryParameters['url']) ??
        ShareUrlExtractor.extract(uri.toString());
    if (url != null) _openReview(url);
  }

  void _handleMediaList(List<SharedMediaFile> files) {
    for (final file in files) {
      final url = ShareUrlExtractor.extract(file.path) ??
          ShareUrlExtractor.extract(file.message);
      if (url != null) {
        _openReview(url);
        break;
      }
    }
  }

  void _openReview(String url) {
    _pendingUrl = url;
    _scheduleOpenReview();
  }

  void _scheduleOpenReview() {
    final url = _pendingUrl;
    if (url == null || url.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final current = _pendingUrl;
      if (current == null) return;
      _pendingUrl = null;
      final encoded = Uri.encodeComponent(current);
      try {
        if (Modular.to.path.contains('/share/review')) {
          Modular.to.pushReplacementNamed('/share/review?url=$encoded');
        } else {
          Modular.to.pushNamed('/share/review?url=$encoded');
        }
      } catch (e) {
        debugPrint('IncomingShareCoordinator navigate failed: $e');
        _pendingUrl = current;
      }
    });
  }

  Future<void> onAppResumed() async {
    await _consumeIosPendingShare();
  }

  void dispose() {
    _mediaSub?.cancel();
  }
}
