import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../../core/services/study_stats_service.dart';
import '../../../domain/models/learn_status.dart';
import '../../../shared/theme/lianji_layout.dart';
import '../../../shared/theme/lianji_tokens.dart';
import '../../../shared/widgets/lianji_hero.dart';
import '../../../shared/widgets/lianji_huge_icon.dart';
import '../../../shared/widgets/lianji_pressable.dart';
import '../../main/main_controller.dart';
import 'study_controller.dart';

/// 学习首页 Tab
class StudyTab extends StatefulWidget {
  const StudyTab({super.key});

  @override
  State<StudyTab> createState() => _StudyTabState();
}

class _StudyTabState extends State<StudyTab> {
  late final StudyController _c;

  @override
  void initState() {
    super.initState();
    _c = Get.put(StudyController());
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (_c.isLoading.value && _c.dashboard.value == null) {
        return const Center(
          child: CircularProgressIndicator(color: LianjiTokens.pinkDeep),
        );
      }
      final stats = _c.dashboard.value;
      return LayoutBuilder(
        builder: (context, constraints) {
          return RefreshIndicator(
            onRefresh: _c.loadData,
            color: LianjiTokens.pinkDeep,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: lianjiTabScrollPadding,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const LianjiHeroSection(
                      title: '学习',
                      subtitle: '今天也来复习一下吧～',
                      imageAsset: LianjiAssets.ipTabStudy,
                    ),
                    const SizedBox(height: 18),
                    if (stats?.inProgressChain != null)
                      _InProgressChainCard(data: stats!.inProgressChain!)
                    else
                      _EmptyChainHint(onGoHome: () => Get.find<MainController>().switchTab(0)),
                    const SizedBox(height: 18),
                    if (stats != null)
                      Obx(
                        () => _KpiGrid(
                          stats: stats,
                          collectorLevel: _c.collectorLevel.value,
                        ),
                      ),
                    const SizedBox(height: 18),
                    if (stats != null && stats.pendingNodes.isNotEmpty)
                      _PendingNodesSection(nodes: stats.pendingNodes),
                    const SizedBox(height: 18),
                    _LearningTimeline(entries: stats?.timeline ?? const []),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          );
        },
      );
    });
  }
}

class _EmptyChainHint extends StatelessWidget {
  const _EmptyChainHint({required this.onGoHome});

  final VoidCallback onGoHome;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: context.lsSymmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: context.lsRadius(LianjiTokens.radiusLg),
        border: Border.all(color: LianjiTokens.stroke),
      ),
      child: Column(
        children: [
          const LianjiHugeIcon('route', size: 40, color: LianjiTokens.muted),
          const SizedBox(height: 12),
          Text(
            '还没有进行中的链路',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: LianjiTokens.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '去收藏 Tab 创建链路，开始学习之旅',
            style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
          ),
          const SizedBox(height: 16),
          LianjiPressable(
            onTap: onGoHome,
            borderRadius: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: LianjiTokens.pinkDeep,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '去收藏',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InProgressChainCard extends StatelessWidget {
  const _InProgressChainCard({required this.data});

  final InProgressChainSummary data;

  Color get color => Color(data.accentColor);

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: () => Modular.to.pushNamed('/chain/${data.chainId}'),
      borderRadius: LianjiTokens.radiusLg,
      child: Container(
        padding: context.lsSymmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              color.withValues(alpha: 0.12),
              color.withValues(alpha: 0.04),
            ],
          ),
          borderRadius: context.lsRadius(LianjiTokens.radiusLg),
          border: Border.all(color: color.withValues(alpha: 0.25)),
          boxShadow: context.lsCardShadow(),
        ),
        child: Row(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: context.lsRadius(16),
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.35),
                    color.withValues(alpha: 0.15),
                  ],
                ),
              ),
              child: Center(
                child: LianjiHugeIcon(
                  'link',
                  size: 36,
                  color: color.withValues(alpha: 0.9),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '进行中的链路',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: LianjiTokens.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: data.progress,
                      minHeight: 4,
                      backgroundColor: color.withValues(alpha: 0.2),
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '已学 ${data.learnedCount}/${data.nodeCount} · ${data.nextTitle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            LianjiPressable(
              onTap: () {
                final q = data.nextNodeId != null ? '?nodeId=${data.nextNodeId}' : '';
                Modular.to.pushNamed('/chain/learn/${data.chainId}$q');
              },
              borderRadius: 24,
              child: Container(
                padding: context.lsSymmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '继续',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(width: 4),
                    LianjiHugeIcon('arrow-right-01', size: 16, color: Colors.white),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.stats, required this.collectorLevel});

  final StudyDashboardStats stats;
  final int collectorLevel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: LianjiPressable(
            onTap: () => Modular.to.pushNamed('/achievement/'),
            borderRadius: 16,
            child: _KpiTile(
              '总收藏',
              '${stats.totalFragments}',
              '条碎片',
              'book',
              LianjiTokens.pinkDeep,
              const Color(0xFFFFF0F7),
              cornerLabel: 'Lv.$collectorLevel',
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _KpiTile(
            '学习次数',
            '${stats.sessionCount}',
            '次',
            'timer',
            LianjiTokens.purple,
            const Color(0xFFF7F0FF),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _KpiTile(
            '连续打卡',
            '${stats.streakDays}',
            '天',
            'calendar',
            LianjiTokens.green,
            const Color(0xFFDFF3DF),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: LianjiPressable(
            onTap: stats.inProgressChain != null
                ? () => Modular.to.pushNamed('/chain/${stats.inProgressChain!.chainId}')
                : null,
            borderRadius: 16,
            child: _KpiTile(
              '进行中',
              '${stats.inProgressChainCount}',
              '条链路',
              'link',
              LianjiTokens.blue,
              const Color(0xFFEDF6FF),
            ),
          ),
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile(
    this.label,
    this.value,
    this.unit,
    this.icon,
    this.color,
    this.bg, {
    this.cornerLabel,
  });

  final String label;
  final String value;
  final String unit;
  final String icon;
  final Color color;
  final Color bg;
  final String? cornerLabel;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
      padding: context.lsSymmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: context.lsRadius(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Center(child: LianjiHugeIcon(icon, size: 18, color: color)),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: LianjiTokens.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
              height: 1.1,
            ),
          ),
          Text(
            unit,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
        ),
        if (cornerLabel != null)
          Positioned(
            top: -4,
            right: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                cornerLabel!,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PendingNodesSection extends StatelessWidget {
  const _PendingNodesSection({required this.nodes});

  final List<PendingNodeSummary> nodes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '待续节点',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: LianjiTokens.ink,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 118,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: nodes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _PendingNodeCard(node: nodes[i], index: i),
          ),
        ),
      ],
    );
  }
}

