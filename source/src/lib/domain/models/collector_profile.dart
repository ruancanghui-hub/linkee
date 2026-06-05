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

  int get distinctPlatformCount => platformSaveCounts.keys.length;

  int platformCount(String platformKey) =>
      platformSaveCounts[platformKey] ?? 0;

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
      };

  factory CollectorProfile.fromJson(Map<String, dynamic> json) {
    final rawCounts = json['platformSaveCounts'];
    final counts = <String, int>{};
    if (rawCounts is Map) {
      rawCounts.forEach((k, v) {
        counts[k.toString()] = v is int ? v : int.tryParse('$v') ?? 0;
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
    );
  }
}
