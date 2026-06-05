import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:lianji/core/services/collector_progress_service.dart';
import 'package:lianji/domain/models/collector_profile.dart';
import 'package:get/get.dart';

import '../theme/lianji_tokens.dart';
import 'lianji_huge_icon.dart';
import 'lianji_pressable.dart';

/// 收藏家等级进度条（我的页）
class CollectorLevelBar extends StatelessWidget {
  const CollectorLevelBar({super.key, required this.profile});

  final CollectorProfile profile;

  @override
  Widget build(BuildContext context) {
    final svc = Get.find<CollectorProgressService>();
    final level = svc.levelFromXp(profile.totalXp);
    final title = profile.displayTitleOverride ?? svc.titleForLevel(level);
    final floor = svc.levelFloorXp(level);
    final nextFloor =
        level < 10 ? svc.levelFloorXp(level + 1) : profile.totalXp;
    final span = (nextFloor - floor).clamp(1, 99999);
    final progress =
        ((profile.totalXp - floor) / span).clamp(0.0, 1.0).toDouble();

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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lv.$level $title',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: LianjiTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${profile.totalXp} XP · 累计收藏 ${profile.totalSavedCount} 条',
                      style: TextStyle(fontSize: 13, color: LianjiTokens.muted),
                    ),
                  ],
                ),
              ),
              LianjiPressable(
                onTap: () => Modular.to.pushNamed('/achievement/'),
                borderRadius: 12,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '成就',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: LianjiTokens.pinkDeep,
                        ),
                      ),
                      const SizedBox(width: 2),
                      LianjiHugeIcon(
                        'arrow-right',
                        size: 16,
                        color: LianjiTokens.pinkDeep,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: LianjiTokens.pinkSoft,
              color: LianjiTokens.pinkDeep,
            ),
          ),
          if (level < 10) ...[
            const SizedBox(height: 6),
            Text(
              '距下一级还差 ${svc.xpToNextLevel(profile.totalXp)} XP',
              style: TextStyle(fontSize: 12, color: LianjiTokens.mutedLight),
            ),
          ],
          if (profile.collectionStreakDays > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: LianjiTokens.orangeSoft,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: LianjiTokens.orange.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                '连收 ${profile.collectionStreakDays} 天',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: LianjiTokens.orange,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
