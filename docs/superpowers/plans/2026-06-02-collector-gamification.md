# 收藏家养成体系 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为链记新增「收藏家养成」闭环——收藏新碎片获得 XP/等级/连收 streak/徽章，并在保存成功页与我的页提供即时正向反馈。

**Architecture:** 新增 `CollectorProgressService` 作为唯一计分入口（纯 Dart 规则 + Hive JSON 持久化），`ShareSaveController.confirmSave()` 在新碎片创建成功后调用并返回 `SaveRewardResult`；UI 层用 `CollectorSaveCelebration`、`CollectorLevelBar`、成就页只读展示。Phase 1 不含每日任务；Phase 2/3 增量叠加。

**Tech Stack:** Flutter 3.x, GetX, flutter_modular, Hive, flutter_test

**Spec:** `docs/superpowers/specs/2026-06-02-collector-gamification-design.md`

**实现前默认决策（spec §11 未另行指定）：**
- 删了再存同 URL → **不计**新收藏（`countedUrlKeys` 去重）
- Phase 1 徽章图标 → **HugeIcon** 占位（`award` / `star` / `trophy`）
- 周任务 → Phase 2 独立行，不占每日 3 槽

---

## 文件结构

| 文件 | 职责 |
|------|------|
| `lib/domain/models/collector_profile.dart` | 进度模型、JSON 序列化 |
| `lib/domain/models/save_reward_result.dart` | 单次保存奖励结果 DTO |
| `lib/core/services/collector_badge_registry.dart` | 徽章元数据 + 解锁判定 |
| `lib/core/services/collector_progress_service.dart` | XP/等级/streak/持久化/onFragmentSaved |
| `lib/shared/widgets/collector_level_bar.dart` | 等级 + 进度条 |
| `lib/shared/widgets/collector_save_celebration.dart` | 保存成功庆祝 UI |
| `lib/modules/achievement/achievement_page.dart` | 徽章墙页 |
| `lib/modules/achievement/achievement_controller.dart` | 成就页数据 |
| `lib/modules/achievement/achievement_module.dart` | 路由 `/achievement` |
| `test/collector_progress_service_test.dart` | 单元测试 |
| 修改：`hive_constants.dart`, `hive_init.dart`, `app_bootstrap.dart` | 注册 box + 服务 |
| 修改：`share_save_controller.dart` | 挂钩计分 |
| 修改：`share_review_widgets.dart` | 替换 `ShareReviewSavedBody` |
| 修改：`mine_controller.dart`, `mine_tab.dart` | 等级卡 |
| 修改：`app_module.dart` | 注册 achievement 模块 |

---

## Phase 1 — MVP（本计划 Task 1–9）

### Task 1: 领域模型与徽章注册表

**Files:**
- Create: `source/src/lib/domain/models/collector_profile.dart`
- Create: `source/src/lib/domain/models/save_reward_result.dart`
- Create: `source/src/lib/core/services/collector_badge_registry.dart`

- [ ] **Step 1: 创建 `CollectorProfile`**

