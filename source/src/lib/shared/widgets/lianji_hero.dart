import 'package:flutter/material.dart';

import '../theme/lianji_layout.dart';
import '../theme/lianji_tokens.dart';
import '../theme/lianji_typography.dart';

/// 主 Tab 头部：左文右图，四栏统一布局以便切换无感。
class LianjiHeroSection extends StatelessWidget {
  const LianjiHeroSection({
    super.key,
    required this.title,
    this.subtitle,
    this.imageAsset,
    this.bottom,
    this.ipOffsetY = 0,
  });

  final String title;
  final String? subtitle;
  /// Tab 专属 IP 图；默认收藏 Tab
  final String? imageAsset;
  final Widget? bottom;

  /// IP 图垂直微调
  final double ipOffsetY;

  static const _ipWidth = 96.0;
  static const _ipHeight = 96.0;

  @override
  Widget build(BuildContext context) {
    final asset = imageAsset ?? LianjiAssets.ipTabFavorites;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: lianjiAppleSectionGap),
      child: SizedBox(
        height: _ipHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShaderMask(
                    shaderCallback: (b) =>
                        LianjiTokens.titleGradient.createShader(b),
                    child: Text(
                      title,
                      style: context.lianjiDisplay(color: Colors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle!,
                      style: context.lianjiSubhead(
                        color: LianjiTokens.purple,
                        weight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
              child: SizedBox(
                width: _ipWidth,
                height: _ipHeight,
                child: Image.asset(
                  asset,
                  width: _ipWidth,
                  height: _ipHeight,
                  fit: BoxFit.contain,
                  alignment: Alignment.center,
                  errorBuilder: (_, __, ___) => Image.asset(
                    LianjiAssets.ipHero,
                    width: _ipWidth,
                    height: _ipHeight,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        const SizedBox(width: _ipWidth, height: _ipHeight),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
