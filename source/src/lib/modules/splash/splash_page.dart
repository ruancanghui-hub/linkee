import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/theme/lianji_tokens.dart';
import 'splash_controller.dart';

const Duration _minSplash = Duration(seconds: 3);

/// 启动页口号
const _kAppName = '链记';
const _kTaglines = [
  '收藏链接，串成你的学习之路',
  '把碎片连成线，把收藏变成成长',
];

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late final SplashController _controller;
  late final AnimationController _fadeCtrl;
  late final AnimationController _taglineCtrl;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;

  DateTime? _started;
  var _taglineIndex = 0;

  @override
  void initState() {
    super.initState();
    _started = DateTime.now();
    _controller = Get.put(SplashController());
    _controller.onBootstrapReady = _tryFinish;

    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _taglineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _fadeIn = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOutCubic);
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOutCubic));

    _taglineFade = CurvedAnimation(
      parent: _taglineCtrl,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      reverseCurve: const Interval(0.65, 1.0, curve: Curves.easeIn),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _taglineCtrl,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOutCubic),
    ));

    _fadeCtrl.forward();
    _taglineCtrl.forward();
    _taglineCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Future.delayed(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          setState(() => _taglineIndex = (_taglineIndex + 1) % _kTaglines.length);
          _taglineCtrl.forward(from: 0);
        });
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Timer(_minSplash, _tryFinish);
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _taglineCtrl.dispose();
    Get.delete<SplashController>(force: true);
    super.dispose();
  }

  void _tryFinish() {
    if (!mounted || !_controller.bootstrapComplete.value) return;
    final elapsed = DateTime.now().difference(_started!);
    if (elapsed < _minSplash) {
      Timer(_minSplash - elapsed, _tryFinish);
      return;
    }
    unawaited(_controller.onSplashSequenceComplete());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            LianjiAssets.launchImage,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(gradient: LianjiTokens.pageGradient),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.05),
                  Colors.white.withValues(alpha: 0.72),
                  Colors.white.withValues(alpha: 0.92),
                ],
                stops: const [0.0, 0.62, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeIn,
              child: SlideTransition(
                position: _titleSlide,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 72),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ShaderMask(
                          shaderCallback: (b) =>
                              LianjiTokens.titleGradient.createShader(b),
                          child: const Text(
                            _kAppName,
                            style: TextStyle(
                              fontSize: 52,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 2,
                              height: 1.05,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        FadeTransition(
                          opacity: _taglineFade,
                          child: SlideTransition(
                            position: _taglineSlide,
                            child: Text(
                              _kTaglines[_taglineIndex],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: LianjiTokens.ink.withValues(alpha: 0.78),
                                height: 1.45,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: LianjiTokens.pinkDeep.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
