import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../core/ads/chain_quota_gate.dart';
import '../../shared/theme/lianji_tokens.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../shared/widgets/lianji_pressable.dart';
import 'chain_list_controller.dart';

/// 链路列表页
///
/// 集中管理用户创建的所有学习链路。
class ChainListPage extends StatelessWidget {
  const ChainListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Modular.get<ChainListController>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const LianjiHugeIcon('arrow-left', size: 24),
          onPressed: () => Modular.to.pop(),
        ),
        title: const Text('我的链路', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const LianjiHugeIcon('add', size: 24, color: LianjiTokens.pinkDeep),
            onPressed: () async => _navigateToEditor(context, null),
          ),
        ],
      ),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: LianjiTokens.pinkDeep));
        }
        if (c.chains.isEmpty) return _EmptyState();
        return _ChainList(c: c);
      }),
    );
  }

  Future<void> _navigateToEditor(BuildContext context, String? chainId) async {
    final c = Modular.get<ChainListController>();
    if (chainId == null) {
      if (!await ensureCanCreateChain(context, currentCount: c.chains.length)) {
        return;
      }
    }
    if (chainId != null) {
      Modular.to.pushNamed('/chain/edit/$chainId');
    } else {
      Modular.to.pushNamed('/chain/edit');
    }
  }
}

// ---------------------------------------------------------------------------
// Empty State
// ---------------------------------------------------------------------------

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: LianjiTokens.pinkSoft,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: LianjiHugeIcon('folder-off', size: 48, color: LianjiTokens.pinkDeep),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '还没有链路',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: LianjiTokens.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '从收藏里挑几个碎片\n连成一条学习路线吧～',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: LianjiTokens.muted),
            ),
            const SizedBox(height: 28),
            _GhostButton(
              label: '去收藏看看',
              onTap: () => Modular.to.pop(),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Chain List
// ---------------------------------------------------------------------------

class _ChainList extends StatelessWidget {
  const _ChainList({required this.c});

  final ChainListController c;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 统计条
        _StatsBar(c: c),
        // 排序
        _SortRow(c: c),
        // 列表
        Expanded(
          child: RefreshIndicator(
            onRefresh: c.load,
            color: LianjiTokens.pinkDeep,
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: c.chains.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (context, i) => _ChainCard(
                chain: c.chains[i],
                onTap: () => Modular.to.pushNamed('/chain/${c.chains[i].id}'),
                onEdit: () => Modular.to.pushNamed('/chain/edit/${c.chains[i].id}'),
                onDelete: () => _confirmDelete(context, c.chains[i].id),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定删除此链路吗？节点将一并删除，此操作不可撤销。'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('取消')),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              c.deleteChain(id);
            },
            child: Text('删除', style: TextStyle(color: const Color(0xFFFF6B6B))),
          ),
        ],
      ),
    );
  }
}

class _StatsBar extends StatelessWidget {
  const _StatsBar({required this.c});

  final ChainListController c;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: Colors.white,
      child: Obx(() => Text(
        '共 ${c.chains.length} 条 · ${0} 节点',
        style: TextStyle(
          fontSize: 14,
          color: LianjiTokens.muted,
          fontWeight: FontWeight.w500,
        ),
      )),
    );
  }
}

class _SortRow extends StatelessWidget {
  const _SortRow({required this.c});

