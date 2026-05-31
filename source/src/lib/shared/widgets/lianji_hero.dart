import 'package:flutter/material.dart';

import '../theme/lianji_layout.dart';
import '../theme/lianji_tokens.dart';
import '../theme/lianji_typography.dart';

class LianjiHeroSection extends StatelessWidget {
  const LianjiHeroSection({
    super.key,
    required this.title,
    this.subtitle,
    this.bottom,
    this.ipOffsetY = 0,
  });

  final String title;
  final String? subtitle;
  final Widget? bottom;

  /// IP 图垂直微调（可用负值，通过 Transform 实现，不用 Padding）
  final double ipOffsetY;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: lianjiAppleSectionGap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShaderMask(
                  shaderCallback: (b) =>
                      LianjiTokens.titleGradient.createShader(b),
                  child: Text(
                    title,
                    style: context.lianjiDisplay(color: Colors.white),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle!,
                    style: context.lianjiSubhead(
                      color: LianjiTokens.purple,
                      weight: FontWeight.w600,
                    ),
                  ),
                ],
                if (bottom != null) ...[
                  const SizedBox(height: lianjiAppleBlockGap),
                  bottom!,
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Transform.translate(
            offset: Offset(0, ipOffsetY),
            child: Image.asset(
              LianjiAssets.ipHero,
              width: 96,
              height: 96,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox(width: 80, height: 80),
            ),
          ),
        ],
      ),
    );
  }
}
