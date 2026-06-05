import 'package:lianji/domain/models/badge_tier.dart';
import 'package:lianji/domain/models/collector_profile.dart';

class BadgeDefinition {
  const BadgeDefinition({
    required this.id,
    required this.name,
    required this.icon,
    required this.description,
    required this.category,
    required this.isUnlocked,
    this.tier = BadgeTier.bronze,
    this.hidden = false,
    this.setId,
    this.progressLabel,
    this.progressCurrent,
    this.progressTarget,
    this.unlockedDate,
  });

  final String id;
  final String name;
  final String icon;
  final String description;
  final String category;
  final bool isUnlocked;
  final BadgeTier tier;
  final bool hidden;
  final String? setId;
  final String? progressLabel;
  final int? progressCurrent;
  final int? progressTarget;
  final String? unlockedDate;

  double get progressRatio {
    if (progressCurrent == null || progressTarget == null || progressTarget == 0) {
      return 0;
    }
    return (progressCurrent! / progressTarget!).clamp(0.0, 1.0);
  }
}

class BadgeGroup {
  const BadgeGroup({required this.title, required this.badges});

  final String title;
  final List<BadgeDefinition> badges;
}

class BadgeSetProgress {
  const BadgeSetProgress({
    required this.setId,
    required this.title,
    required this.unlocked,
    required this.total,
    required this.rewardTitle,
    required this.claimed,
  });

  final String setId;
  final String title;
  final int unlocked;
  final int total;
  final String rewardTitle;
  final bool claimed;
}

class CollectorBadgeRegistry {
  static const platformExplorerSetId = 'platform_explorer';
  static const _allPlatformKeys = [
    'bilibili',
    'zhihu',
    'wechat',
    'weibo',
    'xiaohongshu',
    'web',
    'other',
  ];

  static const _countBadges = [
    _Meta('badge_first', '初收藏', 'star', _Kind.count, 1),
    _Meta('badge_10', '十链', 'award', _Kind.count, 10),
    _Meta('badge_25', '廿五链', 'award', _Kind.count, 25),
    _Meta('badge_50', '五十链', 'award', _Kind.count, 50, tier: BadgeTier.silver),
    _Meta('badge_100', '百链', 'trophy', _Kind.count, 100, tier: BadgeTier.silver),
    _Meta('badge_200', '双百链', 'trophy', _Kind.count, 200, tier: BadgeTier.silver),
    _Meta('badge_500', '五百链', 'trophy', _Kind.count, 500, tier: BadgeTier.gold),
    _Meta('badge_1000', '千链传说', 'trophy', _Kind.count, 1000, tier: BadgeTier.gold),
  ];

  static const _streakBadges = [
    _Meta('badge_streak_3', '连收 3 天', 'fire', _Kind.streak, 3),
    _Meta('badge_streak_7', '连收 7 天', 'fire', _Kind.streak, 7),
    _Meta('badge_streak_14', '连收 14 天', 'fire', _Kind.streak, 14),
    _Meta('badge_streak_30', '连收 30 天', 'fire', _Kind.streak, 30, tier: BadgeTier.silver),
    _Meta('badge_streak_60', '连收 60 天', 'fire', _Kind.streak, 60, tier: BadgeTier.gold),
  ];

  static const _platformBadges = [
    _Meta('badge_platform_3', '三平台达人', 'globe', _Kind.platformCount, 3, setId: platformExplorerSetId),
    _Meta('badge_platform_5', '五平台通吃', 'globe', _Kind.platformCount, 5, setId: platformExplorerSetId),
    _Meta('badge_bilibili_20', 'B站常客', 'play', _Kind.platformSpecific, 20, platformKey: 'bilibili', setId: platformExplorerSetId),
    _Meta('badge_zhihu_10', '知乎深潜', 'book', _Kind.platformSpecific, 10, platformKey: 'zhihu', setId: platformExplorerSetId),
    _Meta('badge_wechat_10', '公众号剪藏', 'chat', _Kind.platformSpecific, 10, platformKey: 'wechat', setId: platformExplorerSetId),
    _Meta('badge_xhs_10', '小红书种草', 'heart', _Kind.platformSpecific, 10, platformKey: 'xiaohongshu', setId: platformExplorerSetId),
    _Meta('badge_weibo_10', '微博冲浪', 'globe', _Kind.platformSpecific, 10, platformKey: 'weibo', setId: platformExplorerSetId),
    _Meta('badge_web_20', '万维漫游', 'link', _Kind.platformSpecific, 20, platformKey: 'web', setId: platformExplorerSetId),
    _Meta('badge_all_platform', '全平台集邮', 'grid', _Kind.allPlatform, 7, tier: BadgeTier.gold, setId: platformExplorerSetId),
  ];

