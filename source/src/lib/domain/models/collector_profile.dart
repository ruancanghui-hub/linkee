import 'collector_quest.dart';

/// 收藏家养成进度（本地持久化）
class CollectorProfile {
  const CollectorProfile({
    this.totalXp = 0,
    this.collectionStreakDays = 0,
    this.lastCollectionDate,
    this.totalSavedCount = 0,
    this.countedUrlKeys = const {},
    this.platformFirstSaved = const {},
    this.platformSaveCounts = const {},
    this.unlockedBadgeIds = const {},
    this.shareExtensionSaveCount = 0,
    this.nightSaveCount = 0,
    this.earlySaveCount = 0,
    this.reduceCelebration = false,
    this.dailyQuests = const [],
    this.questsDateKey = '',
    this.todaySaveCount = 0,
    this.weeklySaveCount = 0,
    this.weeklyQuestWeekKey = '',
    this.weeklyQuestClaimed = false,
    this.imageSaveCount = 0,
    this.usedTagKeys = const {},
    this.maxChainFragmentCount = 0,
    this.maxDaySaveCount = 0,
    this.weekendSaveCount = 0,
    this.recentSaveTimestampsMs = const [],
    this.unlockedBadgeDates = const {},
    this.completedSetIds = const {},
    this.displayTitleOverride,
    this.midnightSaveTriggered = false,
    this.masteredSnapshot = 0,
    this.joinDaysSnapshot = 1,
  });

  final int totalXp;
  final int collectionStreakDays;
  final String? lastCollectionDate;
  final int totalSavedCount;
  final Set<String> countedUrlKeys;
  final Set<String> platformFirstSaved;
  final Map<String, int> platformSaveCounts;
  final Set<String> unlockedBadgeIds;
  final int shareExtensionSaveCount;
  final int nightSaveCount;
  final int earlySaveCount;
  final bool reduceCelebration;
  final List<CollectorQuestState> dailyQuests;
  final String questsDateKey;
  final int todaySaveCount;
  final int weeklySaveCount;
  final String weeklyQuestWeekKey;
  final bool weeklyQuestClaimed;
  final int imageSaveCount;
  final Set<String> usedTagKeys;
  final int maxChainFragmentCount;
  final int maxDaySaveCount;
  final int weekendSaveCount;
  final List<int> recentSaveTimestampsMs;
  final Map<String, String> unlockedBadgeDates;
  final Set<String> completedSetIds;
  final String? displayTitleOverride;
  final bool midnightSaveTriggered;
  final int masteredSnapshot;
  final int joinDaysSnapshot;

  int get distinctPlatformCount => platformSaveCounts.keys.length;

  int platformCount(String platformKey) =>
      platformSaveCounts[platformKey] ?? 0;

  int get hourlySaveBurstCount {
    final now = DateTime.now().millisecondsSinceEpoch;
    final oneHourAgo = now - 3600000;
    return recentSaveTimestampsMs.where((t) => t >= oneHourAgo).length;
  }

  CollectorProfile copyWith({
    int? totalXp,
    int? collectionStreakDays,
    String? lastCollectionDate,
    int? totalSavedCount,
    Set<String>? countedUrlKeys,
    Set<String>? platformFirstSaved,
    Map<String, int>? platformSaveCounts,
    Set<String>? unlockedBadgeIds,
    int? shareExtensionSaveCount,
    int? nightSaveCount,
    int? earlySaveCount,
    bool? reduceCelebration,
    List<CollectorQuestState>? dailyQuests,
    String? questsDateKey,
    int? todaySaveCount,
    int? weeklySaveCount,
    String? weeklyQuestWeekKey,
    bool? weeklyQuestClaimed,
    int? imageSaveCount,
    Set<String>? usedTagKeys,
    int? maxChainFragmentCount,
    int? maxDaySaveCount,
    int? weekendSaveCount,
    List<int>? recentSaveTimestampsMs,
    Map<String, String>? unlockedBadgeDates,
    Set<String>? completedSetIds,
    String? displayTitleOverride,
    bool? midnightSaveTriggered,
    int? masteredSnapshot,
    int? joinDaysSnapshot,
  }) {
    return CollectorProfile(
      totalXp: totalXp ?? this.totalXp,
      collectionStreakDays: collectionStreakDays ?? this.collectionStreakDays,
      lastCollectionDate: lastCollectionDate ?? this.lastCollectionDate,
      totalSavedCount: totalSavedCount ?? this.totalSavedCount,
      countedUrlKeys: countedUrlKeys ?? this.countedUrlKeys,
      platformFirstSaved: platformFirstSaved ?? this.platformFirstSaved,
      platformSaveCounts: platformSaveCounts ?? this.platformSaveCounts,
      unlockedBadgeIds: unlockedBadgeIds ?? this.unlockedBadgeIds,
      shareExtensionSaveCount:
          shareExtensionSaveCount ?? this.shareExtensionSaveCount,
      nightSaveCount: nightSaveCount ?? this.nightSaveCount,
      earlySaveCount: earlySaveCount ?? this.earlySaveCount,
      reduceCelebration: reduceCelebration ?? this.reduceCelebration,
      dailyQuests: dailyQuests ?? this.dailyQuests,
      questsDateKey: questsDateKey ?? this.questsDateKey,
      todaySaveCount: todaySaveCount ?? this.todaySaveCount,
      weeklySaveCount: weeklySaveCount ?? this.weeklySaveCount,
      weeklyQuestWeekKey: weeklyQuestWeekKey ?? this.weeklyQuestWeekKey,
      weeklyQuestClaimed: weeklyQuestClaimed ?? this.weeklyQuestClaimed,
      imageSaveCount: imageSaveCount ?? this.imageSaveCount,
      usedTagKeys: usedTagKeys ?? this.usedTagKeys,
      maxChainFragmentCount:
          maxChainFragmentCount ?? this.maxChainFragmentCount,
      maxDaySaveCount: maxDaySaveCount ?? this.maxDaySaveCount,
      weekendSaveCount: weekendSaveCount ?? this.weekendSaveCount,
      recentSaveTimestampsMs:
          recentSaveTimestampsMs ?? this.recentSaveTimestampsMs,
      unlockedBadgeDates: unlockedBadgeDates ?? this.unlockedBadgeDates,
      completedSetIds: completedSetIds ?? this.completedSetIds,
      displayTitleOverride: displayTitleOverride ?? this.displayTitleOverride,
      midnightSaveTriggered:
          midnightSaveTriggered ?? this.midnightSaveTriggered,
      masteredSnapshot: masteredSnapshot ?? this.masteredSnapshot,
      joinDaysSnapshot: joinDaysSnapshot ?? this.joinDaysSnapshot,
    );
  }

