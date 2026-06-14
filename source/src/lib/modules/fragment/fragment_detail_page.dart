import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/ads/chain_quota_gate.dart';
import '../../domain/repositories/chain_repository.dart';
import '../../shared/theme/lianji_tokens.dart';
import '../../shared/utils/my_utils.dart';
import '../../shared/widgets/lianji_fragment_cover.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../shared/widgets/lianji_pressable.dart';
import '../../shared/widgets/study_note_sheet.dart';
import '../../domain/models/fragment.dart';
import '../../domain/models/study_session.dart';
import 'fragment_detail_controller.dart';

/// 碎片详情页
///
/// 展示单条碎片的完整信息与学习数据，
/// 提供「打开原链」和「加入链路」两大核心动作。
class FragmentDetailPage extends StatefulWidget {
  const FragmentDetailPage({super.key});

  @override
  State<FragmentDetailPage> createState() => _FragmentDetailPageState();
}

class _FragmentDetailPageState extends State<FragmentDetailPage> {
  late final FragmentDetailController c;
  String? _loadedFragmentId;

  @override
  void initState() {
    super.initState();
    c = Modular.get<FragmentDetailController>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadFromRouteIfNeeded();
  }

  void _loadFromRouteIfNeeded() {
    final fragmentId = Modular.args.params['id'] ?? '';
    if (fragmentId.isEmpty || fragmentId == _loadedFragmentId) return;
    _loadedFragmentId = fragmentId;
    c.load(fragmentId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: Obx(() {
        if (c.isLoading.value) return _Loading();
        final fragment = c.fragment.value;
        if (fragment == null) return _NotFound();
        return _Content(c: c, fragment: fragment);
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// Loading
// ---------------------------------------------------------------------------

class _Loading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: LianjiTokens.pinkDeep),
    );
  }
}

// ---------------------------------------------------------------------------
// Not Found
// ---------------------------------------------------------------------------

class _NotFound extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const LianjiHugeIcon('file-search', size: 48, color: LianjiTokens.muted),
          const SizedBox(height: 16),
          Text('碎片不存在', style: TextStyle(fontSize: 16, color: LianjiTokens.muted)),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Modular.to.pop(),
            child: const Text('返回'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Content
// ---------------------------------------------------------------------------

class _Content extends StatelessWidget {
  const _Content({required this.c, required this.fragment});

  final FragmentDetailController c;
  final Fragment fragment;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // 导航栏
        _buildAppBar(context),
        // 封面 Hero
        SliverToBoxAdapter(child: LianjiFragmentHeroCover(fragment: fragment)),
        // 正文
        SliverToBoxAdapter(child: _BodySection(c: c, fragment: fragment)),
        // KPI
        SliverToBoxAdapter(
          child: Obx(() {
            final f = c.fragment.value ?? fragment;
            return _KpiSection(fragment: f);
          }),
        ),
        // 所属链路
        SliverToBoxAdapter(child: _ChainsSection(c: c)),
        // 学习记录
        SliverToBoxAdapter(child: _SessionsSection(c: c)),
        // 底部占位
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      backgroundColor: Colors.white,
      foregroundColor: LianjiTokens.ink,
      elevation: 0,
      pinned: true,
      leading: IconButton(
        icon: const LianjiHugeIcon('arrow-left', size: 24),
        onPressed: () => Modular.to.pop(),
      ),
      title: const Text('碎片详情', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      actions: [
        PopupMenuButton<String>(
          icon: const LianjiHugeIcon('more', size: 22, color: LianjiTokens.muted),
          onSelected: (v) => _handleMenu(v, context),
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('编辑')),
            const PopupMenuItem(value: 'copy', child: Text('复制链接')),
            const PopupMenuItem(value: 'delete', child: Text('删除')),
          ],
        ),
      ],
    );
  }

  void _handleMenu(String action, BuildContext context) {
    switch (action) {
      case 'copy':
        c.copyUrl();
        break;
      case 'delete':
        _showDeleteConfirm(context);
        break;
      case 'edit':
        // TODO(P2-T2): 跳转编辑页
        break;
    }
  }

  void _showDeleteConfirm(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定删除此碎片吗？此操作不可撤销。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final ok = await c.delete();
              if (ok) Modular.to.pop();
            },
            child: Text('删除', style: TextStyle(color: const Color(0xFFFF6B6B))),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Join chain picker