```dart
// source/src/lib/domain/models/collector_profile.dart
class CollectorProfile {
  const CollectorProfile({
    this.totalXp = 0,
    this.collectionStreakDays = 0,
    this.lastCollectionDate,
    this.totalSavedCount = 0,
    this.countedUrlKeys = const {},
    this.platformFirstSaved = const {},
    this.unlockedBadgeIds = const {},
    this.shareExtensionSaveCount = 0,
    this.reduceCelebration = false,
  });

  final int totalXp;
  final int collectionStreakDays;
  final String? lastCollectionDate; // yyyy-MM-dd
  final int totalSavedCount;
  final Set<String> countedUrlKeys;
  final Set<String> platformFirstSaved;
  final Set<String> unlockedBadgeIds;
  final int shareExtensionSaveCount;
  final bool reduceCelebration;

  CollectorProfile copyWith({
    int? totalXp,
    int? collectionStreakDays,
    String? lastCollectionDate,
    int? totalSavedCount,
    Set<String>? countedUrlKeys,
    Set<String>? platformFirstSaved,
    Set<String>? unlockedBadgeIds,
    int? shareExtensionSaveCount,
    bool? reduceCelebration,
  }) {
    return CollectorProfile(
      totalXp: totalXp ?? this.totalXp,
      collectionStreakDays: collectionStreakDays ?? this.collectionStreakDays,
      lastCollectionDate: lastCollectionDate ?? this.lastCollectionDate,
      totalSavedCount: totalSavedCount ?? this.totalSavedCount,
      countedUrlKeys: countedUrlKeys ?? this.countedUrlKeys,
      platformFirstSaved: platformFirstSaved ?? this.platformFirstSaved,
      unlockedBadgeIds: unlockedBadgeIds ?? this.unlockedBadgeIds,
      shareExtensionSaveCount: shareExtensionSaveCount ?? this.shareExtensionSaveCount,
      reduceCelebration: reduceCelebration ?? this.reduceCelebration,
    );
  }

  Map<String, dynamic> toJson() => {
        'totalXp': totalXp,
        'collectionStreakDays': collectionStreakDays,
        'lastCollectionDate': lastCollectionDate,
        'totalSavedCount': totalSavedCount,
        'countedUrlKeys': countedUrlKeys.toList(),
        'platformFirstSaved': platformFirstSaved.toList(),
        'unlockedBadgeIds': unlockedBadgeIds.toList(),
        'shareExtensionSaveCount': shareExtensionSaveCount,
        'reduceCelebration': reduceCelebration,
      };

  factory CollectorProfile.fromJson(Map<String, dynamic> json) {
    return CollectorProfile(
      totalXp: json['totalXp'] as int? ?? 0,
      collectionStreakDays: json['collectionStreakDays'] as int? ?? 0,
      lastCollectionDate: json['lastCollectionDate'] as String?,
      totalSavedCount: json['totalSavedCount'] as int? ?? 0,
      countedUrlKeys: (json['countedUrlKeys'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet(),
      platformFirstSaved: (json['platformFirstSaved'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet(),
      unlockedBadgeIds: (json['unlockedBadgeIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet(),
      shareExtensionSaveCount: json['shareExtensionSaveCount'] as int? ?? 0,
      reduceCelebration: json['reduceCelebration'] as bool? ?? false,
    );
  }
}
```

- [ ] **Step 2: 创建 `SaveRewardResult`**

```dart
// source/src/lib/domain/models/save_reward_result.dart
class SaveRewardResult {
  const SaveRewardResult({
    this.xpGained = 0,
    this.leveledUp = false,
    this.previousLevel = 1,
    this.newLevel = 1,
    this.newLevelTitle = '链记新手',
    this.newBadgeIds = const [],
    this.streakIncreased = false,
    this.collectionStreakDays = 0,
    this.totalSavedCount = 0,
  });

  final int xpGained;
  final bool leveledUp;
  final int previousLevel;
  final int newLevel;
  final String newLevelTitle;
  final List<String> newBadgeIds;
  final bool streakIncreased;
  final int collectionStreakDays;
  final int totalSavedCount;

  bool get hasMilestone =>
      leveledUp || newBadgeIds.isNotEmpty || streakIncreased;
}
```

- [ ] **Step 3: 创建 `CollectorBadgeRegistry`（Phase 1 数量线 + streak 线）**

