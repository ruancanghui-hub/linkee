import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import '../../features/weekend/kit.dart';
import 'splash_controller.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  late final SplashController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(SplashController());
    _controller.onBootstrapReady = () {
      if (mounted) unawaited(_controller.onSplashSequenceComplete());
    };
  }

  @override
  void dispose() {
    _controller.onBootstrapReady = null;
    Get.delete<SplashController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const LetterSplash();
}

class LetterSplash extends StatelessWidget {
  const LetterSplash({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Paper(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Art('mascot', height: 190, width: 220),
                const SizedBox(height: 14),
                Text(
                  AppLocalizations.of(context).appNameShort,
                  style: serif(36),
                ),
                const SizedBox(height: 10),
                const Text(
                  '这周末去哪儿？',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    color: muted,
                    letterSpacing: 1.2,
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