  Map<String, dynamic> toJson() => {
        'totalXp': totalXp,
        'collectionStreakDays': collectionStreakDays,
        'lastCollectionDate': lastCollectionDate,
        'totalSavedCount': totalSavedCount,
        'countedUrlKeys': countedUrlKeys.toList(),
        'platformFirstSaved': platformFirstSaved.toList(),
        'platformSaveCounts': platformSaveCounts,
        'unlockedBadgeIds': unlockedBadgeIds.toList(),
        'shareExtensionSaveCount': shareExtensionSaveCount,
        'nightSaveCount': nightSaveCount,
        'earlySaveCount': earlySaveCount,
        'reduceCelebration': reduceCelebration,
        'dailyQuests': dailyQuests.map((e) => e.toJson()).toList(),
        'questsDateKey': questsDateKey,
        'todaySaveCount': todaySaveCount,
        'weeklySaveCount': weeklySaveCount,
        'weeklyQuestWeekKey': weeklyQuestWeekKey,
        'weeklyQuestClaimed': weeklyQuestClaimed,
        'imageSaveCount': imageSaveCount,
        'usedTagKeys': usedTagKeys.toList(),
        'maxChainFragmentCount': maxChainFragmentCount,
        'maxDaySaveCount': maxDaySaveCount,
        'weekendSaveCount': weekendSaveCount,
        'recentSaveTimestampsMs': recentSaveTimestampsMs,
        'unlockedBadgeDates': unlockedBadgeDates,
        'completedSetIds': completedSetIds.toList(),
        'displayTitleOverride': displayTitleOverride,
        'midnightSaveTriggered': midnightSaveTriggered,
        'masteredSnapshot': masteredSnapshot,
        'joinDaysSnapshot': joinDaysSnapshot,
      };

  factory CollectorProfile.fromJson(Map<String, dynamic> json) {
    final rawCounts = json['platformSaveCounts'];
    final counts = <String, int>{};
    if (rawCounts is Map) {
      rawCounts.forEach((k, v) {
        counts[k.toString()] = v is int ? v : int.tryParse('$v') ?? 0;
      });
    }
    final rawDates = json['unlockedBadgeDates'];
    final badgeDates = <String, String>{};
    if (rawDates is Map) {
      rawDates.forEach((k, v) {
        badgeDates[k.toString()] = v.toString();
      });
    }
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
      platformSaveCounts: counts,
      unlockedBadgeIds: (json['unlockedBadgeIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet(),
      shareExtensionSaveCount: json['shareExtensionSaveCount'] as int? ?? 0,
      nightSaveCount: json['nightSaveCount'] as int? ?? 0,
      earlySaveCount: json['earlySaveCount'] as int? ?? 0,
      reduceCelebration: json['reduceCelebration'] as bool? ?? false,
      dailyQuests: (json['dailyQuests'] as List<dynamic>? ?? [])
          .map((e) => CollectorQuestState.fromJson(
                Map<String, dynamic>.from(e as Map),
              ))
          .toList(),
      questsDateKey: json['questsDateKey'] as String? ?? '',
      todaySaveCount: json['todaySaveCount'] as int? ?? 0,
      weeklySaveCount: json['weeklySaveCount'] as int? ?? 0,
      weeklyQuestWeekKey: json['weeklyQuestWeekKey'] as String? ?? '',
      weeklyQuestClaimed: json['weeklyQuestClaimed'] as bool? ?? false,
      imageSaveCount: json['imageSaveCount'] as int? ?? 0,
      usedTagKeys: (json['usedTagKeys'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet(),
      maxChainFragmentCount: json['maxChainFragmentCount'] as int? ?? 0,
      maxDaySaveCount: json['maxDaySaveCount'] as int? ?? 0,
      weekendSaveCount: json['weekendSaveCount'] as int? ?? 0,
      recentSaveTimestampsMs:
          (json['recentSaveTimestampsMs'] as List<dynamic>? ?? [])
              .map((e) => e is int ? e : int.tryParse('$e') ?? 0)
              .toList(),
      unlockedBadgeDates: badgeDates,
      completedSetIds: (json['completedSetIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet(),
      displayTitleOverride: json['displayTitleOverride'] as String?,
      midnightSaveTriggered: json['midnightSaveTriggered'] as bool? ?? false,
      masteredSnapshot: json['masteredSnapshot'] as int? ?? 0,
      joinDaysSnapshot: json['joinDaysSnapshot'] as int? ?? 1,
    );
  }
}