```dart
// source/src/lib/core/services/collector_badge_registry.dart
import '../domain/models/collector_profile.dart';

class BadgeDefinition {
  const BadgeDefinition({
    required this.id,
    required this.name,
    required this.icon,
    required this.description,
    required this.isUnlocked,
    this.progressLabel,
  });

  final String id;
  final String name;
  final String icon; // HugeIcon name
  final String description;
  final bool isUnlocked;
  final String? progressLabel;
}

class CollectorBadgeRegistry {
  static const _countBadges = [
    _Meta('badge_first', '初收藏', 'star', 1),
    _Meta('badge_10', '十链', 'award', 10),
    _Meta('badge_50', '五十链', 'award', 50),
    _Meta('badge_100', '百链', 'trophy', 100),
    _Meta('badge_500', '五百链', 'trophy', 500),
  ];

  static const _streakBadges = [
    _Meta('badge_streak_3', '连收 3 天', 'fire', 3),
    _Meta('badge_streak_7', '连收 7 天', 'fire', 7),
    _Meta('badge_streak_30', '连收 30 天', 'fire', 30),
  ];

  static List<BadgeDefinition> allForProfile(CollectorProfile p) {
    final list = <BadgeDefinition>[];
    for (final m in _countBadges) {
      final unlocked = p.unlockedBadgeIds.contains(m.id) ||
          p.totalSavedCount >= m.threshold;
      list.add(BadgeDefinition(
        id: m.id,
        name: m.name,
        icon: m.icon,
        description: '累计收藏 ${m.threshold} 条',
        isUnlocked: unlocked,
        progressLabel: unlocked
            ? null
            : '${p.totalSavedCount}/${m.threshold}',
      ));
    }
    for (final m in _streakBadges) {
      final unlocked = p.unlockedBadgeIds.contains(m.id) ||
          p.collectionStreakDays >= m.threshold;
      list.add(BadgeDefinition(
        id: m.id,
        name: m.name,
        icon: m.icon,
        description: '连收 ${m.threshold} 天',
        isUnlocked: unlocked,
        progressLabel: unlocked
            ? null
            : '${p.collectionStreakDays}/${m.threshold}',
      ));
    }
    return list;
  }

  static List<String> newlyUnlocked(CollectorProfile before, CollectorProfile after) {
    final ids = <String>[];
    for (final m in [..._countBadges, ..._streakBadges]) {
      final was = before.unlockedBadgeIds.contains(m.id) ||
          _meets(before, m);
      final now = after.unlockedBadgeIds.contains(m.id) || _meets(after, m);
      if (!was && now) ids.add(m.id);
    }
    return ids;
  }

  static bool _meets(CollectorProfile p, _Meta m) {
    if (m.id.startsWith('badge_streak')) {
      return p.collectionStreakDays >= m.threshold;
    }
    return p.totalSavedCount >= m.threshold;
  }
}

class _Meta {
  const _Meta(this.id, this.name, this.icon, this.threshold);
  final String id;
  final String name;
  final String icon;
  final int threshold;
}
```

- [ ] **Step 4: 运行 analyzer**

Run: `cd source/src && dart analyze lib/domain/models/collector_profile.dart lib/domain/models/save_reward_result.dart lib/core/services/collector_badge_registry.dart`

Expected: No issues

---

### Task 2: CollectorProgressService 核心逻辑 + 单元测试

**Files:**
- Create: `source/src/lib/core/services/collector_progress_service.dart`
- Create: `source/src/test/collector_progress_service_test.dart`

- [ ] **Step 1: 写失败测试（等级 + streak + 无 XP 重复 URL）**

