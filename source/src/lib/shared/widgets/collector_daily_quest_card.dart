import 'package:flutter/material.dart';
import 'package:lianji/core/services/collector_progress_service.dart';
import 'package:lianji/domain/models/collector_profile.dart';
import 'package:lianji/domain/models/collector_quest.dart';
import 'package:get/get.dart';

import '../theme/lianji_tokens.dart';
import 'lianji_huge_icon.dart';

/// 今日收藏任务 + 本周任务
class CollectorDailyQuestCard extends StatelessWidget {
  const CollectorDailyQuestCard({super.key, required this.profile});

  final CollectorProfile profile;

  @override
  Widget build(BuildContext context) {
    final svc = Get.find<CollectorProgressService>();
    final weekly = svc.weeklyQuestFor(profile);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LianjiTokens.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const LianjiHugeIcon('sparkles', size: 20, color: LianjiTokens.purple),
              const SizedBox(width: 8),
              const Text(
                '今日任务',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: LianjiTokens.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...profile.dailyQuests.map((q) => _QuestRow(quest: q)),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFE5E5EA)),
          const SizedBox(height: 12),
          Text(
            '本周挑战',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: LianjiTokens.muted,
            ),
          ),
          const SizedBox(height: 8),
          _QuestRow(quest: weekly),
        ],
      ),
    );
  }
}

class _QuestRow extends StatelessWidget {
  const _QuestRow({required this.quest});

  final CollectorQuestState quest;

  @override
  Widget build(BuildContext context) {
    final done = quest.claimed || quest.isComplete;
    final progress = quest.claimed ? quest.target : quest.progress;
    final ratio = (progress / quest.target).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          LianjiHugeIcon(
            done ? 'check-circle' : 'bookmark',
            size: 20,
            color: done ? LianjiTokens.green : LianjiTokens.mutedLight,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quest.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: done ? LianjiTokens.muted : LianjiTokens.ink,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 5,
                    backgroundColor: LianjiTokens.pinkSoft,
                    color: done ? LianjiTokens.green : LianjiTokens.purple,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '+${quest.xpReward}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: done ? LianjiTokens.mutedLight : const Color(0xFFB8860B),
            ),
          ),
        ],
      ),
    );
  }
}
