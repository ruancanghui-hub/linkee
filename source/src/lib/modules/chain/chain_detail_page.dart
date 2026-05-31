import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../shared/theme/lianji_tokens.dart';
import '../../shared/utils/my_utils.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../shared/widgets/lianji_pressable.dart';
import '../../domain/models/chain.dart';
import '../../domain/models/chain_node.dart';
import '../../domain/models/fragment.dart';
import '../../domain/models/learn_status.dart';
import 'chain_detail_controller.dart';

/// 裢路详情页
class ChainDetailPage extends StatelessWidget {
  const ChainDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Modular.get<ChainDetailController>();
    final chainId = Modular.args.params['id'] ?? '';
    if (chainId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => c.load(chainId));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: LianjiTokens.pinkDeep),
          );
        }
        final chain = c.chain.value;
        if (chain == null) return _notFound();
        return _Content(c: c, chain: chain);
      }),
    );
  }

  Widget _notFound() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const LianjiHugeIcon('link-off', size: 48, color: LianjiTokens.muted),
          const SizedBox(height: 16),
          Text('裢路不存在', style: TextStyle(fontSize: 16, color: LianjiTokens.muted)),
          TextButton(onPressed: () => Modular.to.pop(), child: const Text('返回')),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.c, required this.chain});

  final ChainDetailController c;
  final Chain chain;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        _buildAppBar(),
        SliverToBoxAdapter(child: _HeroSection(c: c, chain: chain)),
        SliverToBoxAdapter(child: _ActionsSection(c: c, chain: chain)),
        _TimelineSection(c: c),
        SliverToBoxAdapter(child: _StatsSection(c: c)),
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: const LianjiHugeIcon('arrow-left', size: 24, color: LianjiTokens.ink),
        onPressed: () => Modular.to.pop(),
      ),
      title: const Text('裢路详情',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      actions: [
        IconButton(
          icon: const LianjiHugeIcon('share', size: 22, color: LianjiTokens.ink),
          onPressed: () => MyUtils.showToast('分享功能开发中'),
        ),
      ],
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.c, required this.chain});

  final ChainDetailController c;
  final Chain chain;

  @override
  Widget build(BuildContext context) {
    final color = _chainColor(chain.coverColor);
    final pct = (c.progressPercent * 100).round();
    final completed = c.completedCount;
    final total = c.chainNodes.length;

    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.15),
            color.withValues(alpha: 0.05),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(chain.title,
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800, color: LianjiTokens.ink)),
                if (chain.description != null && chain.description!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(chain.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: LianjiTokens.muted)),
                ],
                const SizedBox(height: 12),
                _LinearProgressBar(progress: c.progressPercent, color: color),
                const SizedBox(height: 6),
                Text('已学 $completed/$total 节',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          _ProgressRing(pct: pct, color: color),
        ],
      ),
    );
  }
}