```dart
// source/src/test/collector_progress_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/services/collector_progress_service.dart';
import 'package:lianji/domain/models/collector_profile.dart';
import 'package:lianji/domain/models/fragment.dart';
import 'package:lianji/domain/models/platform.dart';

void main() {
  late CollectorProgressService service;

  setUp(() {
    service = CollectorProgressService(store: _MemoryStore());
  });

  Fragment _frag({String url = 'https://bilibili.com/video/1'}) {
    return Fragment.create(url: url, title: 't', platform: Platform.bilibili);
  }

  test('levelFromXp thresholds', () {
    expect(service.levelFromXp(0), 1);
    expect(service.levelFromXp(30), 2);
    expect(service.levelFromXp(29), 1);
    expect(service.titleForLevel(4), '收藏能手');
  });

  test('onFragmentSaved grants base xp and increments count', () async {
    final r = await service.onFragmentSaved(_frag(), isNew: true);
    expect(r.xpGained, greaterThanOrEqualTo(10));
    expect(r.totalSavedCount, 1);
    final p = await service.load();
    expect(p.totalSavedCount, 1);
  });

  test('duplicate url after delete does not grant xp', () async {
    await service.onFragmentSaved(_frag(), isNew: true);
    final r2 = await service.onFragmentSaved(_frag(), isNew: true);
    expect(r2.xpGained, 0);
    expect(r2.totalSavedCount, 1);
  });

  test('isNew false grants nothing', () async {
    final r = await service.onFragmentSaved(_frag(), isNew: false);
    expect(r.xpGained, 0);
  });

  test('collection streak increments on consecutive days', () async {
    service.debugSetToday('2026-06-01');
    await service.onFragmentSaved(_frag(), isNew: true);
    service.debugSetToday('2026-06-02');
    final r = await service.onFragmentSaved(
      _frag(url: 'https://bilibili.com/video/2'),
      isNew: true,
    );
    expect(r.collectionStreakDays, 2);
    expect(r.streakIncreased, isTrue);
  });
}

class _MemoryStore implements CollectorProfileStore {
  CollectorProfile _p = const CollectorProfile();

  @override
  Future<CollectorProfile> read() async => _p;

  @override
  Future<void> write(CollectorProfile profile) async {
    _p = profile;
  }
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `cd source/src && flutter test test/collector_progress_service_test.dart`

Expected: FAIL — `CollectorProgressService` / `CollectorProfileStore` not defined

- [ ] **Step 3: 实现 `CollectorProgressService`**

```dart
// source/src/lib/core/services/collector_progress_service.dart
import 'package:lianji/core/services/collector_badge_registry.dart';
import 'package:lianji/domain/models/collector_profile.dart';
import 'package:lianji/domain/models/fragment.dart';
import 'package:lianji/domain/models/save_reward_result.dart';

abstract class CollectorProfileStore {
  Future<CollectorProfile> read();
  Future<void> write(CollectorProfile profile);
}

class CollectorProgressService {
  CollectorProgressService({CollectorProfileStore? store})
      : _store = store ?? HiveCollectorProfileStore();

  final CollectorProfileStore _store;

  static const _levelXp = [0, 30, 80, 150, 250, 400, 600, 900, 1300, 1800];
  static const _levelTitles = [
    '链记新手', '拾链学徒', '碎片猎人', '收藏能手', '策展学徒',
    '百链收藏家', '多平台达人', '知识库管理员', '链记大师', '传奇收藏家',
  ];

  DateTime Function() _now = DateTime.now;

  void debugSetToday(String yyyyMmDd) {
    _now = () => DateTime.parse('$yyyyMmDd 12:00:00');
  }

  Future<CollectorProfile> load() => _store.read();

  int levelFromXp(int totalXp) {
    var level = 1;
    for (var i = 1; i < _levelXp.length; i++) {
      if (totalXp >= _levelXp[i]) level = i + 1;
    }
    return level;
  }

  String titleForLevel(int level) =>
      _levelTitles[(level - 1).clamp(0, _levelTitles.length - 1)];

  int xpToNextLevel(int totalXp) {
    final lv = levelFromXp(totalXp);
    if (lv >= _levelXp.length) return 0;
    return _levelXp[lv] - totalXp;
  }

  int levelFloorXp(int level) =>
      _levelXp[(level - 1).clamp(0, _levelXp.length - 1)];

