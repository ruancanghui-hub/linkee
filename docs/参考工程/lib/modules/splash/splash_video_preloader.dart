import 'dart:async';

import 'package:video_player/video_player.dart';

import 'package:till365/shared/ui/kling_calendar_video_loader.dart';

/// 在 [appBootstrap] 中尽早调用 [start]，与 SpUtils / Supabase 等并行解码闪屏视频，
/// 闪屏页再通过 [takeOrCreate] 取走控制器，减少「加载中」停留时间。
class SplashVideoPreloader {
  SplashVideoPreloader._();
  static final SplashVideoPreloader instance = SplashVideoPreloader._();

  Future<void>? _future;
  VideoPlayerController? _controller;

  /// 不阻塞；可与其它启动任务并行。
  void start() {
    _future ??= _load();
  }

  Future<void> _load() async {
    final v = VideoPlayerController.asset(kKlingCalendarVideoAsset);
    try {
      await v.initialize().timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw TimeoutException('video initialize'),
      );
      await v.setLooping(true);
      _controller = v;
    } catch (_) {
      await v.dispose();
      rethrow;
    }
  }

  /// 等待预加载；成功则移交已初始化的控制器（仅可取走一次）。失败时尝试现场再建一条链路。
  Future<VideoPlayerController?> takeOrCreate() async {
    start();
    final f = _future;
    if (f != null) {
      try {
        await f;
        final c = _controller;
        _controller = null;
        _future = null;
        if (c != null && c.value.isInitialized) {
          return c;
        }
      } catch (_) {
        _controller = null;
        _future = null;
      }
    }
    return _createFresh();
  }

  Future<VideoPlayerController?> _createFresh() async {
    final v = VideoPlayerController.asset(kKlingCalendarVideoAsset);
    try {
      await v.initialize().timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw TimeoutException('video initialize'),
      );
      await v.setLooping(true);
      return v;
    } catch (_) {
      await v.dispose();
      return null;
    }
  }
}