  static const _behaviorBadges = [
    _Meta('badge_night_owl', '夜猫子', 'clock', _Kind.nightSave, 10),
    _Meta('badge_early_bird', '早起鸟', 'clock-fill', _Kind.earlySave, 10),
    _Meta('badge_share_ext_10', '分享新手', 'share', _Kind.shareExt, 10),
    _Meta('badge_share_ext_50', '分享达人', 'share', _Kind.shareExt, 50, tier: BadgeTier.silver),
    _Meta('badge_image_20', '图链收藏家', 'image', _Kind.imageSave, 20, tier: BadgeTier.silver),
    _Meta('badge_tag_10', '标签达人', 'bookmark', _Kind.tagCount, 10),
    _Meta('badge_chain_10', '链路策展人', 'route', _Kind.chainMax, 10, tier: BadgeTier.silver),
  ];

  static const _burstBadges = [
    _Meta('badge_day_3', '今日三连', 'add-circle', _Kind.daySave, 3, categoryOverride: '收藏爆发'),
    _Meta('badge_day_5', '今日五连', 'add-circle', _Kind.daySave, 5, categoryOverride: '收藏爆发'),
    _Meta('badge_day_10', '囤链狂魔', 'sparkles', _Kind.daySave, 10, tier: BadgeTier.gold, categoryOverride: '收藏爆发'),
    _Meta('badge_weekend_6', '周末收藏家', 'calendar', _Kind.weekendSave, 6, tier: BadgeTier.silver, categoryOverride: '收藏爆发'),
  ];

  static const _hiddenBadges = [
    _Meta('badge_hidden_midnight', '午夜拾链', 'clock', _Kind.hiddenMidnight, 1, hidden: true, categoryOverride: '隐藏成就'),
    _Meta('badge_hidden_hoarder', '只囤不学', 'archive', _Kind.hiddenHoarder, 50, hidden: true, categoryOverride: '隐藏成就'),
    _Meta('badge_hidden_speed_hour', '一小时三连', 'timer', _Kind.hiddenSpeedHour, 3, hidden: true, categoryOverride: '隐藏成就'),
    _Meta('badge_hidden_veteran', '链记元老', 'star', _Kind.hiddenVeteran, 30, hidden: true, tier: BadgeTier.gold, categoryOverride: '隐藏成就'),
  ];

  static List<BadgeDefinition> allForProfile(CollectorProfile p) {
    return groupedForProfile(p).expand((g) => g.badges).toList();
  }

  static List<BadgeGroup> groupedForProfile(CollectorProfile p) {
    return [
      BadgeGroup(title: '收藏里程', badges: _mapGroup(_countBadges, p)),
      BadgeGroup(title: '连收打卡', badges: _mapGroup(_streakBadges, p)),
      BadgeGroup(title: '平台探索', badges: _mapGroup(_platformBadges, p)),
      BadgeGroup(title: '收藏家习惯', badges: _mapGroup(_behaviorBadges, p)),
      BadgeGroup(title: '收藏爆发', badges: _mapGroup(_burstBadges, p)),
      BadgeGroup(title: '隐藏成就', badges: _mapGroup(_hiddenBadges, p)),
    ];
  }

  static List<BadgeDefinition> nearUnlockBadges(
    CollectorProfile p, {
    int limit = 3,
  }) {
    final candidates = <BadgeDefinition>[];
    for (final m in _allMetas) {
      if (m.hidden) continue;
      final unlocked = p.unlockedBadgeIds.contains(m.id) || _meets(p, m);
      if (unlocked) continue;
      final current = _progressCurrent(p, m);
      candidates.add(_toDefinition(p, m, unlocked: false, current: current));
    }
    candidates.sort((a, b) => b.progressRatio.compareTo(a.progressRatio));
    return candidates.take(limit).toList();
  }

  static BadgeSetProgress? platformExplorerProgress(CollectorProfile p) {
    final badges = _mapGroup(_platformBadges, p);
    final unlocked = badges.where((b) => b.isUnlocked).length;
    return BadgeSetProgress(
      setId: platformExplorerSetId,
      title: '平台探索套装',
      unlocked: unlocked,
      total: badges.length,
      rewardTitle: '多平台收藏家',
      claimed: p.completedSetIds.contains(platformExplorerSetId),
    );
  }

