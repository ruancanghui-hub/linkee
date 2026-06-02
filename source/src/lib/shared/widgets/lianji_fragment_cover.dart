import 'dart:io';

import 'package:flutter/material.dart';

import '../../domain/models/fragment.dart';
import '../theme/lianji_tokens.dart';
import 'fragment_cover_background.dart';
import 'lianji_huge_icon.dart';

/// 品牌 IP 占位：场景背景 + 居中 IP 图
class LianjiIpPlaceholder extends StatelessWidget {
  const LianjiIpPlaceholder({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 14,
    this.backgroundColor,
    this.gradient,
    this.backgroundAsset,
    this.seedKey,
    this.assetPath = LianjiAssets.ipCard,
    this.imageScale = 0.72,
    this.showIp = true,
  });

  final double width;
  final double height;
  final double borderRadius;
  final Color? backgroundColor;
  final Gradient? gradient;
  /// 指定场景背景；为空时按 [seedKey] 从四张品牌图中选取
  final String? backgroundAsset;
  final String? seedKey;
  final String assetPath;
  final double imageScale;
  final bool showIp;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundAsset ?? FragmentCoverBackground.pick(seedKey);
    final imageW = width * imageScale;
    final imageH = height * imageScale;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              bg,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _flatFallback(),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.12),
                    Colors.black.withValues(alpha: 0.06),
                  ],
                ),
              ),
            ),
            if (showIp)
              Center(
                child: Image.asset(
                  assetPath,
                  width: imageW,
                  height: imageH,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => LianjiHugeIcon(
                    'image',
                    size: imageW * 0.5,
                    color: LianjiTokens.pinkDeep,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _flatFallback() {
    return Container(
      decoration: BoxDecoration(
        color: gradient == null ? (backgroundColor ?? LianjiTokens.pinkSoft) : null,
        gradient: gradient,
      ),
    );
  }
}

/// 碎片封面：优先网络原图，失败或无图时用场景背景 + 品牌 IP
class LianjiFragmentCover extends StatelessWidget {
  const LianjiFragmentCover({
    super.key,
    this.coverUrl,
    this.referer,
    this.seedKey,
    required this.platform,
    this.width = 80,
    this.height = 80,
    this.borderRadius = 14,
    this.iconSize = 32,
    this.iconColor,
    this.backgroundColor,
    this.gradient,
    this.showIpOnFallback = false,
    this.fallbackImagePath,
  });

  final String? coverUrl;
  /// 源页 URL，作为图片请求的 Referer
  final String? referer;
  /// 用于稳定选择默认场景背景（通常传 fragment.id 或 url）
  final String? seedKey;
  final String platform;
  final double width;
  final double height;
  final double borderRadius;
  final double iconSize;
  final Color? iconColor;
  final Color? backgroundColor;
  final Gradient? gradient;
  final bool showIpOnFallback;
  /// 网络封面失败时的本地兜底图（如系统分享图片）
  final String? fallbackImagePath;

  @override
  Widget build(BuildContext context) {
    final hasCover = coverUrl != null && coverUrl!.trim().isNotEmpty;
    final hasFallbackImage =
        fallbackImagePath != null && fallbackImagePath!.trim().isNotEmpty;
    final cover = coverUrl?.trim() ?? '';
    final useFileCover = hasCover && !_looksLikeRemoteUrl(cover);
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: hasCover
            ? (useFileCover ? _fileCover(cover) : _networkCover())
            : (hasFallbackImage ? _fileCover(fallbackImagePath!.trim()) : _ipFallback()),
      ),
    );
  }

  bool _looksLikeRemoteUrl(String value) =>
      value.startsWith('http://') || value.startsWith('https://');

  Widget _networkCover() {
    final headers = <String, String>{};
    if (referer != null && referer!.trim().isNotEmpty) {
      headers['Referer'] = referer!.trim();
    }
    return Image.network(
      coverUrl!,
      width: width,
      height: height,
      fit: BoxFit.cover,
      headers: headers.isEmpty ? null : headers,
      errorBuilder: (_, __, ___) {
        final fallback = fallbackImagePath?.trim();
        if (fallback != null && fallback.isNotEmpty) {
          return _fileCover(fallback);
        }
        return _ipFallback();
      },
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _ipFallback();
      },
    );
  }

  Widget _fileCover(String path) {
    final file = File(path);
    return Image.file(
      file,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _ipFallback(),
    );
  }

  double get _fallbackIpScale {
    if (height <= 56) return 0.58;
    if (height <= 80) return 0.52;
    return 0.72;
  }

  Widget _ipFallback() {
    return LianjiIpPlaceholder(
      width: width,
      height: height,
      borderRadius: borderRadius,
      backgroundColor: backgroundColor,
      gradient: gradient,
      seedKey: seedKey ?? referer,
      imageScale: _fallbackIpScale,
      showIp: showIpOnFallback,
    );
  }
}

/// 详情页 Hero 大图封面
class LianjiFragmentHeroCover extends StatelessWidget {
  const LianjiFragmentHeroCover({super.key, required this.fragment});

  final Fragment fragment;

  @override
  Widget build(BuildContext context) {
    final coverUrl = fragment.coverUrl;
    final hasCover = coverUrl != null && coverUrl.trim().isNotEmpty;
    final referer = fragment.url;

    return SizedBox(
      width: double.infinity,
      height: 220,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasCover)
            Image.network(
              coverUrl,
              fit: BoxFit.cover,
              headers: referer.isNotEmpty ? {'Referer': referer} : null,
              errorBuilder: (_, __, ___) => _heroFallback(),
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return _heroFallback();
              },
            )
          else
            _heroFallback(),
          if (hasCover)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.35),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 20,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                fragment.platform.displayName,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: LianjiTokens.pinkDeep,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroFallback() {
    return LianjiIpPlaceholder(
      width: double.infinity,
      height: 220,
      borderRadius: 0,
      seedKey: fragment.id,
      showIp: false,
    );
  }
}
