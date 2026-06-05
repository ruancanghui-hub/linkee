/// 单次收藏保存的奖励结果（供庆祝 UI 使用）
class SaveRewardResult {
  const SaveRewardResult({
    this.xpGained = 0,
    this.leveledUp = false,
    this.previousLevel = 1,
    this.newLevel = 1,
    this.newLevelTitle = '链记新手',
    this.newBadgeIds = const [],
    this.completedQuestIds = const [],
    this.completedSetIds = const [],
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
  final List<String> completedQuestIds;
  final List<String> completedSetIds;
  final bool streakIncreased;
  final int collectionStreakDays;
  final int totalSavedCount;

  bool get hasMilestone =>
      leveledUp ||
      newBadgeIds.isNotEmpty ||
      streakIncreased ||
      completedQuestIds.isNotEmpty ||
      completedSetIds.isNotEmpty;
}
