import 'dart:io';

import 'package:flutter/material.dart';

import '../../domain/models/fragment.dart';
import '../platform/platform_icon_resolver.dart';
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
    this.localCoverPath,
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
  /// 分享原图，优先于 [coverUrl] 展示
  final String? localCoverPath;

  @override
  Widget build(BuildContext context) {
    final local = localCoverPath?.trim();
    if (local != null && local.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox(
          width: width,
          height: height,
          child: _fileCover(local),
        ),
      );
    }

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
            : (hasFallbackImage ? _fileCover(fallbackImagePath!.trim()) : _platformOrIpFallback()),
      ),
    );
  }

  bool _looksLikeRemoteUrl(String value) =>
      value.startsWith('http://') || value.startsWith('https://');

  Widget _networkCover() {
    final headers = _buildImageHeaders();
    return _RetryNetworkCover(
      imageUrl: coverUrl!,
      headers: headers,
      width: width,
      height: height,
      placeholder: _platformOrIpFallback(),
      fallback: () {
        final fallback = fallbackImagePath?.trim();
        if (fallback != null && fallback.isNotEmpty) {
          return _fileCover(fallback);
        }
        return _platformOrIpFallback();
      },
    );
  }

  Map<String, String>? _buildImageHeaders() {
    final cover = coverUrl?.trim() ?? '';
    if (cover.isEmpty) return null;

    final headers = <String, String>{};
    final ref = referer?.trim() ?? '';
    if (ref.isNotEmpty) {
      headers['Referer'] = _normalizeReferer(cover, ref);
    } else {
      final host = Uri.tryParse(cover)?.host.toLowerCase() ?? '';
      // B站封面图在部分设备/网络下需要可接受的 Referer
      if (host.contains('hdslb.com')) {
        headers['Referer'] = 'https://www.bilibili.com';
      } else if (host.contains('yximgs.com')) {
        headers['Referer'] = 'https://www.kuaishou.com/';
      }
    }
    headers['User-Agent'] =
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0 Mobile Safari/537.36';
    headers['Accept'] = 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8';
    return headers.isEmpty ? null : headers;
  }

  String _normalizeReferer(String imageUrl, String currentReferer) {
    final imageHost = Uri.tryParse(imageUrl)?.host.toLowerCase() ?? '';
    final refererHost = Uri.tryParse(currentReferer)?.host.toLowerCase() ?? '';
    if (imageHost.contains('hdslb.com')) {
      if (refererHost.contains('b23.tv') || refererHost.isEmpty) {
        return 'https://www.bilibili.com';
      }
    }
    return currentReferer;
  }

  Widget _fileCover(String path) {
    final file = File(path);
    return Image.file(
      file,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _platformOrIpFallback(),
    );
  }

  Widget _platformOrIpFallback() {
    final asset = PlatformIconResolver.resolve(
      url: referer,
      platformName: platform,
    );
    return _platformIconCover(asset);
  }

  Widget _platformIconCover(String assetPath) {
    final iconSize = (width < height ? width : height) * 0.52;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F6),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(iconSize * 0.22),
          child: Image.asset(
            assetPath,
            width: iconSize,
            height: iconSize,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _ipFallback(),
          ),
        ),
      ),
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

class _RetryNetworkCover extends StatefulWidget {
  const _RetryNetworkCover({
    required this.imageUrl,
    required this.headers,
    required this.width,
    required this.height,
    required this.placeholder,
    required this.fallback,
  });

  final String imageUrl;
  final Map<String, String>? headers;
  final double width;
  final double height;
  final Widget placeholder;
  final Widget Function() fallback;

  @override
  State<_RetryNetworkCover> createState() => _RetryNetworkCoverState();
}

class _RetryNetworkCoverState extends State<_RetryNetworkCover> {
  int _attempt = 0;
  bool _finalFailed = false;

  @override
  Widget build(BuildContext context) {
    if (_finalFailed) return widget.fallback();

    final url = _attempt == 0
        ? widget.imageUrl
        : '${widget.imageUrl}${widget.imageUrl.contains('?') ? '&' : '?'}retry=$_attempt';

    return Image.network(
      url,
      width: widget.width,
      height: widget.height,
      fit: BoxFit.cover,
      headers: widget.headers,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, _) {
        if (frame == null) return widget.placeholder;
        return child;
      },
      errorBuilder: (context, error, stack) {
        if (_attempt < 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _attempt += 1);
          });
          return widget.placeholder;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _finalFailed = true);
        });
        return widget.placeholder;
      },
    );
  }
}

/// 详情页 Hero 大图封面
class LianjiFragmentHeroCover extends StatelessWidget {
  const LianjiFragmentHeroCover({super.key, required this.fragment});

  final Fragment fragment;

  @override
  Widget build(BuildContext context) {
    final hasVisual = (fragment.localCoverPath?.trim().isNotEmpty == true) ||
        (fragment.coverUrl?.trim().isNotEmpty == true);

    return SizedBox(
      width: double.infinity,
      height: 220,
      child: Stack(
        fit: StackFit.expand,
        children: [
          LianjiFragmentCover(
            coverUrl: fragment.coverUrl,
            localCoverPath: fragment.localCoverPath,
            referer: fragment.url,
            seedKey: fragment.id,
            platform: fragment.platform.name,
            width: double.infinity,
            height: 220,
            borderRadius: 0,
            showIpOnFallback: false,
          ),
          if (hasVisual)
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

}
