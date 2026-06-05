import 'package:lianji/domain/models/collector_profile.dart';

class BadgeDefinition {
  const BadgeDefinition({
    required this.id,
    required this.name,
    required this.icon,
    required this.description,
    required this.category,
    required this.isUnlocked,
    this.progressLabel,
  });

  final String id;
  final String name;
  final String icon;
  final String description;
  final String category;
  final bool isUnlocked;
  final String? progressLabel;
}

class BadgeGroup {
  const BadgeGroup({required this.title, required this.badges});

  final String title;
  final List<BadgeDefinition> badges;
}

class CollectorBadgeRegistry {
  static const _countBadges = [
    _Meta('badge_first', '初收藏', 'star', _Kind.count, 1),
    _Meta('badge_10', '十链', 'award', _Kind.count, 10),
    _Meta('badge_50', '五十链', 'award', _Kind.count, 50),
    _Meta('badge_100', '百链', 'trophy', _Kind.count, 100),
    _Meta('badge_500', '五百链', 'trophy', _Kind.count, 500),
  ];

  static const _streakBadges = [
    _Meta('badge_streak_3', '连收 3 天', 'fire', _Kind.streak, 3),
    _Meta('badge_streak_7', '连收 7 天', 'fire', _Kind.streak, 7),
    _Meta('badge_streak_30', '连收 30 天', 'fire', _Kind.streak, 30),
  ];

  static const _platformBadges = [
    _Meta('badge_platform_3', '三平台达人', 'globe', _Kind.platformCount, 3),
    _Meta('badge_platform_5', '五平台通吃', 'globe', _Kind.platformCount, 5),
    _Meta('badge_bilibili_20', 'B站常客', 'play', _Kind.bilibiliCount, 20),
  ];

  static const _behaviorBadges = [
    _Meta('badge_night_owl', '夜猫子', 'clock', _Kind.nightSave, 10),
    _Meta('badge_early_bird', '早起鸟', 'clock-fill', _Kind.earlySave, 10),
    _Meta('badge_share_ext_50', '分享达人', 'share', _Kind.shareExt, 50),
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
    ];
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
      );
    }
    return null;
  }

  static List<BadgeDefinition> _mapGroup(List<_Meta> metas, CollectorProfile p) {
    return metas.map((m) {
      final unlocked = p.unlockedBadgeIds.contains(m.id) || _meets(p, m);
      return BadgeDefinition(
        id: m.id,
        name: m.name,
        icon: m.icon,
        description: m.description,
        category: m.category,
        isUnlocked: unlocked,
        progressLabel: unlocked ? null : _progressLabel(p, m),
      );
    }).toList();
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
      ];

  static String? _progressLabel(CollectorProfile p, _Meta m) {
    return switch (m.kind) {
      _Kind.count => '${p.totalSavedCount}/${m.threshold}',
      _Kind.streak => '${p.collectionStreakDays}/${m.threshold}',
      _Kind.platformCount => '${p.distinctPlatformCount}/${m.threshold}',
      _Kind.bilibiliCount =>
        '${p.platformCount('bilibili')}/${m.threshold}',
      _Kind.nightSave => '${p.nightSaveCount}/${m.threshold}',
      _Kind.earlySave => '${p.earlySaveCount}/${m.threshold}',
      _Kind.shareExt => '${p.shareExtensionSaveCount}/${m.threshold}',
    };
  }

  static bool _meets(CollectorProfile p, _Meta m) {
    return switch (m.kind) {
      _Kind.count => p.totalSavedCount >= m.threshold,
      _Kind.streak => p.collectionStreakDays >= m.threshold,
      _Kind.platformCount => p.distinctPlatformCount >= m.threshold,
      _Kind.bilibiliCount => p.platformCount('bilibili') >= m.threshold,
      _Kind.nightSave => p.nightSaveCount >= m.threshold,
      _Kind.earlySave => p.earlySaveCount >= m.threshold,
      _Kind.shareExt => p.shareExtensionSaveCount >= m.threshold,
    };
  }
}

enum _Kind {
  count,
  streak,
  platformCount,
  bilibiliCount,
  nightSave,
  earlySave,
  shareExt,
}

class _Meta {
  const _Meta(this.id, this.name, this.icon, this.kind, this.threshold);

  final String id;
  final String name;
  final String icon;
  final _Kind kind;
  final int threshold;

  String get description => switch (kind) {
        _Kind.count => '累计收藏 $threshold 条',
        _Kind.streak => '连收 $threshold 天',
        _Kind.platformCount => '$threshold 个平台均有收藏',
        _Kind.bilibiliCount => 'B 站来源 ≥$threshold 条',
        _Kind.nightSave => '深夜收藏 $threshold 次',
        _Kind.earlySave => '清晨收藏 $threshold 次',
        _Kind.shareExt => '分享扩展保存 $threshold 次',
      };

  String get category => switch (kind) {
        _Kind.count => '收藏里程',
        _Kind.streak => '连收打卡',
        _Kind.platformCount || _Kind.bilibiliCount => '平台探索',
        _ => '收藏家习惯',
      };
}
