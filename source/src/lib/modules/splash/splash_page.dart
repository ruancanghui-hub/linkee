import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/theme/lianji_tokens.dart';
import 'splash_controller.dart';

const Duration _minSplash = Duration(seconds: 3);

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  late final SplashController _controller;
  DateTime? _started;

  @override
  void initState() {
    super.initState();
    _started = DateTime.now();
    _controller = Get.put(SplashController());
    _controller.onBootstrapReady = _tryFinish;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Timer(_minSplash, _tryFinish);
    });
  }

  @override
  void dispose() {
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
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: LianjiTokens.pageGradient),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  LianjiAssets.ipHero,
                  width: 220,
                  errorBuilder: (_, __, ___) => const Icon(Icons.pets, size: 120, color: LianjiTokens.pinkDeep),
                ),
                const SizedBox(height: 24),
                ShaderMask(
                  shaderCallback: (b) => LianjiTokens.titleGradient.createShader(b),
                  child: const Text(
                    '链记',
                    style: TextStyle(fontSize: 56, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '收集美好记忆，点亮每一天',
                  style: TextStyle(fontSize: 18, color: LianjiTokens.purple, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