class _PendingNodeCard extends StatelessWidget {
  const _PendingNodeCard({required this.node, required this.index});

  final PendingNodeSummary node;
  final int index;

  static const _colors = [
    LianjiTokens.pinkDeep,
    LianjiTokens.purple,
    LianjiTokens.blue,
  ];

  Color get color => _colors[index % _colors.length];

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: () => Modular.to.pushNamed(
        '/chain/learn/${node.chainId}?nodeId=${node.nodeId}',
      ),
      borderRadius: 16,
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                node.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              node.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.25,
                color: LianjiTokens.ink,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '继续 ›',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LearningTimeline extends StatelessWidget {
  const _LearningTimeline({required this.entries});

  final List<StudyTimelineEntry> entries;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: '学习记录',
      icon: 'book',
      child: entries.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '暂无学习记录，走链或记录心得后会出现在这里',
                style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _TimelineRow(entry: entries[i], isLast: i == entries.length - 1),
                ],
              ],
            ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.entry, required this.isLast});

  final StudyTimelineEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final style = _statusStyle(entry.status);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 18),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: style.$1),
                ),
                if (!isLast)
                  Expanded(
                    child: Center(
                      child: Container(width: 2, color: LianjiTokens.stroke),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: LianjiTokens.stroke),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: style.$1.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: LianjiHugeIcon(style.$2, size: 22, color: style.$1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                entry.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  height: 1.35,
                                  color: LianjiTokens.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatTime(entry.createdAt),
                              style: TextStyle(
                                fontSize: 12,
                                color: LianjiTokens.mutedLight,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: style.$3,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            entry.status.displayName,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: style.$4,
                            ),
                          ),
                        ),
                        if (entry.subtitle.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            entry.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: LianjiTokens.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  (Color, String, Color, Color) _statusStyle(LearnStatus s) {
    switch (s) {
      case LearnStatus.mastered:
        return (LianjiTokens.green, 'check-circle', const Color(0xFFDFF3DF), const Color(0xFF3DA84A));
      case LearnStatus.reviewing:
        return (LianjiTokens.orange, 'refresh', const Color(0xFFFFEAD8), const Color(0xFFF17616));
      case LearnStatus.learning:
        return (LianjiTokens.purple, 'play', const Color(0xFFEADCFF), const Color(0xFF8F55E9));
      case LearnStatus.unlearned:
        return (LianjiTokens.muted, 'book', LianjiTokens.stroke, LianjiTokens.muted);
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    final hm = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    if (day == today) return '今天 $hm';
    final yesterday = today.subtract(const Duration(days: 1));
    if (day == yesterday) return '昨天 $hm';
    return '${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} $hm';
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.icon, required this.child});

  final String title;
  final String icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: context.lsSymmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: context.lsRadius(LianjiTokens.radiusMd),
        border: Border.all(color: LianjiTokens.stroke),
        boxShadow: context.lsCardShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LianjiHugeIcon(icon, size: 22, color: LianjiTokens.pinkDeep),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: LianjiTokens.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
