import 'package:flutter/material.dart';

/// 设计令牌 — 对齐 lianji-ios-html/styles.css :root
abstract final class LianjiTokens {
  static const Color pink = Color(0xFFFF8FB8);
  static const Color pinkDeep = Color(0xFFF56AA2);
  static const Color pinkSoft = Color(0xFFFFF0F6);
  static const Color purple = Color(0xFF9D70EE);
  static const Color purpleSoft = Color(0xFFF3EBFF);
  static const Color ink = Color(0xFF38314F);
  static const Color muted = Color(0xFF8F88AC);
  static const Color mutedLight = Color(0xFFB5AFC9);
  static const Color green = Color(0xFF71C76D);
  static const Color greenSoft = Color(0xFFE8F7E8);
  static const Color orange = Color(0xFFFF9745);
  static const Color orangeSoft = Color(0xFFFFF0DF);
  static const Color blue = Color(0xFF619CE8);
  static const Color blueSoft = Color(0xFFEDF6FF);
  static const Color panel = Color(0xE6FFFFFF);
  static const Color stroke = Color(0xD9E1D3E8);

  static const double radiusLg = 28;
  static const double radiusMd = 20;
  static const double radiusSm = 14;

  static const LinearGradient titleGradient = LinearGradient(
    colors: [Color(0xFFFF77AA), Color(0xFFC86BE8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient pageGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFAFD), Color(0xFFFFF7FA), Color(0xFFFFFEFE)],
    stops: [0.0, 0.38, 1.0],
  );

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0x19744C70).withValues(alpha: 0.1),
          blurRadius: 28,
          offset: const Offset(0, 10),
        ),
      ];
}

abstract final class LianjiAssets {
  static const ipHero = 'assets/images/lianji/ip-main-transparent.png';
  static const ipCard = 'assets/images/lianji/ip-main-transparent.png';
  static const ipAvatar = 'assets/images/lianji/ip-avatar.png';
  static const ipMini = 'assets/images/lianji/ip-main-transparent.png';
  static const ipBanner = 'assets/images/lianji/ip-main-transparent.png';
  static const decorChainTop = 'assets/images/lianji/decor-chain-top.png';
  static const decorChainBottom = 'assets/images/lianji/decor-chain-bottom.png';

  /// 碎片无封面时的场景背景（按 seed 稳定随机）
  static const bgHomeFavorites = 'assets/images/lianji/bg-home-favorites.png';
  static const bgStudyReview = 'assets/images/lianji/bg-study-review.png';
  static const bgSearchArchive = 'assets/images/lianji/bg-search-archive.png';
  static const bgProfileData = 'assets/images/lianji/bg-profile-data.png';
  static const fragmentDefaultCovers = <String>[
    bgHomeFavorites,
    bgStudyReview,
    bgSearchArchive,
    bgProfileData,
  ];

  static const bannerReference = 'assets/images/lianji/banner-reference.png';

  /// 四个 Tab 头部 IP（左文右图，切换无感）
  static const ipTabFavorites = 'assets/images/lianji/收藏.png';
  static const ipTabSearch = 'assets/images/lianji/搜索.png';
  static const ipTabStudy = 'assets/images/lianji/学习.png';
  static const ipTabProfile = 'assets/images/lianji/我的.png';

  /// 启动页仓鼠 IP 方标（与 App Icon 同源）
  static const splashIcon = 'assets/images/lianji/splash-icon.png';

  /// 平台 App 图标（来自 app_icons_50，无链接封面时展示）
  static const platformIconsDir = 'assets/images/platform_icons/';
}
