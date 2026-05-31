import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../modules/main/main_controller.dart';
import '../../modules/share/share_review_widgets.dart';
import '../../shared/utils/modular_nav_context.dart';
import '../../shared/utils/sp_utils.dart';
import '../share/share_url_extractor.dart';
import 'incoming_share_coordinator.dart';

/// 剪贴板链接检测：在首页弹出审核收藏底部 Sheet。
class ClipboardLinkCoordinator {
  ClipboardLinkCoordinator._();
  static final ClipboardLinkCoordinator instance = ClipboardLinkCoordinator._();

  static const _keyUrl = 'clipboard_prompt_url';
  static const _keyTimeMs = 'clipboard_prompt_time_ms';
  static const _dedupeWindow = Duration(hours: 24);

  bool _checking = false;
  bool _sheetVisible = false;

  bool get isSheetVisible => _sheetVisible;

  /// [onHomeTab] 为 true 时仅在首页 Tab 触发；resume 场景传 true。
  Future<void> check({required bool onHomeTab}) async {
    if (_checking || _sheetVisible) return;
    if (!onHomeTab) return;
    if (IncomingShareCoordinator.instance.hasPendingShare) return;
    if (!_isOnMainHome()) return;

    _checking = true;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final url = ShareUrlExtractor.extract(data?.text);
      if (url == null || url.isEmpty) return;
      if (_wasRecentlyPrompted(url)) return;

      final ctx = modularRootContext();
      if (ctx == null || !ctx.mounted) return;

      _markPrompted(url);
      _sheetVisible = true;
      try {
        await showShareReviewBottomSheet(ctx, url: url);
      } finally {
        _sheetVisible = false;
      }
    } catch (e) {
      debugPrint('ClipboardLinkCoordinator: $e');
    } finally {
      _checking = false;
    }
  }

  bool _isOnMainHome() {
    try {
      final path = Modular.to.path;
      if (!path.startsWith('/main')) return false;
      if (!Get.isRegistered<MainController>()) return false;
      return Get.find<MainController>().currentIndex.value == 0;
    } catch (_) {
      return false;
    }
  }

  bool _wasRecentlyPrompted(String url) {
    final lastUrl = SpUtils.getString(_keyUrl);
    final lastTime = SpUtils.getInt(_keyTimeMs) ?? 0;
    if (lastUrl != url) return false;
    final elapsed = DateTime.now().millisecondsSinceEpoch - lastTime;
    return elapsed < _dedupeWindow.inMilliseconds;
  }

  void _markPrompted(String url) {
    SpUtils.putString(_keyUrl, url);
    SpUtils.putInt(_keyTimeMs, DateTime.now().millisecondsSinceEpoch);
  }
}
