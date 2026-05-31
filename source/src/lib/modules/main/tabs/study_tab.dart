import 'package:flutter/material.dart';

import '../../../shared/theme/lianji_layout.dart';
import '../../../shared/theme/lianji_tokens.dart';
import '../../../shared/widgets/lianji_hero.dart';
import '../../../shared/widgets/lianji_huge_icon.dart';
import '../../../shared/widgets/lianji_pressable.dart';

/// 学习首页 Tab
///
/// 以链路学习为中心：展示进行中的链路、待续节点、学习数据。
class StudyTab extends StatelessWidget {
  const StudyTab({super.key});

  // TODO(P1-T4): 替换为真实数据
  static const _inProgressChain = _InProgressChainData(
    title: 'Python 入门路线',
    subtitle: '把 Python 入门视频串成系统路线',
    nodeCount: 8,
    learnedCount: 3,
    nextTitle: '第 4 节：变量与数据类型',
    color: LianjiTokens.purple,
  );

  static const _pendingNodes = [
    _PendingNode('第 4 节', '变量与数据类型', 1),
    _PendingNode('第 5 节', '条件与循环', 2),
    _PendingNode('第 6 节', '函数基础', 3),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: lianjiTabScrollPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LianjiHeroSection(
            title: '学习',
            subtitle: '今天也来复习一下吧～',
            imageAsset: LianjiAssets.ipTabStudy,
          ),
          SizedBox(height: 18),

          // 进行中的链路大卡
          _InProgressChainCard(data: _inProgressChain),
          SizedBox(height: 18),

          // KPI 四格
          _KpiGrid(),
          SizedBox(height: 18),

          // 待续节点横向滚动
          _PendingNodesSection(nodes: _pendingNodes),
          SizedBox(height: 18),

          // 学习记录时间线
          _LearningTimeline(),
          SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 数据模型
// ---------------------------------------------------------------------------

class _InProgressChainData {
  final String title;
  final String subtitle;
  final int nodeCount;
  final int learnedCount;
  final String nextTitle;
  final Color color;

  const _InProgressChainData({
    required this.title,
    required this.subtitle,
    required this.nodeCount,
    required this.learnedCount,
    required this.nextTitle,
    required this.color,
  });

  double get progress => nodeCount > 0 ? learnedCount / nodeCount : 0.0;
}

class _PendingNode {
  final String label;
  final String title;
  final int index;

  const _PendingNode(this.label, this.title, this.index);
}

// ---------------------------------------------------------------------------
// 进行中的链路大卡
// ---------------------------------------------------------------------------

class _InProgressChainCard extends StatelessWidget {
  const _InProgressChainCard({required this.data});

  final _InProgressChainData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: context.lsSymmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            data.color.withValues(alpha: 0.12),
            data.color.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: context.lsRadius(LianjiTokens.radiusLg),
        border: Border.all(color: data.color.withValues(alpha: 0.25)),
        boxShadow: context.lsCardShadow(),
      ),
      child: Row(
        children: [
          // 封面
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              borderRadius: context.lsRadius(16),
              gradient: LinearGradient(
                colors: [
                  data.color.withValues(alpha: 0.35),
                  data.color.withValues(alpha: 0.15),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: data.color.withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: LianjiHugeIcon(
                'link',
                size: 36,
                color: data.color.withValues(alpha: 0.9),
              ),
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 标签
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: data.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '进行中的链路',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: data.color,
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
                // 进度条
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: data.color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: data.progress,
                    child: Container(
                      decoration: BoxDecoration(
                        color: data.color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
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
                    color: data.color,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          // 继续走链按钮
          LianjiPressable(
            borderRadius: 24,
            child: Container(
              padding: context.lsSymmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: data.color,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: data.color.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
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
                  const LianjiHugeIcon('arrow-right-01', size: 16, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// KPI 四格
// ---------------------------------------------------------------------------

class _KpiGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _KpiTile('总收藏', '28', '条碎片', 'book', LianjiTokens.pinkDeep, Color(0xFFFFF0F7))),
        SizedBox(width: 10),
        Expanded(child: _KpiTile('学习次数', '18', '次', 'timer', LianjiTokens.purple, const Color(0xFFF7F0FF))),
        SizedBox(width: 10),
        Expanded(child: _KpiTile('已掌握', '5', '条', 'check-circle', LianjiTokens.green, Color(0xFFDFF3DF))),
        SizedBox(width: 10),
        Expanded(child: _KpiTile('进行中', '2', '条链路', 'link', LianjiTokens.blue, Color(0xFFEDF6FF))),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile(this.label, this.value, this.unit, this.icon, this.color, this.bg);

  final String label;
  final String value;
  final String unit;
  final String icon;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          SizedBox(height: 8),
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
    );
  }
}

// ---------------------------------------------------------------------------
// 待续节点横向滚动
// ---------------------------------------------------------------------------

class _PendingNodesSection extends StatelessWidget {
  const _PendingNodesSection({required this.nodes});

  final List<_PendingNode> nodes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            '待续节点',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: LianjiTokens.ink,
            ),
          ),
        ),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: nodes.length,
            separatorBuilder: (_, __) => SizedBox(width: 12),
            itemBuilder: (context, i) {
              final node = nodes[i];
              return _PendingNodeCard(
                label: node.label,
                title: node.title,
                index: node.index,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PendingNodeCard extends StatelessWidget {
  const _PendingNodeCard({
    required this.label,
    required this.title,
    required this.index,
  });

  final String label;
  final String title;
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
      borderRadius: 16,
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: LianjiTokens.ink,
              ),
            ),
            Row(
              children: [
                const Spacer(),
                Text(
                  '继续 ›',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 学习记录时间线
// ---------------------------------------------------------------------------

class _LearningTimeline extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: '学习记录',
      icon: 'book',
      child: Column(
        children: [
          _TimelineRow(
            icon: 'play',
            iconBg: LianjiTokens.purple,
            title: '学习了 3 个节点',
            pill: '初学',
            pillBg: const Color(0xFFEADCFF),
            pillFg: const Color(0xFF8F55E9),
            subtitle: '第 1-3 节：环境搭建与变量基础',
            time: '今天 10:30',
          ),
          const SizedBox(height: 12),
          _TimelineRow(
            icon: 'refresh',
            iconBg: LianjiTokens.orange,
            title: '复盘了 2 个节点',
            pill: '复盘',
            pillBg: const Color(0xFFFFEAD8),
            pillFg: const Color(0xFFF17616),
            subtitle: '第 1 节：Python 环境搭建',
            time: '昨天 19:45',
          ),
          const SizedBox(height: 12),
          _TimelineRow(
            icon: 'check-circle',
            iconBg: LianjiTokens.green,
            title: '掌握了 1 个节点',
            pill: '已掌握',
            pillBg: const Color(0xFFDFF3DF),
            pillFg: const Color(0xFF3DA84A),
            subtitle: 'Python 入门路线 · 第 1 节',
            time: '05-28 20:20',
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.pill,
    required this.pillBg,
    required this.pillFg,
    required this.subtitle,
    required this.time,
  });

  final String icon;
  final Color iconBg;
  final String title;
  final String pill;
  final Color pillBg;
  final Color pillFg;
  final String subtitle;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 时间线节点
          Column(
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: iconBg,
                ),
              ),
              Container(
                width: 2,
                height: 60,
                color: LianjiTokens.stroke,
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: LianjiTokens.stroke),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: iconBg.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: LianjiHugeIcon(icon, size: 20, color: iconBg),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: LianjiTokens.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: pillBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                pill,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: pillFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: LianjiTokens.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 12,
                      color: LianjiTokens.mutedLight,
                      fontWeight: FontWeight.w600,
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
}

// ---------------------------------------------------------------------------
// 通用 Panel
// ---------------------------------------------------------------------------

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.icon,
    required this.child,
  });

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
              SizedBox(width: 10),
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
