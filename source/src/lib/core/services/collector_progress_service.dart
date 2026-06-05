import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:lianji/core/services/collector_badge_registry.dart';
import 'package:lianji/core/services/collector_quest_registry.dart';
import 'package:lianji/core/services/collector_telemetry.dart';
import 'package:lianji/domain/models/collector_profile.dart';
import 'package:lianji/domain/models/collector_quest.dart';
import 'package:lianji/domain/models/fragment.dart';
import 'package:lianji/domain/models/fragment_save_context.dart';
import 'package:lianji/domain/models/save_reward_result.dart';
import 'package:lianji/infra/storage/hive_constants.dart';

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
    '链记新手',
    '拾链学徒',
    '碎片猎人',
    '收藏能手',
    '策展学徒',
    '百链收藏家',
    '多平台达人',
    '知识库管理员',
    '链记大师',
    '传奇收藏家',
  ];

  DateTime Function() _now = DateTime.now;

  void debugSetToday(String yyyyMmDd) {
    _now = () => DateTime.parse('$yyyyMmDd 12:00:00');
  }

  Future<CollectorProfile> load() async {
    final raw = await _store.read();
    return _ensureSchedulesFresh(raw);
  }

  Future<void> setReduceCelebration(bool value) async {
    final p = await load();
    await _store.write(p.copyWith(reduceCelebration: value));
  }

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

  String _weekKey(DateTime d) {
    final thursday = d.add(Duration(days: 3 - ((d.weekday + 6) % 7)));
    final yearStart = DateTime(thursday.year);
    final week =
        ((thursday.difference(yearStart).inDays) / 7).floor() + 1;
    return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
  }

  CollectorProfile _ensureSchedulesFresh(CollectorProfile p) {
    final today = _dayKey(_now());
    final week = _weekKey(_now());
    var next = p;
    if (p.questsDateKey != today) {
      next = next.copyWith(
        questsDateKey: today,
        dailyQuests: CollectorQuestRegistry.buildDailyQuests(today),
        todaySaveCount: 0,
      );
    }
    if (p.weeklyQuestWeekKey != week) {
      next = next.copyWith(
        weeklyQuestWeekKey: week,
        weeklySaveCount: 0,
        weekendSaveCount: 0,
        weeklyQuestClaimed: false,
      );
    }
    return next;
  }

  List<BadgeDefinition> nearUnlockBadges(CollectorProfile p, {int limit = 3}) =>
      CollectorBadgeRegistry.nearUnlockBadges(p, limit: limit);

  BadgeSetProgress? platformExplorerProgress(CollectorProfile p) =>
      CollectorBadgeRegistry.platformExplorerProgress(p);

  Future<SaveRewardResult> onFragmentSaved(
    Fragment fragment, {
    required bool isNew,
    bool fromShareExtension = false,
    FragmentSaveContext ctx = const FragmentSaveContext(),
  }) async {
    var profile = _ensureSchedulesFresh(await _store.read());
    final level = levelFromXp(profile.totalXp);
    final title = titleForLevel(level);

    if (!isNew) {
      return SaveRewardResult(
        collectionStreakDays: profile.collectionStreakDays,
        totalSavedCount: profile.totalSavedCount,
        newLevel: level,
        newLevelTitle: title,
        previousLevel: level,
      );
    }

    final urlKey = canonicalUrlKey(fragment.url);
    if (profile.countedUrlKeys.contains(urlKey)) {
      return SaveRewardResult(
        collectionStreakDays: profile.collectionStreakDays,
        totalSavedCount: profile.totalSavedCount,
        newLevel: level,
        newLevelTitle: title,
        previousLevel: level,
      );
    }

    final today = _dayKey(_now());
    final now = _now();
    var xp = 10;
    final todayFirst = profile.lastCollectionDate != today;
    if (todayFirst) xp += 5;

    final platformKey = fragment.platform.name;
    final platformFirst = !profile.platformFirstSaved.contains(platformKey);
    if (platformFirst) xp += 15;

    final streakResult = _nextStreak(profile, today);
    final streakMult = _streakMultiplier(streakResult.streakDays);
    xp = (xp * streakMult).round();

    final prevLevel = levelFromXp(profile.totalXp);
    var questXp = 0;
    final completedQuestIds = <String>[];

    final platformCounts = Map<String, int>.from(profile.platformSaveCounts);
    platformCounts[platformKey] = (platformCounts[platformKey] ?? 0) + 1;

    var nightCount = profile.nightSaveCount;
    var earlyCount = profile.earlySaveCount;
    final hour = now.hour;
    if (hour >= 22 || hour < 6) nightCount++;
    if (hour >= 6 && hour < 8) earlyCount++;

    final todaySaveCount = profile.todaySaveCount + 1;
    final weeklySaveCount = profile.weeklySaveCount + 1;

    var imageSaveCount = profile.imageSaveCount;
    if (ctx.hasShareImage ||
        (fragment.localCoverPath != null &&
            fragment.localCoverPath!.isNotEmpty)) {
      imageSaveCount++;
    }

    final usedTagKeys = Set<String>.from(profile.usedTagKeys);
    for (final tag in fragment.tags) {
      if (tag.isNotEmpty) usedTagKeys.add(tag);
    }

    var maxChainFragmentCount = profile.maxChainFragmentCount;
    if (ctx.chainFragmentCount > maxChainFragmentCount) {
      maxChainFragmentCount = ctx.chainFragmentCount;
    }

    var maxDaySaveCount = profile.maxDaySaveCount;
    if (todaySaveCount > maxDaySaveCount) {
      maxDaySaveCount = todaySaveCount;
    }

    var weekendSaveCount = profile.weekendSaveCount;
    if (now.weekday == DateTime.saturday || now.weekday == DateTime.sunday) {
      weekendSaveCount++;
    }

    var recentTimestamps = List<int>.from(profile.recentSaveTimestampsMs)
      ..add(now.millisecondsSinceEpoch);
    if (recentTimestamps.length > 10) {
      recentTimestamps =
          recentTimestamps.sublist(recentTimestamps.length - 10);
    }

    var midnightSaveTriggered = profile.midnightSaveTriggered;
    if (!midnightSaveTriggered && hour >= 0 && hour < 4) {
      midnightSaveTriggered = true;
    }

    final questUpdate = _updateQuests(
      profile: profile,
      todaySaveCount: todaySaveCount,
      platformFirst: platformFirst,
      streakDaysAfterSave: streakResult.streakDays,
      weeklySaveCount: weeklySaveCount,
    );
    questXp = questUpdate.bonusXp;
    completedQuestIds.addAll(questUpdate.completedIds);

    final newXp = profile.totalXp + xp + questXp;
    final newLevel = levelFromXp(newXp);

    var after = profile.copyWith(
      totalXp: newXp,
      totalSavedCount: profile.totalSavedCount + 1,
      countedUrlKeys: {...profile.countedUrlKeys, urlKey},
      platformFirstSaved: platformFirst
          ? {...profile.platformFirstSaved, platformKey}
          : profile.platformFirstSaved,
      platformSaveCounts: platformCounts,
      collectionStreakDays: streakResult.streakDays,
      lastCollectionDate: today,
      shareExtensionSaveCount: fromShareExtension
          ? profile.shareExtensionSaveCount + 1
          : profile.shareExtensionSaveCount,
      nightSaveCount: nightCount,
      earlySaveCount: earlyCount,
      todaySaveCount: todaySaveCount,
      weeklySaveCount: weeklySaveCount,
      dailyQuests: questUpdate.dailyQuests,
      weeklyQuestClaimed: questUpdate.weeklyClaimed,
      imageSaveCount: imageSaveCount,
      usedTagKeys: usedTagKeys,
      maxChainFragmentCount: maxChainFragmentCount,
      maxDaySaveCount: maxDaySaveCount,
      weekendSaveCount: weekendSaveCount,
      recentSaveTimestampsMs: recentTimestamps,
      midnightSaveTriggered: midnightSaveTriggered,
      masteredSnapshot: ctx.masteredFragmentCount,
      joinDaysSnapshot: ctx.joinDays,
    );

    final newBadges = CollectorBadgeRegistry.newlyUnlocked(profile, after);
    if (newBadges.isNotEmpty) {
      after = after.copyWith(
        unlockedBadgeIds: {...after.unlockedBadgeIds, ...newBadges},
      );
    }

    final badgeDates = Map<String, String>.from(after.unlockedBadgeDates);
    for (final id in newBadges) {
      badgeDates.putIfAbsent(id, () => today);
    }

    var completedSetIds = Set<String>.from(after.completedSetIds);
    final newlyCompletedSets = <String>[];
    var displayTitleOverride = after.displayTitleOverride;

    if (CollectorBadgeRegistry.isPlatformExplorerComplete(after) &&
        !completedSetIds
            .contains(CollectorBadgeRegistry.platformExplorerSetId)) {
      completedSetIds.add(CollectorBadgeRegistry.platformExplorerSetId);
      newlyCompletedSets.add(CollectorBadgeRegistry.platformExplorerSetId);
      displayTitleOverride = '多平台收藏家';
    }

    if (badgeDates.length != after.unlockedBadgeDates.length ||
        completedSetIds.length != after.completedSetIds.length ||
        displayTitleOverride != after.displayTitleOverride) {
      after = after.copyWith(
        unlockedBadgeDates: badgeDates,
        completedSetIds: completedSetIds,
        displayTitleOverride: displayTitleOverride,
      );
    }

    await _store.write(after);

    CollectorTelemetry.track('fragment_saved_reward', {
      'xp': xp + questXp,
      'level': newLevel,
      'badges': newBadges.length,
      'quests': completedQuestIds.length,
    });

    return SaveRewardResult(
      xpGained: xp + questXp,
      leveledUp: newLevel > prevLevel,
      previousLevel: prevLevel,
      newLevel: newLevel,
      newLevelTitle: titleForLevel(newLevel),
      newBadgeIds: newBadges,
      completedQuestIds: completedQuestIds,
      completedSetIds: newlyCompletedSets,
      streakIncreased: streakResult.increased,
      collectionStreakDays: after.collectionStreakDays,
      totalSavedCount: after.totalSavedCount,
    );
  }

  _QuestUpdate _updateQuests({
    required CollectorProfile profile,
    required int todaySaveCount,
    required bool platformFirst,
    required int streakDaysAfterSave,
    required int weeklySaveCount,
  }) {
    var bonusXp = 0;
    final completedIds = <String>[];
    final daily = <CollectorQuestState>[];

    for (final q in profile.dailyQuests) {
      if (q.claimed) {
        daily.add(q);
        continue;
      }
      var progress = q.progress;
      switch (q.id) {
        case CollectorQuestRegistry.dailySave1:
        case CollectorQuestRegistry.dailySave3:
          progress = todaySaveCount;
        case CollectorQuestRegistry.dailyNewPlatform:
          if (platformFirst) progress = 1;
        case CollectorQuestRegistry.dailyStreakKeep:
          if (streakDaysAfterSave >= 1) progress = 1;
      }
      final done = progress >= q.target;
      if (done && !q.claimed) {
        bonusXp += q.xpReward;
        completedIds.add(q.id);
        daily.add(q.copyWith(progress: progress, claimed: true));
      } else {
        daily.add(q.copyWith(progress: progress));
      }
    }

    var weeklyClaimed = profile.weeklyQuestClaimed;
    final weekly = CollectorQuestRegistry.weeklyQuest();
    if (!weeklyClaimed && weeklySaveCount >= weekly.target) {
      bonusXp += weekly.xpReward;
      completedIds.add(weekly.id);
      weeklyClaimed = true;
    }

    return _QuestUpdate(
      dailyQuests: daily,
      bonusXp: bonusXp,
      completedIds: completedIds,
      weeklyClaimed: weeklyClaimed,
    );
  }

  CollectorQuestState weeklyQuestFor(CollectorProfile profile) {
    final q = CollectorQuestRegistry.weeklyQuest();
    return q.copyWith(
      progress: profile.weeklySaveCount,
      claimed: profile.weeklyQuestClaimed,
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
    return _StreakResult(streakDays: 1, increased: true);
  }

  double _streakMultiplier(int streakDays) {
    if (streakDays >= 30) return 1.5;
    if (streakDays >= 7) return 1.3;
    if (streakDays >= 3) return 1.1;
    return 1.0;
  }
}

class _QuestUpdate {
  const _QuestUpdate({
    required this.dailyQuests,
    required this.bonusXp,
    required this.completedIds,
    required this.weeklyClaimed,
  });

  final List<CollectorQuestState> dailyQuests;
  final int bonusXp;
  final List<String> completedIds;
  final bool weeklyClaimed;
}

class _StreakResult {
  const _StreakResult({required this.streakDays, required this.increased});
  final int streakDays;
  final bool increased;
}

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
