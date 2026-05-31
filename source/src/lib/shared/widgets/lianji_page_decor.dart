import 'package:flutter/material.dart';

import '../theme/lianji_tokens.dart';

/// 页面背景 — Apple 简洁风格：柔和渐变，不使用左上角装饰链图
class LianjiPageDecor extends StatelessWidget {
  const LianjiPageDecor({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LianjiTokens.pageGradient,
            color: const Color(0xFFF5F5F7),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 280,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.8, -0.7),
                      radius: 1.0,
                      colors: [
                        const Color(0xFFFFB6C1).withValues(alpha: 0.18),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                width: 220,
                height: 220,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topRight,
                      radius: 0.9,
                      colors: [
                        const Color(0xFF87CEEB).withValues(alpha: 0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        child,
      ],
    );
  }
}