  String canonicalUrlKey(String url) {
    var u = url.trim().toLowerCase();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<SaveRewardResult> onFragmentSaved(
    Fragment fragment, {
    required bool isNew,
    bool fromShareExtension = false,
  }) async {
    if (!isNew) {
      final p = await _store.read();
      return SaveRewardResult(
        collectionStreakDays: p.collectionStreakDays,
        totalSavedCount: p.totalSavedCount,
        newLevel: levelFromXp(p.totalXp),
        newLevelTitle: titleForLevel(levelFromXp(p.totalXp)),
        previousLevel: levelFromXp(p.totalXp),
      );
    }

    final before = await _store.read();
    final urlKey = canonicalUrlKey(fragment.url);
    if (before.countedUrlKeys.contains(urlKey)) {
      return SaveRewardResult(
        collectionStreakDays: before.collectionStreakDays,
        totalSavedCount: before.totalSavedCount,
        newLevel: levelFromXp(before.totalXp),
        newLevelTitle: titleForLevel(levelFromXp(before.totalXp)),
        previousLevel: levelFromXp(before.totalXp),
      );
    }

    final today = _dayKey(_now());
    var xp = 10;
    final todayFirst = before.lastCollectionDate != today;
    if (todayFirst) xp += 5;

    final platformKey = fragment.platform.name;
    final platformFirst = !before.platformFirstSaved.contains(platformKey);
    if (platformFirst) xp += 15;

    final streakResult = _nextStreak(before, today);
    final streakMult = _streakMultiplier(streakResult.streakDays);
    xp = (xp * streakMult).round();

    final prevLevel = levelFromXp(before.totalXp);
    final newXp = before.totalXp + xp;
    final newLevel = levelFromXp(newXp);

    var after = before.copyWith(
      totalXp: newXp,
      totalSavedCount: before.totalSavedCount + 1,
      countedUrlKeys: {...before.countedUrlKeys, urlKey},
      platformFirstSaved: platformFirst
          ? {...before.platformFirstSaved, platformKey}
          : before.platformFirstSaved,
      collectionStreakDays: streakResult.streakDays,
      lastCollectionDate: today,
      shareExtensionSaveCount: fromShareExtension
          ? before.shareExtensionSaveCount + 1
          : before.shareExtensionSaveCount,
    );

    final newBadges = CollectorBadgeRegistry.newlyUnlocked(before, after);
    if (newBadges.isNotEmpty) {
      after = after.copyWith(
        unlockedBadgeIds: {...after.unlockedBadgeIds, ...newBadges},
      );
    }

    await _store.write(after);

    return SaveRewardResult(
      xpGained: xp,
      leveledUp: newLevel > prevLevel,
      previousLevel: prevLevel,
      newLevel: newLevel,
      newLevelTitle: titleForLevel(newLevel),
      newBadgeIds: newBadges,
      streakIncreased: streakResult.increased,
      collectionStreakDays: after.collectionStreakDays,
      totalSavedCount: after.totalSavedCount,
    );
  }

  _StreakResult _nextStreak(CollectorProfile p, String today) {
    final last = p.lastCollectionDate;
    if (last == today) {
      return _StreakResult(
        streakDays: p.collectionStreakDays,
        increased: false,
      );
    }
    if (last == null) {
      return _StreakResult(streakDays: 1, increased: true);
    }
    final lastDt = DateTime.parse('$last 12:00:00');
    final todayDt = DateTime.parse('$today 12:00:00');
    final gap = todayDt.difference(lastDt).inDays;
    if (gap == 1) {
      return _StreakResult(
        streakDays: p.collectionStreakDays + 1,
        increased: true,
      );
    }
    return _StreakResult(streakDays: 1, increased: last != today);
  }

  double _streakMultiplier(int streakDays) {
    if (streakDays >= 30) return 1.5;
    if (streakDays >= 7) return 1.3;
    if (streakDays >= 3) return 1.1;
    return 1.0;
  }
}

class _StreakResult {
  const _StreakResult({required this.streakDays, required this.increased});
  final int streakDays;
  final bool increased;
}

/// Hive 实现见 Task 3
class HiveCollectorProfileStore implements CollectorProfileStore {
  @override
  Future<CollectorProfile> read() async => const CollectorProfile();