// ---------------------------------------------------------------------------

Future<void> showJoinChainPicker(
  BuildContext context,
  FragmentDetailController c,
) async {
  final chains = await c.fetchChainsAvailableToJoin();
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: LianjiTokens.stroke,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '加入链路',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: LianjiTokens.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '选择要加入的链路，将追加到末尾节点',
                style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
              ),
              const SizedBox(height: 16),
              if (chains.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      '没有可加入的链路，可新建一条',
                      style: TextStyle(color: LianjiTokens.muted),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(sheetContext).size.height * 0.45,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: chains.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final chain = chains[i];
                      return LianjiPressable(
                        onTap: () async {
                          final ok = await c.addToChain(chain.id);
                          if (ok && sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                        borderRadius: 14,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: LianjiTokens.stroke),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: LianjiTokens.purpleSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Center(
                                  child: LianjiHugeIcon(
                                    'route',
                                    size: 22,
                                    color: LianjiTokens.purple,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  chain.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: LianjiTokens.ink,
                                  ),
                                ),
                              ),
                              const LianjiHugeIcon(
                                'add-circle',
                                size: 22,
                                color: LianjiTokens.pinkDeep,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    final totalCount =
                        (await Get.find<ChainRepository>().getAllChains()).length;
                    if (!sheetContext.mounted) return;
                    if (!await ensureCanCreateChain(
                      sheetContext,
                      currentCount: totalCount,
                    )) {
                      return;
                    }
                    if (!sheetContext.mounted) return;
                    Navigator.of(sheetContext).pop();
                    Modular.to.pushNamed('/chain/edit');
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: LianjiTokens.pinkDeep,
                    side: BorderSide(color: LianjiTokens.pinkDeep),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('新建链路'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Body Section
// ---------------------------------------------------------------------------

class _BodySection extends StatelessWidget {
  const _BodySection({required this.c, required this.fragment});

  final FragmentDetailController c;
  final Fragment fragment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            fragment.title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: LianjiTokens.ink,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          if (fragment.description != null && fragment.description!.isNotEmpty) ...[
            _ExpandableDescription(text: fragment.description!),
            const SizedBox(height: 12),
          ],
          if (fragment.tags.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: fragment.tags.map((t) => _TagChip(label: t)).toList(),
            ),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: LianjiTokens.blueSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    fragment.url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: LianjiTokens.blue),
                  ),
                ),
                GestureDetector(
                  onTap: c.copyUrl,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: LianjiHugeIcon('copy', size: 16, color: LianjiTokens.blue),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Obx(() {
            final f = c.fragment.value ?? fragment;
            return LearnStatusSegmented(
              value: f.learnStatus,
              onChanged: c.updateLearnStatus,
            );
          }),
          const SizedBox(height: 16),
          _PrimaryButton(
            label: '记录心得',
            icon: 'edit',
            onTap: () async {
              final saved = await showStudyNoteSheet(context, fragment: fragment);
              if (saved) await c.refresh();
            },
          ),
          const SizedBox(height: 10),
          _PrimaryButton(
            label: '打开原链接',
            icon: 'external-link',
            onTap: () => _openUrl(fragment.url),
          ),
          const SizedBox(height: 10),
          _SecondaryButton(
            label: '加入链路',
            icon: 'route',
            onTap: () => showJoinChainPicker(context, c),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        MyUtils.showToast('无法打开链接');
      }
    }
  }
}

class _ExpandableDescription extends StatefulWidget {
  const _ExpandableDescription({required this.text});
  final String text;

  @override
  State<_ExpandableDescription> createState() => _ExpandableDescriptionState();
}

