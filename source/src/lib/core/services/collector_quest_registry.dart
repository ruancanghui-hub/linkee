import 'package:lianji/domain/models/collector_quest.dart';

/// 任务定义与每日刷新
class CollectorQuestRegistry {
  static const dailySave1 = 'daily_save_1';
  static const dailySave3 = 'daily_save_3';
  static const dailyNewPlatform = 'daily_new_platform';
  static const dailyStreakKeep = 'daily_streak_keep';
  static const weeklySave10 = 'weekly_save_10';

  static List<CollectorQuestState> buildDailyQuests(String dayKey) {
    final hash = dayKey.codeUnits.fold<int>(0, (a, b) => a + b);
    final randomId =
        hash.isEven ? dailyNewPlatform : dailyStreakKeep;

    return [
      const CollectorQuestState(
        id: dailySave1,
        title: '今日收藏 1 条',
        target: 1,
        xpReward: 20,
      ),
      const CollectorQuestState(
        id: dailySave3,
        title: '今日收藏 3 条',
        target: 3,
        xpReward: 40,
      ),
      CollectorQuestState(
        id: randomId,
        title: randomId == dailyNewPlatform
            ? '收藏一个新平台的内容'
            : '保持连收不断',
        target: 1,
        xpReward: randomId == dailyNewPlatform ? 30 : 25,
      ),
    ];
  }

  static CollectorQuestState weeklyQuest() {
    return const CollectorQuestState(
      id: weeklySave10,
      title: '本周收藏满 10 条',
      target: 10,
      xpReward: 80,
    );
  }
}
