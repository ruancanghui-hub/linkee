import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../shared/theme/lianji_tokens.dart';
import '../../shared/widgets/lianji_fragment_cover.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../shared/widgets/lianji_pressable.dart';
import '../../shared/widgets/study_note_sheet.dart';
import 'chain_learn_complete_view.dart';
import 'chain_learn_controller.dart';

/// 链路学习模式页（P0）
class ChainLearnPage extends StatefulWidget {
  const ChainLearnPage({super.key});

  @override
  State<ChainLearnPage> createState() => _ChainLearnPageState();
}

class _ChainLearnPageState extends State<ChainLearnPage> {
  late final ChainLearnController c;
  String? _loadedChainId;

  @override
  void initState() {
    super.initState();
    c = Modular.get<ChainLearnController>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final chainId = Modular.args.params['id'] ?? '';
    if (chainId.isEmpty || chainId == _loadedChainId) return;
    _loadedChainId = chainId;
    c.load(chainId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: LianjiTokens.ink,
        elevation: 0,
        title: Obx(() {
          final chain = c.chain.value;
          return Text(chain?.title ?? '链路学习');
        }),
      ),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: LianjiTokens.pinkDeep),
          );
        }
        if (c.chain.value == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const LianjiHugeIcon('link-off', size: 48, color: LianjiTokens.muted),
                const SizedBox(height: 16),
                Text('链路不存在', style: TextStyle(color: LianjiTokens.muted)),
                TextButton(onPressed: () => Modular.to.pop(), child: const Text('返回')),
              ],
            ),
          );
        }
        if (c.isComplete.value) {
          return ChainLearnCompleteView(
            chainTitle: c.chain.value!.title,
            nodeCount: c.nodes.length,
          );
        }
        return _LearnBody(c: c);
      }),
    );
  }
}

class _LearnBody extends StatelessWidget {
  const _LearnBody({required this.c});

  final ChainLearnController c;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final index = c.currentIndex.value;
      final fragment = c.currentFragment;
      final node = c.currentNode;
      if (fragment == null || node == null) {
        return const Center(child: Text('暂无节点'));
      }

      return SingleChildScrollView(
      key: ValueKey('chain-learn-$index-${fragment.id}'),
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Obx(() {
              final p = c.progress;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '第 ${node.order} 节 / 共 ${c.nodes.length} 节',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: LianjiTokens.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: p,
                      minHeight: 6,
                      backgroundColor: LianjiTokens.pinkSoft,
                      color: LianjiTokens.pinkDeep,
                    ),
                  ),
                ],
              );
            }),
          ),
          LianjiFragmentHeroCover(fragment: fragment),
          Padding(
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
                  ),
                ),
                if (node.nodeNote != null && node.nodeNote!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: LianjiTokens.purpleSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      node.nodeNote!,
                      style: TextStyle(fontSize: 14, color: LianjiTokens.purple),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Obx(() => LearnStatusSegmented(
                      value: c.draftStatus.value ?? fragment.learnStatus,
                      onChanged: c.setDraftStatus,
                    )),
                const SizedBox(height: 16),
                LianjiPressable(
                  onTap: c.openOriginalUrl,
                  borderRadius: 14,
                  child: Container(
                    width: double.infinity,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: LianjiTokens.blueSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: LianjiTokens.blue.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LianjiHugeIcon('external-link', size: 18, color: LianjiTokens.blue),
                        const SizedBox(width: 8),
                        Text(
                          '打开原内容学习',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: LianjiTokens.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: LianjiPressable(
                        onTap: () async {
                          final saved = await showStudyNoteSheet(
                            context,
                            fragment: fragment,
                            chainId: c.chainId,
                            nodeId: node.id,
                            sectionLabel: '第 ${node.order} 节 · ${fragment.title}',
                          );
                          if (saved) await c.reloadCurrentFragment();
                        },
                        borderRadius: 14,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: LianjiTokens.stroke),
                          ),
                          child: Text(
                            '记录心得',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: LianjiTokens.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: LianjiPressable(
                        onTap: c.nextNode,
                        borderRadius: 14,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: LianjiTokens.pinkDeep,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            index >= c.nodes.length - 1 ? '完成' : '下一节',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: c.skipNode,
                    child: Text('跳过本节', style: TextStyle(color: LianjiTokens.muted)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    });
  }
}
