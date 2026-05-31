import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:video_player/video_player.dart';

import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:till365/shared/ui/fd_loading_state.dart';

/// 与闪屏、首页首次加载共用同一资源路径。
const String kKlingCalendarVideoAsset = 'assets/kling.mp4';

/// 全屏循环播放翻日历视频 + 半透明遮罩 + 文案；失败时降级为图标；初始化中显示转圈。
class KlingCalendarFullScreenVideoLoader extends StatefulWidget {
  const KlingCalendarFullScreenVideoLoader({super.key, this.message});

  /// 为 null 时使用当前语言的 [AppLocalizations.klingLoading]。
  final String? message;

  @override
  State<KlingCalendarFullScreenVideoLoader> createState() =>
      _KlingCalendarFullScreenVideoLoaderState();
}

class _KlingCalendarFullScreenVideoLoaderState
    extends State<KlingCalendarFullScreenVideoLoader> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final v = VideoPlayerController.asset(kKlingCalendarVideoAsset);
    try {
      await v.initialize().timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw TimeoutException('video initialize'),
      );
      if (!mounted) {
        await v.dispose();
        return;
      }
      _controller = v;
      await v.setLooping(true);
      setState(() => _ready = true);
      await v.play().timeout(const Duration(seconds: 15), onTimeout: () {});
    } catch (_) {
      await v.dispose();
      if (mounted) {
        setState(() {
          _controller = null;
          _ready = false;
          _failed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  String _localizedLoadingMessage() {
    try {
      return AppLocalizations.of(context).klingLoading;
    } catch (_) {
      return 'Loading…';
    }
  }

  @override
  Widget build(BuildContext context) {
    final td = TDTheme.of(context);
    final cs = Theme.of(context).colorScheme;

    return ColoredBox(
      color: td.bgColorPage,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_ready && _controller != null && _controller!.value.isInitialized)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              ),
            )
          else if (_failed)
            Center(
              child: Icon(
                Icons.calendar_month_rounded,
                size: 72,
                color: cs.onSurfaceVariant,
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_ready && !_failed) ...[
                    FdLoadingStateWidget.small(
                      iconColor: td.brandNormalColor,
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    widget.message ?? _localizedLoadingMessage(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: DsTypography.bodyLg,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      shadows: const [
                        Shadow(blurRadius: 8, color: Colors.black54),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