  @override
  Future<void> write(CollectorProfile profile) async {}
}
```

- [ ] **Step 4: 运行测试通过**

Run: `cd source/src && flutter test test/collector_progress_service_test.dart`

Expected: PASS (5 tests)

---

### Task 3: Hive 持久化

**Files:**
- Modify: `source/src/lib/infra/storage/hive_constants.dart`
- Modify: `source/src/lib/infra/storage/hive_init.dart`
- Modify: `source/src/lib/core/services/collector_progress_service.dart`（`HiveCollectorProfileStore` 实装）

- [ ] **Step 1: 添加 box 名**

在 `hive_constants.dart` 的 `HiveBoxNames` 中追加：

```dart
static const String collectorProgress = 'collector_progress';
```

- [ ] **Step 2: 打开 box**

在 `hive_init.dart` 的 `openBox` 区域追加：

```dart
await Hive.openBox<dynamic>(HiveBoxNames.collectorProgress);
```

- [ ] **Step 3: 实装 `HiveCollectorProfileStore`**

在 `collector_progress_service.dart` 底部替换 stub：

```dart
import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../infra/storage/hive_constants.dart';

class HiveCollectorProfileStore implements CollectorProfileStore {
  static const _profileKey = 'profile';

  Box<dynamic> get _box => Hive.box(HiveBoxNames.collectorProgress);

  @override
  Future<CollectorProfile> read() async {
    final raw = _box.get(_profileKey);
    if (raw is String && raw.isNotEmpty) {
      return CollectorProfile.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    }
    if (raw is Map) {
      return CollectorProfile.fromJson(Map<String, dynamic>.from(raw));
    }
    return const CollectorProfile();
  }

  @override
  Future<void> write(CollectorProfile profile) async {
    await _box.put(_profileKey, jsonEncode(profile.toJson()));
  }
}
```

- [ ] **Step 4: 运行全量测试**

Run: `cd source/src && flutter test test/collector_progress_service_test.dart`

Expected: PASS

---

### Task 4: 注册服务到 Bootstrap

**Files:**
- Modify: `source/src/lib/bootstrap/app_bootstrap.dart`

- [ ] **Step 1: 注册 `CollectorProgressService`**

在 `checkIn.load()` 块之后追加：

```dart
import '../core/services/collector_progress_service.dart';

// ...

if (!Get.isRegistered<CollectorProgressService>()) {
  final collector = CollectorProgressService();
  Get.put(collector, permanent: true);
  collector.load();
}
```

- [ ] **Step 2: 验证编译**

Run: `cd source/src && flutter analyze lib/bootstrap/app_bootstrap.dart`

Expected: No issues

---

### Task 5: 挂钩 ShareSaveController

**Files:**
- Modify: `source/src/lib/modules/share/share_save_controller.dart`

- [ ] **Step 1: 添加 `lastSaveReward` 与计分调用**

在 controller 中新增：

```dart
import '../../core/services/collector_progress_service.dart';
import '../../domain/models/save_reward_result.dart';

final lastSaveReward = Rxn<SaveRewardResult>();
```

在 `confirmSave()` 成功路径、`parseState.value = ParseState.saved` 之前：

```dart
var isNewFragment = false;
// ... existing branch ...
} else {
  fragment = await _buildFragmentForSave();
  // ...
  await _fragmentRepo.create(fragment);
  isNewFragment = true;
}

// ... addNode success ...

if (isNewFragment) {
  final collector = Get.find<CollectorProgressService>();
  lastSaveReward.value = await collector.onFragmentSaved(
    fragment,
    isNew: true,
    fromShareExtension: false, // Task 5b: wire from route arg if available
  );
} else {
  lastSaveReward.value = null;
}

parseState.value = ParseState.saved;
```

- [ ] **Step 2: 手动验证逻辑**

Run: `cd source/src && flutter analyze lib/modules/share/share_save_controller.dart`

Expected: No issues

---

### Task 6: 保存成功庆祝 UI

**Files:**
- Create: `source/src/lib/shared/widgets/collector_save_celebration.dart`
- Modify: `source/src/lib/modules/share/share_review_widgets.dart`

- [ ] **Step 1: 创建 `CollectorSaveCelebration`**

组件接收 `SaveRewardResult`，实现：
- `+XP` 飘字（`AnimatedOpacity` + `SlideTransition`，800ms）
- IP 猫 `Image.asset(LianjiTokens.ipHero)` scale 弹入
- 随机文案（`totalSavedCount` 代入）
- 若 `leveledUp`：底部 `showModalBottomSheet` 显示等级（带「知道了」按钮）
- 若 `newBadgeIds.isNotEmpty`：`MyUtils.showToast` 列出徽章名（Phase 1 简化）

- [ ] **Step 2: 替换 `ShareReviewSavedBody`**

将 `ShareReviewSavedBody` 改为接收 `ShareSaveController c`：

```dart
class ShareReviewSavedBody extends StatefulWidget {
  const ShareReviewSavedBody({super.key, required this.c});
  final ShareSaveController c;