  final ChainListController c;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      color: Colors.white,
      child: Obx(() => Row(
        children: [
          Text(
            '排序：',
            style: TextStyle(fontSize: 13, color: LianjiTokens.muted),
          ),
          _SortChip(
            label: '最近更新',
            selected: c.sortBy.value == SortBy.updated,
            onTap: () => c.setSort(SortBy.updated),
          ),
          const SizedBox(width: 8),
          _SortChip(
            label: '创建时间',
            selected: c.sortBy.value == SortBy.created,
            onTap: () => c.setSort(SortBy.created),
          ),
          const SizedBox(width: 8),
          _SortChip(
            label: '进度',
            selected: c.sortBy.value == SortBy.progress,
            onTap: () => c.setSort(SortBy.progress),
          ),
        ],
      )),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? LianjiTokens.pinkSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? LianjiTokens.pinkDeep : LianjiTokens.stroke,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? LianjiTokens.pinkDeep : LianjiTokens.muted,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Chain Card
// ---------------------------------------------------------------------------

class _ChainCard extends StatelessWidget {
  const _ChainCard({
    required this.chain,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final dynamic chain;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () => _showMenu(context),
      child: LianjiPressable(
        onTap: onTap,
        borderRadius: 20,
        child: Container(
          padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LianjiTokens.stroke),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // 封面
            _CoverBox(chain: chain),
            const SizedBox(width: 14),
            // 信息
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chain.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: LianjiTokens.ink,
                    ),
                  ),
                  if (chain.description != null && chain.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      chain.description!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
                    ),
                  ],
                  const SizedBox(height: 8),
                  // 迷你链可视化
                  _MiniChainDots(total: 5, learned: 2),
                  const SizedBox(height: 6),
                  // 进度
                  _ProgressBar(total: 8, learned: 3),
                  const SizedBox(height: 4),
                  _ProgressBar(total: 8, learned: 3),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '已学 3/8',
                        style: TextStyle(fontSize: 13, color: LianjiTokens.pinkDeep, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: chain.isPublic ? LianjiTokens.greenSoft : LianjiTokens.stroke.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          chain.isPublic ? '公开' : '私密',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: chain.isPublic ? LianjiTokens.green : LianjiTokens.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              icon: const LianjiHugeIcon('more-horizontal', size: 20, color: LianjiTokens.muted),
              onSelected: (v) {
                if (v == 'edit') onEdit();
                if (v == 'delete') onDelete();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('编辑')),
                const PopupMenuItem(value: 'delete', child: Text('删除')),
              ],
            ),
          ],
        ),
      ),
    ),
    );
  }


  void _showMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const LianjiHugeIcon('edit', size: 22),
              title: const Text('编辑'),
              onTap: () { Navigator.of(sheetContext).pop(); onEdit(); },
            ),
            ListTile(
              leading: const LianjiHugeIcon('trash', size: 22, color: Color(0xFFFF6B6B)),
              title: Text('删除', style: TextStyle(color: const Color(0xFFFF6B6B))),
              onTap: () { Navigator.of(sheetContext).pop(); onDelete(); },
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverBox extends StatelessWidget {
  const _CoverBox({required this.chain});

  final dynamic chain;

  @override
  Widget build(BuildContext context) {
    // 根据 coverColor 取渐变色
    final color = _colorForChain(chain);
    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.35),
            color.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          LianjiHugeIcon('route', size: 32, color: color.withValues(alpha: 0.8)),
          Positioned(
            right: 6,
            bottom: 6,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text('8', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _colorForChain(dynamic chain) {
    return LianjiTokens.purple;
  }
}

class _MiniChainDots extends StatelessWidget {
  const _MiniChainDots({required this.total, required this.learned});

  final int total;
  final int learned;

  @override
  Widget build(BuildContext context) {
    final display = total > 7 ? 7 : total;
    return Row(
      children: List.generate(display * 2 - 1, (i) {
        if (i.isOdd) {
          return Container(width: 6, height: 2, color: LianjiTokens.stroke);
        }
        final idx = i ~/ 2;
        final isLearned = idx < (learned * display / total).floor();
        return Container(
          width: 8, height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isLearned ? LianjiTokens.pinkDeep : LianjiTokens.stroke,
          ),
        );
      }),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.total, required this.learned});

  final int total;
  final int learned;

  @override
  Widget build(BuildContext context) {
    final progress = total > 0 ? learned / total : 0.0;
    return Container(
      height: 4,
      decoration: BoxDecoration(
        color: LianjiTokens.stroke,
        borderRadius: BorderRadius.circular(2),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [LianjiTokens.pink, LianjiTokens.purple],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

class _GhostButton extends StatelessWidget {
  const _GhostButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: LianjiTokens.pinkDeep,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