  static bool isPlatformExplorerComplete(CollectorProfile p) {
    return _platformBadges.every(
      (m) => p.unlockedBadgeIds.contains(m.id) || _meets(p, m),
    );
  }

  static BadgeDefinition? definitionForId(String id) {
    for (final m in _allMetas) {
      if (m.id != id) continue;
      return BadgeDefinition(
        id: m.id,
        name: m.name,
        icon: m.icon,
        description: m.description,
        category: m.category,
        isUnlocked: true,
        tier: m.tier,
        hidden: m.hidden,
        setId: m.setId,
      );
    }
    return null;
  }

  static List<BadgeDefinition> _mapGroup(List<_Meta> metas, CollectorProfile p) {
    return metas
        .map((m) => _toDefinition(
              p,
              m,
              unlocked:
                  p.unlockedBadgeIds.contains(m.id) || _meets(p, m),
            ))
        .toList();
  }

  static BadgeDefinition _toDefinition(
    CollectorProfile p,
    _Meta m, {
    required bool unlocked,
    int? current,
  }) {
    final progressCurrent = current ?? _progressCurrent(p, m);
    final showProgress = !m.hidden || unlocked;
    return BadgeDefinition(
      id: m.id,
      name: unlocked || !m.hidden ? m.name : '???',
      icon: unlocked || !m.hidden ? m.icon : 'shield',
      description: unlocked
          ? m.description
          : (m.hidden ? '解锁条件保密' : m.description),
      category: m.category,
      isUnlocked: unlocked,
      tier: m.tier,
      hidden: m.hidden,
      setId: m.setId,
      progressLabel: unlocked || !showProgress
          ? null
          : '$progressCurrent/${m.threshold}',
      progressCurrent: showProgress ? progressCurrent : null,
      progressTarget: showProgress ? m.threshold : null,
      unlockedDate: p.unlockedBadgeDates[m.id],
    );
  }

  static List<String> newlyUnlocked(
    CollectorProfile before,
    CollectorProfile after,
  ) {
    final ids = <String>[];
    for (final m in _allMetas) {
      final was =
          before.unlockedBadgeIds.contains(m.id) || _meets(before, m);
      final now =
          after.unlockedBadgeIds.contains(m.id) || _meets(after, m);
      if (!was && now) ids.add(m.id);
    }
    return ids;
  }

  static String nameForId(String id) {
    for (final m in _allMetas) {
      if (m.id == id) return m.name;
    }
    return id;
  }

  static List<_Meta> get _allMetas => [
        ..._countBadges,
        ..._streakBadges,
        ..._platformBadges,
        ..._behaviorBadges,
        ..._burstBadges,
        ..._hiddenBadges,
      ];

  static int _progressCurrent(CollectorProfile p, _Meta m) {
    return switch (m.kind) {
      _Kind.count => p.totalSavedCount,
      _Kind.streak => p.collectionStreakDays,
      _Kind.platformCount => p.distinctPlatformCount,
      _Kind.platformSpecific =>
        p.platformCount(m.platformKey ?? ''),
      _Kind.nightSave => p.nightSaveCount,
      _Kind.earlySave => p.earlySaveCount,
      _Kind.shareExt => p.shareExtensionSaveCount,
      _Kind.imageSave => p.imageSaveCount,
      _Kind.tagCount => p.usedTagKeys.length,
      _Kind.chainMax => p.maxChainFragmentCount,
      _Kind.daySave => p.maxDaySaveCount,
      _Kind.weekendSave => p.weekendSaveCount,
      _Kind.allPlatform => _allPlatformKeys
          .where((k) => p.platformSaveCounts[k] != null && p.platformSaveCounts[k]! > 0)
          .length,
      _Kind.hiddenMidnight => p.midnightSaveTriggered ? 1 : 0,
      _Kind.hiddenHoarder => p.totalSavedCount,
      _Kind.hiddenSpeedHour => p.hourlySaveBurstCount,
      _Kind.hiddenVeteran => p.totalSavedCount,
    };
  }