  @override
  State<ShareReviewSavedBody> createState() => _ShareReviewSavedBodyState();
}
```

`initState` 中若 `c.lastSaveReward.value != null` 触发庆祝；保留「完成」按钮回首页。

更新 `ShareReviewBody` switch：

```dart
case ParseState.saved:
  return ShareReviewSavedBody(c: c);
```

- [ ] **Step 3: 热重载手测**

Run: `flutter run`（已有设备）→ 分享保存一条新链接 → 应看到 XP 飘字与猫

---

### Task 7: 我的页等级卡

**Files:**
- Create: `source/src/lib/shared/widgets/collector_level_bar.dart`
- Modify: `source/src/lib/modules/main/tabs/mine_controller.dart`
- Modify: `source/src/lib/modules/main/tabs/mine_tab.dart`

- [ ] **Step 1: 创建 `CollectorLevelBar`**

显示：等级称号、`Lv.N`、进度条（当前级内 XP / 下级所需）、**连收 N 天** 标签（粉红描边 chip，文案必须含「连收」前缀）。

- [ ] **Step 2: `MineController` 加载 collector profile**

```dart
import '../../../core/services/collector_progress_service.dart';
import '../../../domain/models/collector_profile.dart';

final collectorProfile = Rxn<CollectorProfile>();

// in loadData():
if (Get.isRegistered<CollectorProgressService>()) {
  collectorProfile.value = await Get.find<CollectorProgressService>().load();
}
```

- [ ] **Step 3: `MineTab` 插入等级卡**

在签到卡 **上方** 插入：

```dart
_sectionLabel('收藏家等级'),
const SizedBox(height: 10),
Obx(() {
  final p = _c.collectorProfile.value;
  if (p == null) return const SizedBox.shrink();
  return CollectorLevelBar(profile: p);
}),
const SizedBox(height: 20),
```

等级卡右侧加「成就 ›」跳转 `/achievement`（Task 8 完成后可用）。

---

### Task 8: 成就页与路由

**Files:**
- Create: `source/src/lib/modules/achievement/achievement_module.dart`
- Create: `source/src/lib/modules/achievement/achievement_controller.dart`
- Create: `source/src/lib/modules/achievement/achievement_page.dart`
- Modify: `source/src/lib/app/app_module.dart`

- [ ] **Step 1: `AchievementController`**

```dart
class AchievementController extends GetxController {
  final profile = Rxn<CollectorProfile>();
  final badges = <BadgeDefinition>[].obs;
  final isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    final svc = Get.find<CollectorProgressService>();
    final p = await svc.load();
    profile.value = p;
    badges.assignAll(CollectorBadgeRegistry.allForProfile(p));
    isLoading.value = false;
  }
}
```

- [ ] **Step 2: `AchievementPage`**

顶部：等级、总 XP、连收 streak、下一等级还差 XX XP。  
主体：`GridView` 2 列，已解锁彩色底 + HugeIcon；未解锁灰度 + `progressLabel`。

- [ ] **Step 3: 注册路由**

`achievement_module.dart`:

```dart
class AchievementModule extends Module {
  @override
  void routes(RouteManager r) {
    r.child('/', child: (_) => const AchievementPage());
  }
}
```

`app_module.dart`:

```dart
import '../modules/achievement/achievement_module.dart';

