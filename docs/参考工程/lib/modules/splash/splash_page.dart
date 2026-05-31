import 'dart:async';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:till365/shared/theme/till365_text_style.dart';
import 'package:video_player/video_player.dart';

import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/ui/fd_loading_state.dart';

import 'splash_controller.dart';
import 'splash_video_preloader.dart';

/// 冷启动最短停留：iPhone 上不少于 3 秒（首次安装进入即闪屏）；其它平台维持 4 秒。
Duration get _minSplashDuration {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return const Duration(seconds: 3);
  }
  return const Duration(milliseconds: 4000);
}

const Duration _kTypingInterval = Duration(milliseconds: 85);

/// 白色底上的正文与层级色（对比度满足浅底阅读）
const Color _kSplashOnSurface = Color(0xFF0F172A);
const Color _kSplashMuted = Color(0xFF475569);
const Color _kSplashHint = Color(0xFF94A3B8);
const Color _kSplashCardBorder = Color(0xFFE2E8F0);

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  late final SplashController _controller;
  VideoPlayerController? _video;
  Timer? _typingTimer;
  DateTime? _splashStartedAt;
  bool _videoReady = false;
  bool _videoFailed = false;
  int _visibleChars = 0;
  bool _completionScheduled = false;
  bool _contentBooted = false;

  @override
  void initState() {
    super.initState();
    // 与首帧无关，从进入闪屏页起计时，保证最短展示时长
    _splashStartedAt = DateTime.now();
    _controller = Get.put(SplashController(Modular.get()));
    _controller.onBootstrapReady = () {
      if (mounted) _tryScheduleCompletion();
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _splashContentBoot();
    });
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _video?.dispose();
    Get.delete<SplashController>(force: true);
    super.dispose();
  }

  /// 不等待 [UserService.ensureReady]，首帧后即初始化视频与打字（避免长时间空白）。
  void _splashContentBoot() {
    if (_contentBooted) return;
    _contentBooted = true;
    setState(() {});
    _initVideoAndTyping();
  }

  Future<void> _initVideoAndTyping() async {
    // 预加载若卡在 decode，避免闪屏永远停在「加载中」
    final v = await SplashVideoPreloader.instance.takeOrCreate().timeout(
      const Duration(seconds: 20),
      onTimeout: () => null,
    );
    if (!mounted) {
      await v?.dispose();
      return;
    }
    if (v != null) {
      try {
        _video = v;
        // 必须先 setState：若 await play() 挂起或极慢，否则会一直不重建、一直显示加载中
        setState(() => _videoReady = true);
        await v.play().timeout(const Duration(seconds: 15), onTimeout: () {});
      } catch (_) {
        await v.dispose();
        if (mounted) {
          setState(() {
            _video = null;
            _videoReady = true;
            _videoFailed = true;
          });
        }
      }
    } else {
      setState(() {
        _videoReady = true;
        _videoFailed = true;
      });
    }
    _startTyping();
    _tryScheduleCompletion();
  }

  void _startTyping() {
    _typingTimer?.cancel();
    _typingTimer = Timer.periodic(_kTypingInterval, (t) {
      if (!mounted) return;
      final len = AppLocalizations.of(context).splashMessage.length;
      if (_visibleChars < len) {
        setState(() => _visibleChars++);
      } else {
        t.cancel();
      }
    });
  }

  void _tryScheduleCompletion() {
    if (!mounted || _completionScheduled) return;
    // 仅等待视频就绪（含失败降级），打字动画不阻塞进入主页，避免长文案导致闪屏过久。
    if (!_videoReady) return;
    final start = _splashStartedAt;
    if (start == null) return;
    _completionScheduled = true;

    final elapsed = DateTime.now().difference(start);
    final remaining = _minSplashDuration - elapsed;
    if (remaining <= Duration.zero) {
      unawaited(_controller.onSplashSequenceComplete());
    } else {
      Future<void>.delayed(remaining, () {
        if (mounted) unawaited(_controller.onSplashSequenceComplete());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxH = (constraints.maxHeight * 0.44).clamp(200.0, 420.0);
            final horizontal =
                24.0 + (constraints.maxWidth - 360).clamp(0.0, 48.0) * 0.25;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontal),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  // 品牌区：主标题 + 副标题，层级分明
                  Text(
                    l10n.appTitle,
                    textAlign: TextAlign.center,
                    style: Till365TextStyle.sans(
                      fontSize: 30,
                      height: 1.15,
                      letterSpacing: -0.5,
                      color: _kSplashOnSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.splashTagline,
                    textAlign: TextAlign.center,
                    style: Till365TextStyle.sans(
                      fontSize: 17,
                      height: 1.45,
                      color: _kSplashMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 28),
                  // 视频：浅底卡片 + 细边框，避免白底上「悬空」无层次
                  SizedBox(
                    height: maxH,
                    width: double.infinity,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _kSplashCardBorder, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: _video != null && _video!.value.isInitialized
                            ? FittedBox(
                                fit: BoxFit.contain,
                                child: SizedBox(
                                  width: _video!.value.size.width,
                                  height: _video!.value.size.height,
                                  child: VideoPlayer(_video!),
                                ),
                              )
                            : (_videoReady && _videoFailed
                                  ? Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.calendar_month_rounded,
                                          size: maxH * 0.22,
                                          color: _kSplashHint,
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          l10n.splashVideoUnavailable,
                                          style: Till365TextStyle.sans(
                                            fontSize: 15,
                                            color: _kSplashMuted,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          width: 32,
                                          height: 32,
                                          child: FdLoadingStateWidget(
                                            iconSize: 32,
                                            padding: 0,
                                            iconColor: _kSplashHint,
                                          ),
                                        ),
                                        const SizedBox(height: 18),
                                        Text(
                                          l10n.splashLoading,
                                          style: Till365TextStyle.sans(
                                            fontSize: 15,
                                            color: _kSplashMuted,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    )),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // 感情话：更大字号、舒适行高，左右留白与卡片对齐
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      l10n.splashMessage.substring(
                        0,
                        _visibleChars.clamp(0, l10n.splashMessage.length),
                      ),
                      textAlign: TextAlign.center,
                      style: Till365TextStyle.sans(
                        fontSize: 18,
                        height: 1.7,
                        letterSpacing: 0.2,
                        color: _kSplashOnSurface.withValues(alpha: 0.88),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Spacer(flex: 3),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