  static bool _meets(CollectorProfile p, _Meta m) {
    return switch (m.kind) {
      _Kind.count => p.totalSavedCount >= m.threshold,
      _Kind.streak => p.collectionStreakDays >= m.threshold,
      _Kind.platformCount => p.distinctPlatformCount >= m.threshold,
      _Kind.platformSpecific =>
        p.platformCount(m.platformKey ?? '') >= m.threshold,
      _Kind.nightSave => p.nightSaveCount >= m.threshold,
      _Kind.earlySave => p.earlySaveCount >= m.threshold,
      _Kind.shareExt => p.shareExtensionSaveCount >= m.threshold,
      _Kind.imageSave => p.imageSaveCount >= m.threshold,
      _Kind.tagCount => p.usedTagKeys.length >= m.threshold,
      _Kind.chainMax => p.maxChainFragmentCount >= m.threshold,
      _Kind.daySave => p.maxDaySaveCount >= m.threshold,
      _Kind.weekendSave => p.weekendSaveCount >= m.threshold,
      _Kind.allPlatform => _allPlatformKeys.every(
          (k) => p.platformSaveCounts[k] != null && p.platformSaveCounts[k]! > 0),
      _Kind.hiddenMidnight => p.midnightSaveTriggered,
      _Kind.hiddenHoarder =>
        p.totalSavedCount >= m.threshold && p.masteredSnapshot == 0,
      _Kind.hiddenSpeedHour => p.hourlySaveBurstCount >= m.threshold,
      _Kind.hiddenVeteran =>
        p.joinDaysSnapshot >= 30 && p.totalSavedCount >= m.threshold,
    };
  }
}

enum _Kind {
  count,
  streak,
  platformCount,
  platformSpecific,
  nightSave,
  earlySave,
  shareExt,
  imageSave,
  tagCount,
  chainMax,
  daySave,
  weekendSave,
  allPlatform,
  hiddenMidnight,
  hiddenHoarder,
  hiddenSpeedHour,
  hiddenVeteran,
}

class _Meta {
  const _Meta(
    this.id,
    this.name,
    this.icon,
    this.kind,
    this.threshold, {
    this.tier = BadgeTier.bronze,
    this.hidden = false,
    this.setId,
    this.platformKey,
    this.categoryOverride,
  });

  final String id;
  final String name;
  final String icon;
  final _Kind kind;
  final int threshold;
  final BadgeTier tier;
  final bool hidden;
  final String? setId;
  final String? platformKey;
  final String? categoryOverride;

  String get description => switch (kind) {
        _Kind.count => '累计收藏 $threshold 条',
        _Kind.streak => '连收 $threshold 天',
        _Kind.platformCount => '$threshold 个平台均有收藏',
        _Kind.platformSpecific => '${_platformLabel(platformKey)} ≥$threshold 条',
        _Kind.nightSave => '深夜收藏 $threshold 次',
        _Kind.earlySave => '清晨收藏 $threshold 次',
        _Kind.shareExt => '分享扩展保存 $threshold 次',
        _Kind.imageSave => '带图收藏 $threshold 次',
        _Kind.tagCount => '使用 $threshold 个不同标签',
        _Kind.chainMax => '单链路 ≥$threshold 条碎片',
        _Kind.daySave => '单日新收藏 $threshold 条',
        _Kind.weekendSave => '周末合计新收藏 $threshold 条',
        _Kind.allPlatform => '7 大平台各至少 1 条',
        _Kind.hiddenMidnight => '午夜时分首次收藏',
        _Kind.hiddenHoarder => '收藏 ≥$threshold 且尚无已掌握',
        _Kind.hiddenSpeedHour => '1 小时内新收藏 $threshold 条',
        _Kind.hiddenVeteran => '注册满 30 天且收藏 ≥$threshold',
      };

  String get category => categoryOverride ?? switch (kind) {
        _Kind.count => '收藏里程',
        _Kind.streak => '连收打卡',
        _Kind.platformCount ||
        _Kind.platformSpecific ||
        _Kind.allPlatform =>
          '平台探索',
        _Kind.daySave || _Kind.weekendSave => '收藏爆发',
        _Kind.hiddenMidnight ||
        _Kind.hiddenHoarder ||
        _Kind.hiddenSpeedHour ||
        _Kind.hiddenVeteran =>
          '隐藏成就',
        _ => '收藏家习惯',
      };

  static String _platformLabel(String? key) => switch (key) {
        'bilibili' => 'B站',
        'zhihu' => '知乎',
        'wechat' => '公众号',
        'xiaohongshu' => '小红书',
        'weibo' => '微博',
        'web' => '网页',
        _ => '平台',
      };
}