class _ExpandableDescriptionState extends State<_ExpandableDescription> {
  static const _collapsedLines = 4;
  var _expanded = false;
  var _overflows = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final span = TextSpan(
              text: widget.text,
              style: const TextStyle(fontSize: 15, height: 1.5),
            );
            final tp = TextPainter(
              text: span,
              maxLines: _collapsedLines,
              textDirection: TextDirection.ltr,
            )..layout(maxWidth: constraints.maxWidth);
            final overflow = tp.didExceedMaxLines;
            if (overflow != _overflows) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _overflows = overflow);
              });
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.text,
                  style: TextStyle(
                    fontSize: 15,
                    color: LianjiTokens.muted,
                    height: 1.5,
                  ),
                  maxLines: _expanded ? null : _collapsedLines,
                  overflow: _expanded ? null : TextOverflow.ellipsis,
                ),
                if (_overflows || _expanded)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: GestureDetector(
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Text(
                        _expanded ? '收起' : '显示更多',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: LianjiTokens.pinkDeep,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.icon, required this.onTap});

  final String label;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 16,
      child: Container(
        width: double.infinity,
        height: 50,
        decoration: BoxDecoration(
          color: LianjiTokens.pinkDeep,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: LianjiTokens.pinkDeep.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            LianjiHugeIcon(icon, size: 20, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.icon, required this.onTap});

  final String label;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 16,
      child: Container(
        width: double.infinity,
        height: 50,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: LianjiTokens.pinkDeep),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            LianjiHugeIcon(icon, size: 20, color: LianjiTokens.pinkDeep),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: LianjiTokens.pinkDeep,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: LianjiTokens.pinkSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        '#$label',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: LianjiTokens.pinkDeep,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// KPI Section
// ---------------------------------------------------------------------------

class _KpiSection extends StatelessWidget {
  const _KpiSection({required this.fragment});

  final Fragment fragment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: LianjiTokens.stroke),
        ),
        child: Row(
          children: [
            Expanded(
              child: _KpiItem(
                label: '打开次数',
                value: '${fragment.openCount}',
                icon: 'eye',
              ),
            ),
            Container(width: 1, height: 40, color: LianjiTokens.stroke),
            Expanded(
              child: _KpiItem(
                label: '学习状态',
                value: fragment.learnStatus.displayName,
                icon: 'book',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiItem extends StatelessWidget {
  const _KpiItem({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final String icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LianjiHugeIcon(icon, size: 20, color: LianjiTokens.pinkDeep),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(fontSize: 13, color: LianjiTokens.muted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: LianjiTokens.ink,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Chains Section
// ---------------------------------------------------------------------------

class _ChainsSection extends StatelessWidget {
  const _ChainsSection({required this.c});

  final FragmentDetailController c;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final chains = c.chainsOfFragment;
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '已加入的链路',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: LianjiTokens.ink,
              ),
            ),
            const SizedBox(height: 12),
            if (chains.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: LianjiTokens.stroke.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '还未加入任何链路',
                        style: TextStyle(fontSize: 15, color: LianjiTokens.muted),
                      ),
                    ),
                    TextButton(
                      onPressed: () => showJoinChainPicker(context, c),
                      child: const Text('去加入 ›'),
                    ),
                  ],
                ),
              )
            else
              ...chains.map((item) => _ChainRow(item: item)),
          ],
        ),
      );
    });
  }
}

class _ChainRow extends StatelessWidget {
  const _ChainRow({required this.item});

  final ({dynamic chain, dynamic node}) item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LianjiPressable(
        onTap: () => Modular.to.pushNamed('/chain/${item.chain.id}'),
        borderRadius: 12,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: LianjiTokens.stroke),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: LianjiTokens.pinkSoft,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: LianjiHugeIcon('route', size: 16, color: LianjiTokens.pinkDeep),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.chain.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: LianjiTokens.ink,
                      ),
                    ),
                    Text(
                      '第 ${item.node.order} 节',
                      style: TextStyle(fontSize: 13, color: LianjiTokens.muted),
                    ),
                  ],
                ),
              ),
              const LianjiHugeIcon('chevron-right', size: 18, color: LianjiTokens.muted),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sessions Section
// ---------------------------------------------------------------------------

class _SessionsSection extends StatelessWidget {
  const _SessionsSection({required this.c});

  final FragmentDetailController c;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final sessions = c.sessions;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '学习记录',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: LianjiTokens.ink,
              ),
            ),
            const SizedBox(height: 12),
            if (sessions.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  '暂无学习记录',
                  style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
                ),
              )
            else
              ...sessions.take(5).map((s) => _SessionRow(session: s)),
          ],
        ),
      );
    });
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session});

  final StudySession session;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: LianjiTokens.purple,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(session.createdAt),
                  style: TextStyle(fontSize: 14, color: LianjiTokens.ink),
                ),
                if (session.note != null && session.note!.isNotEmpty)
                  Text(
                    session.note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: LianjiTokens.muted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    if (diff.inDays < 7) return '${diff.inDays} 天前';
    return '${dt.month}-${dt.day}';
  }
}
