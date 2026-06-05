import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lianji/core/services/collector_badge_registry.dart';
import 'package:lianji/core/services/collector_progress_service.dart';

import '../../shared/theme/lianji_tokens.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import 'achievement_controller.dart';

class AchievementPage extends StatelessWidget {
  const AchievementPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(AchievementController());

    return Scaffold(
      backgroundColor: const Color(0xFFFFFAFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: LianjiTokens.ink,
        title: const Text(
          '成就',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: LianjiTokens.pinkDeep),
          );
        }
        final p = c.profile.value;
        if (p == null) {
          return const Center(child: Text('暂无成就数据'));
        }
        final svc = Get.find<CollectorProgressService>();
        final level = svc.levelFromXp(p.totalXp);
        final title = svc.titleForLevel(level);
        final unlocked = c.badges.where((b) => b.isUnlocked).length;

        return RefreshIndicator(
          onRefresh: c.load,
          color: LianjiTokens.pinkDeep,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      LianjiTokens.pinkSoft,
                      Colors.white,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: LianjiTokens.stroke),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lv.$level $title',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: LianjiTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${p.totalXp} XP · 连收 ${p.collectionStreakDays} 天',
                      style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '已解锁 $unlocked / ${c.badges.length} 枚徽章',
                      style: TextStyle(
                        fontSize: 13,
                        color: LianjiTokens.mutedLight,
                      ),
                    ),
                    if (level < 10) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: _levelProgress(svc, p.totalXp, level),
                          minHeight: 8,
                          backgroundColor: Colors.white,
                          color: LianjiTokens.pinkDeep,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '下一级还差 ${svc.xpToNextLevel(p.totalXp)} XP',
                        style: TextStyle(
                          fontSize: 12,
                          color: LianjiTokens.mutedLight,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              ...c.badgeGroups.map(_BadgeSection.new),
            ],
          ),
        );
      }),
    );
  }

  double _levelProgress(
    CollectorProgressService svc,
    int totalXp,
    int level,
  ) {
    if (level >= 10) return 1;
    final floor = svc.levelFloorXp(level);
    final next = svc.levelFloorXp(level + 1);
    return ((totalXp - floor) / (next - floor)).clamp(0.0, 1.0);
  }
}

class _BadgeSection extends StatelessWidget {
  const _BadgeSection(this.group);

  final BadgeGroup group;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          group.title.toUpperCase(),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: LianjiTokens.muted,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
          ),
          itemCount: group.badges.length,
          itemBuilder: (context, i) => _BadgeCard(badge: group.badges[i]),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge});

  final BadgeDefinition badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: badge.isUnlocked
            ? LianjiTokens.pinkSoft.withValues(alpha: 0.6)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: badge.isUnlocked
              ? LianjiTokens.pinkDeep.withValues(alpha: 0.3)
              : LianjiTokens.stroke,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LianjiHugeIcon(
            badge.icon,
            size: 32,
            color: badge.isUnlocked
                ? LianjiTokens.pinkDeep
                : LianjiTokens.mutedLight,
          ),
          const SizedBox(height: 8),
          Text(
            badge.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color:
                  badge.isUnlocked ? LianjiTokens.ink : LianjiTokens.muted,
            ),
          ),
          if (badge.progressLabel != null) ...[
            const SizedBox(height: 4),
            Text(
              badge.progressLabel!,
              style: TextStyle(
                fontSize: 12,
                color: LianjiTokens.mutedLight,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
