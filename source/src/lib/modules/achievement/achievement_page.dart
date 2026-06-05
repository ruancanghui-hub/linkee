import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lianji/core/services/collector_badge_registry.dart';
import 'package:lianji/core/services/collector_progress_service.dart';
import 'package:lianji/domain/models/badge_tier.dart';

import '../../shared/theme/lianji_tokens.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import 'achievement_controller.dart';

class AchievementPage extends StatefulWidget {
  const AchievementPage({super.key});

  @override
  State<AchievementPage> createState() => _AchievementPageState();
}

class _AchievementPageState extends State<AchievementPage> {
  final _scrollController = ScrollController();
  final _badgeKeys = <String, GlobalKey>{};

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _keyFor(String badgeId) =>
      _badgeKeys.putIfAbsent(badgeId, GlobalKey.new);

  void _scrollToBadge(String badgeId) {
    final key = _badgeKeys[badgeId];
    if (key?.currentContext == null) return;
    Scrollable.ensureVisible(
      key!.currentContext!,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      alignment: 0.2,
    );
  }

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
        final title = p.displayTitleOverride ?? svc.titleForLevel(level);
        final unlocked = c.badges.where((b) => b.isUnlocked).length;

        return RefreshIndicator(
          onRefresh: c.load,
          color: LianjiTokens.pinkDeep,
          child: ListView(
            controller: _scrollController,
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
              if (c.nearUnlock.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  '即将解锁',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: LianjiTokens.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 120,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: c.nearUnlock.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      final badge = c.nearUnlock[i];
                      return _NearUnlockCard(
                        badge: badge,
                        onTap: () {
                          c.focusBadge(badge.id);
                          _scrollToBadge(badge.id);
                        },
                      );
                    },
                  ),
                ),
              ],
              if (c.setProgress.value != null) ...[
                const SizedBox(height: 24),
                _SetProgressCard(progress: c.setProgress.value!),
              ],
              const SizedBox(height: 24),
              ...c.badgeGroups.map(
                (g) => _BadgeSection(
                  group: g,
                  highlightId: c.highlightBadgeId.value,
                  keyFor: _keyFor,
                ),
              ),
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

class _NearUnlockCard extends StatelessWidget {
  const _NearUnlockCard({required this.badge, required this.onTap});

  final BadgeDefinition badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: LianjiTokens.pinkDeep.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LianjiHugeIcon(badge.icon, size: 24, color: LianjiTokens.pinkDeep),
            const Spacer(),
            Text(
              badge.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: LianjiTokens.ink,
              ),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: badge.progressRatio,
                minHeight: 6,
                backgroundColor: LianjiTokens.pinkSoft,
                color: LianjiTokens.pinkDeep,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              badge.progressLabel ?? '',
              style: TextStyle(fontSize: 11, color: LianjiTokens.mutedLight),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetProgressCard extends StatelessWidget {
  const _SetProgressCard({required this.progress});

  final BadgeSetProgress progress;

  @override
  Widget build(BuildContext context) {
    final ratio = progress.total == 0
        ? 0.0
        : (progress.unlocked / progress.total).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LianjiTokens.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  progress.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: LianjiTokens.ink,
                  ),
                ),
              ),
              Text(
                '${progress.unlocked}/${progress.total}',
                style: TextStyle(fontSize: 13, color: LianjiTokens.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: LianjiTokens.pinkSoft,
              color: LianjiTokens.pinkDeep,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            progress.claimed
                ? '已获得称号「${progress.rewardTitle}」'
                : '集满可获得称号「${progress.rewardTitle}」',
            style: TextStyle(fontSize: 12, color: LianjiTokens.mutedLight),
          ),
        ],
      ),
    );
  }
}

class _BadgeSection extends StatelessWidget {
  const _BadgeSection({
    required this.group,
    required this.highlightId,
    required this.keyFor,
  });

  final BadgeGroup group;
  final String? highlightId;
  final GlobalKey Function(String) keyFor;

  @override
  Widget build(BuildContext context) {
    final unlockedCount = group.badges.where((b) => b.isUnlocked).length;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: true,
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        title: Text(
          '${group.title.toUpperCase()} ($unlockedCount/${group.badges.length})',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: LianjiTokens.muted,
            letterSpacing: 0.6,
          ),
        ),
        children: [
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
            itemBuilder: (context, i) {
              final badge = group.badges[i];
              return _BadgeCard(
                key: keyFor(badge.id),
                badge: badge,
                highlighted: highlightId == badge.id,
              );
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({
    super.key,
    required this.badge,
    this.highlighted = false,
  });

  final BadgeDefinition badge;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: badge.isUnlocked
            ? LianjiTokens.pinkSoft.withValues(alpha: 0.6)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted
              ? LianjiTokens.pinkDeep
              : badge.isUnlocked
                  ? LianjiTokens.pinkDeep.withValues(alpha: 0.3)
                  : LianjiTokens.stroke,
          width: highlighted ? 2 : 1,
        ),
        boxShadow: highlighted
            ? [
                BoxShadow(
                  color: LianjiTokens.pinkDeep.withValues(alpha: 0.25),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              LianjiHugeIcon(
                badge.icon,
                size: 32,
                color: badge.isUnlocked
                    ? LianjiTokens.pinkDeep
                    : LianjiTokens.mutedLight,
              ),
              if (badge.hidden && badge.isUnlocked)
                Positioned(
                  top: -6,
                  right: -20,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: LianjiTokens.ink,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      '隐藏',
                      style: TextStyle(
                        fontSize: 9,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              if (badge.tier != BadgeTier.bronze && badge.isUnlocked)
                Positioned(
                  bottom: -4,
                  right: -16,
                  child: _TierDot(tier: badge.tier),
                ),
            ],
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
          if (badge.unlockedDate != null) ...[
            const SizedBox(height: 2),
            Text(
              badge.unlockedDate!,
              style: TextStyle(
                fontSize: 10,
                color: LianjiTokens.mutedLight,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TierDot extends StatelessWidget {
  const _TierDot({required this.tier});

  final BadgeTier tier;

  @override
  Widget build(BuildContext context) {
    final color = switch (tier) {
      BadgeTier.silver => const Color(0xFFC0C0C0),
      BadgeTier.gold => const Color(0xFFD4AF37),
      BadgeTier.bronze => const Color(0xFFCD7F32),
    };
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
    );
  }
}