class _LinearProgressBar extends StatelessWidget {
  const _LinearProgressBar({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 6,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(3),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.7)]),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.pct, required this.color});

  final int pct;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68, height: 68,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 68, height: 68,
            child: CircularProgressIndicator(
              value: pct / 100,
              strokeWidth: 5,
              backgroundColor: color.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          Text('$pct%',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

class _ActionsSection extends StatelessWidget {
  const _ActionsSection({required this.c, required this.chain});

  final ChainDetailController c;
  final Chain chain;

  @override
  Widget build(BuildContext context) {
    final color = _chainColor(chain.coverColor);
    final hasProgress = c.completedCount > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _ActionBtn(
              label: hasProgress ? '继续学习' : '从头开始',
              color: color,
              filled: true,
              icon: 'play-fill',
              onTap: () => Modular.to.pushNamed('/chain/learn/${chain.id}'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionBtn(
              label: '编辑裢路',
              color: color,
              filled: false,
              icon: 'edit',
              onTap: () => Modular.to.pushNamed('/chain/edit/${chain.id}'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.label,
    required this.color,
    required this.filled,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool filled;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: filled ? color : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: filled ? null : Border.all(color: color),
          boxShadow: filled
              ? [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            LianjiHugeIcon(icon, size: 20, color: filled ? Colors.white : color),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    color: filled ? Colors.white : color,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _TimelineSection extends StatelessWidget {
  const _TimelineSection({required this.c});

  final ChainDetailController c;

  @override
  Widget build(BuildContext context) {
    final nodes = c.chainNodes;
    if (nodes.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: Text('还没有节点',
                style: TextStyle(color: LianjiTokens.muted)),
          ),
        ),
      );
    }

    // 找当前学习节点
    int currentIdx = 0;
    for (int i = 0; i < nodes.length; i++) {
      final frag = c.fragments[nodes[i].fragmentId];
      if (frag == null || frag.learnStatus.index < 2) {
        currentIdx = i;
        break;
      }
      if (i == nodes.length - 1) currentIdx = i;
    }

    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final isLast = i == nodes.length - 1;
            final frag = c.fragments[nodes[i].fragmentId];
            final isCompleted = (frag?.learnStatus.index ?? 0) >= 2;
            return Column(
              children: [
                _TimelineNode(
                  node: nodes[i],
                  index: i,
                  fragment: frag,
                  isCurrent: i == currentIdx,
                  isCompleted: isCompleted,
                  onTap: () => Modular.to.pushNamed('/fragment/${nodes[i].fragmentId}'),
                ),
                if (!isLast) _TimelineConnector(isCompleted: isCompleted),
              ],
            );
          },
          childCount: nodes.length,
        ),
      ),
    );
  }
}

class _TimelineNode extends StatelessWidget {
  const _TimelineNode({
    required this.node,
    required this.index,
    required this.fragment,
    required this.isCurrent,
    required this.isCompleted,
    required this.onTap,
  });

  final ChainNode node;
  final int index;
  final Fragment? fragment;
  final bool isCurrent;
  final bool isCompleted;
  final VoidCallback onTap;

  static const _dotColors = [
    LianjiTokens.pink,
    LianjiTokens.purple,
    LianjiTokens.blue,
    LianjiTokens.green,
    LianjiTokens.orange,
  ];

  @override
  Widget build(BuildContext context) {
    final dotColor = _dotColors[index % _dotColors.length];
    final status = fragment?.learnStatus ?? LearnStatus.unlearned;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isCurrent
              ? LianjiTokens.pinkSoft.withValues(alpha: 0.4)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCurrent
                ? dotColor.withValues(alpha: 0.5)
                : LianjiTokens.stroke,
          ),
        ),
        child: Row(
          children: [
            // 序号圆
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted ? dotColor : Colors.white,
                border: Border.all(color: dotColor, width: 2),
              ),
              child: Center(
                child: isCompleted
                    ? const LianjiHugeIcon('check', size: 18, color: Colors.white)
                    : Text('${index + 1}',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700, color: dotColor)),
              ),
            ),
            const SizedBox(width: 14),
            // 封面
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: dotColor.withValues(alpha: 0.1),
              ),
              child: const Center(
                child: LianjiHugeIcon('play-circle', size: 28, color: LianjiTokens.pinkDeep),
              ),
            ),
            const SizedBox(width: 12),
            // 信息
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fragment?.title ?? '节点 ${index + 1}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: LianjiTokens.ink),
                  ),
                  if (fragment != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _StatusPill(status: status),
                        const SizedBox(width: 8),
                        Text(fragment!.platform.displayName,
                            style:
                                TextStyle(fontSize: 12, color: LianjiTokens.muted)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const LianjiHugeIcon('chevron-right', size: 20, color: LianjiTokens.muted),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final LearnStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (status) {
      LearnStatus.unlearned =>
        (const Color(0xFFF0F0F0), const Color(0xFF888888), '未学'),
      LearnStatus.learning =>
        (const Color(0xFFEADCFF), const Color(0xFF8F55E9), '初学'),
      LearnStatus.reviewing =>
        (const Color(0xFFFFEAD8), const Color(0xFFF17616), '复盘'),
      LearnStatus.mastered =>
        (const Color(0xFFDFF3DF), const Color(0xFF3DA84A), '已掌握'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(8)),
      child:
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

class _TimelineConnector extends StatelessWidget {
  const _TimelineConnector({required this.isCompleted});

  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final topColor =
        isCompleted ? LianjiTokens.pink : LianjiTokens.stroke;
    final bottomColor = LianjiTokens.stroke;

    return Container(
      height: 32,
      padding: const EdgeInsets.only(left: 32),
      child: Row(
        children: [
          Container(
            width: 2,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [topColor, bottomColor],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: LianjiHugeIcon('link', size: 16,
                color: isCompleted ? LianjiTokens.pink : LianjiTokens.mutedLight),
          ),
          Expanded(
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isCompleted
                      ? [LianjiTokens.pink, LianjiTokens.stroke]
                      : [LianjiTokens.stroke, LianjiTokens.stroke],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.c});

  final ChainDetailController c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: LianjiTokens.stroke),
        ),
        child: Row(
          children: [
            Expanded(
              child: _StatItem(
                icon: 'book',
                label: '总学习次数',
                value: '${c.studyCount.value}',
              ),
            ),
            Container(width: 1, height: 40, color: LianjiTokens.stroke),
            Expanded(
              child: _StatItem(
                icon: 'check-circle',
                label: '完成节点',
                value: '${c.completedCount}/${c.chainNodes.length}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem(
      {required this.icon, required this.label, required this.value});

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LianjiHugeIcon(icon, size: 22, color: LianjiTokens.pinkDeep),
        const SizedBox(height: 6),
        Text(label, style: TextStyle(fontSize: 13, color: LianjiTokens.muted)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: LianjiTokens.ink)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Color _chainColor(dynamic coverColor) {
  if (coverColor == null) return LianjiTokens.pinkDeep;
  final name = coverColor.toString().split('.').last;
  return switch (name) {
    'pink' => LianjiTokens.pinkDeep,
    'purple' => LianjiTokens.purple,
    'blue' => LianjiTokens.blue,
    'green' => LianjiTokens.green,
    'orange' => LianjiTokens.orange,
    'yellow' => LianjiTokens.orange,
    _ => LianjiTokens.pinkDeep,
  };
}
