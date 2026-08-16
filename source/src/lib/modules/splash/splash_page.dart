import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';

import '../../shared/theme/lianji_tokens.dart';
import 'splash_controller.dart';

const Duration _splashDuration = Duration(seconds: 3);

/// iOS App Icon 圆角比例
const double _kIconCornerRatio = 0.2237;
const double _kIconSize = 200;

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final SplashController _controller;
  late final AnimationController _taglineCtrl;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  final List<Timer> _timers = [];
  DateTime? _started;

  @override
  void initState() {
    super.initState();
    _started = DateTime.now();
    _controller = Get.put(SplashController());
    _controller.onBootstrapReady = _tryFinish;

    _taglineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _taglineFade = CurvedAnimation(
      parent: _taglineCtrl,
      curve: Curves.easeOut,
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _taglineCtrl,
      curve: Curves.easeOutCubic,
    ));

    _timers.add(Timer(const Duration(milliseconds: 280), () {
      if (mounted) _taglineCtrl.forward();
    }));
    _timers.add(Timer(_splashDuration, _tryFinish));
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _taglineCtrl.dispose();
    Get.delete<SplashController>(force: true);
    super.dispose();
  }

  void _tryFinish() {
    if (!mounted || !_controller.bootstrapComplete.value) return;
    final elapsed = DateTime.now().difference(_started!);
    if (elapsed < _splashDuration) {
      _timers.add(Timer(_splashDuration - elapsed, _tryFinish));
      return;
    }
    unawaited(_controller.onSplashSequenceComplete());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: LianjiTokens.pageGradient),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      _kIconSize * _kIconCornerRatio,
                    ),
                    child: Image.asset(
                      LianjiAssets.splashIcon,
                      width: _kIconSize,
                      height: _kIconSize,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox(
                        width: _kIconSize,
                        height: _kIconSize,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  ShaderMask(
                    shaderCallback: (b) =>
                        LianjiTokens.titleGradient.createShader(b),
                    child: Text(
                      l10n.appNameShort,
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 2,
                        height: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FadeTransition(
                    opacity: _taglineFade,
                    child: SlideTransition(
                      position: _taglineSlide,
                      child: Text(
                        l10n.splashTagline,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: LianjiTokens.ink.withValues(alpha: 0.88),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: LianjiTokens.pinkDeep.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