r.module('/achievement', module: AchievementModule());
```

导航：`Modular.to.pushNamed('/achievement/')`

- [ ] **Step 4: 手测成就页**

从「我的」进入 → 显示 8 枚 Phase 1 徽章（5 数量 + 3 streak）

---

### Task 9: Phase 1 验收回归

- [ ] **Step 1: 自动化**

Run: `cd source/src && flutter test`

Expected: 全部 PASS

- [ ] **Step 2: 手动清单（对应 spec §9 Phase 1）**

| # | 操作 | 预期 |
|---|------|------|
| 1 | 新收藏 1 条 | +XP 飘字，`totalSavedCount`=1 |
| 2 | 连续两天各收藏 1 条 | 我的页「连收 2 天」 |
| 3 | 累计 XP 达 30 | 升级弹层 Lv.2 |
| 4 | 收藏满 10 条 | 「十链」徽章解锁 |
| 5 | 同碎片重复挂链 | 无 XP |
| 6 | 签到 / 学习 / 连收 文案 | 三者前缀不混 |

- [ ] **Step 3: analyzer**

Run: `cd source/src && flutter analyze`

Expected: No issues

---

## Phase 2 — 任务与平台线（计划摘要，Task 10–12）

### Task 10: 每日任务模型与服务扩展

**Files:**
- Create: `source/src/lib/domain/models/collector_quest.dart`
- Modify: `collector_profile.dart`（`dailyQuests`, `questsDateKey`, `weeklySaveCount`）
- Modify: `collector_progress_service.dart`（`_refreshQuestsIfNeeded`, 任务进度更新）
- Create: `source/src/lib/shared/widgets/collector_daily_quest_card.dart`
- Modify: `mine_tab.dart`

任务池按 spec §4.4；周任务 `weekly_save_10` 独立卡片在任务卡下方。

### Task 11: 平台线徽章 + 首平台 XP 验证测试

扩展 `CollectorBadgeRegistry` 三个平台徽章；补测试 `platformFirst` +15 XP。

### Task 12: 学习 Tab 总收藏格跳转

Modify: `study_tab.dart` `_KpiTile('总收藏', ...)` 包 `LianjiPressable` → `/achievement/`。

---

## Phase 3 — 打磨（计划摘要，Task 13–15）

### Task 13: 升级/徽章半屏动效

抽取 `CollectorMilestoneSheet`，徽章翻转 `AnimationController`。

### Task 14: 行为线徽章 + Share Extension 计数

`confirmSave` 传入 `fromShareExtension: true`（从 share route 参数读取）；夜猫子/早起鸟按保存时刻计数。

### Task 15: 设置项「减少收藏庆祝动效」

`mine_tab.dart` 设置组新增 Switch，写回 `CollectorProfile.reduceCelebration`；`CollectorSaveCelebration` 读取后跳过猫与 sheet。

---

## Spec 覆盖自检

| Spec 章节 | 覆盖 Task |
|-----------|-----------|
| §4.1 XP 来源 | Task 2 |
| §4.2 等级 | Task 2 |
| §4.3 连收 streak | Task 2, 7 |
| §4.4 每日任务 | Task 10 (Phase 2) |
| §5 徽章 | Task 1, 8; Task 11–14 扩展 |
| §6.1 触点 P0 | Task 6, 7 |
| §6.1 触点 P1 | Task 8 |
| §6.1 触点 P2 | Task 12, 15 |
| §8 防刷 URL 去重 | Task 2 |
| §9 Phase 1 验收 | Task 9 |
| §9 Phase 2–3 | Task 10–15 |

无 TBD 占位；类型名 `CollectorProfile` / `SaveRewardResult` / `CollectorProgressService` 全文一致。

---

## 执行交接

**Plan complete and saved to `docs/superpowers/plans/2026-06-02-collector-gamification.md`. Two execution options:**

**1. Subagent-Driven (recommended)** — 每个 Task 派发独立子 Agent，Task 间做 review，迭代快

**2. Inline Execution** — 本会话按 Task 1→9 顺序直接写代码，每完成 2–3 个 Task 汇报检查点

**Which approach?**
