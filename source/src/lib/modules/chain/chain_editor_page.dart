import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../shared/theme/lianji_tokens.dart';
import '../../shared/utils/my_utils.dart';
import '../../shared/widgets/lianji_fragment_cover.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../domain/models/chain_color.dart';
import 'chain_editor_controller.dart';

/// 链路创建/编辑页面
///
/// 把多个碎片排序串联成一条链路。
class ChainEditorPage extends StatefulWidget {
  const ChainEditorPage({super.key});

  @override
  State<ChainEditorPage> createState() => _ChainEditorPageState();
}

class _ChainEditorPageState extends State<ChainEditorPage> {
  late final ChainEditorController c;
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  @override
  void initState() {
    super.initState();
    c = Get.put(ChainEditorController());
    final chainId = Modular.args.params['id'];
    if (chainId != null && chainId.isNotEmpty) {
      c.initEdit(chainId).then((_) {
        if (!mounted) return;
        _titleController.text = c.title.value;
        _descController.text = c.description.value;
        setState(() {});
      });
    } else {
      c.initNew();
      _titleController.text = c.title.value;
      _descController.text = c.description.value;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: _buildAppBar(),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: LianjiTokens.pinkDeep));
        }
        return _buildBody();
      }),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: TextButton(
        onPressed: () => Modular.to.pop(),
        child: const Text('取消', style: TextStyle(color: LianjiTokens.muted, fontSize: 16)),
      ),
      leadingWidth: 70,
      title: Text(
        _isEditing ? '编辑链路' : '新建链路',
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
      centerTitle: true,
      actions: [
        Obx(() => TextButton(
          onPressed: c.isSaving.value ? null : _handleSave,
          child: Text(
            '保存',
            style: TextStyle(
              color: c.isSaving.value ? LianjiTokens.muted : LianjiTokens.pinkDeep,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        )),
      ],
    );
  }

  Widget _buildBody() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ColorPicker(),
                const SizedBox(height: 20),
                _TitleInput(controller: _titleController),
                const SizedBox(height: 14),
                _DescInput(controller: _descController),
                const SizedBox(height: 24),
                _NodeSectionHeader(),
                const SizedBox(height: 12),
                _NodeList(),
              ],
            ),
          ),
        ),
        _BottomActions(),
      ],
    );
  }

  bool get _isEditing {
    final id = Modular.args.params['id'];
    return id != null && id.isNotEmpty;
  }

  Future<void> _handleSave() async {
    // 同步 TextField 的值到 Controller
    c.setTitle(_titleController.text);
    c.setDescription(_descController.text);

    final ok = await c.save();
    if (ok && mounted) {
      Modular.to.pop();
    }
  }
}

// ---------------------------------------------------------------------------
// Color Picker
// ---------------------------------------------------------------------------

class _ColorPicker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = Modular.get<ChainEditorController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('封面颜色', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: LianjiTokens.muted)),
        const SizedBox(height: 10),
        Obx(() => Row(
          children: ChainColor.values.map((color) {
            final selected = c.coverColor.value == color;
            return Padding(
              padding: const EdgeInsets.only(right: 14),
              child: GestureDetector(
                onTap: () => c.setCoverColor(color),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _hexToColor(color.gradientStart),
                        _hexToColor(color.gradientEnd),
                      ],
                    ),
                    border: selected ? Border.all(color: LianjiTokens.ink, width: 2) : null,
                    boxShadow: selected
                        ? [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6)]
                        : null,
                  ),
                ),
              ),
            );
          }).toList(),
        )),
      ],
    );
  }

  Color _hexToColor(String hex) {
    return Color(int.parse(hex.replaceFirst('#', '0xFF')));
  }
}

// ---------------------------------------------------------------------------
// Title Input
// ---------------------------------------------------------------------------

class _TitleInput extends StatelessWidget {
  const _TitleInput({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final c = Modular.get<ChainEditorController>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LianjiTokens.stroke),
      ),
      child: TextField(
        controller: controller,
        decoration: const InputDecoration(
          hintText: '给这条路取个名字…',
          hintStyle: TextStyle(color: LianjiTokens.mutedLight),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: LianjiTokens.ink),
        maxLength: 30,
        onChanged: c.setTitle,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Description Input
// ---------------------------------------------------------------------------

class _DescInput extends StatelessWidget {
  const _DescInput({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final c = Modular.get<ChainEditorController>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LianjiTokens.stroke),
      ),
      child: TextField(
        controller: controller,
        decoration: const InputDecoration(
          hintText: '这条路想达成什么？（可选）',
          hintStyle: TextStyle(color: LianjiTokens.mutedLight),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
        style: const TextStyle(fontSize: 15, color: LianjiTokens.ink),
        maxLines: 3,
        onChanged: c.setDescription,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Node Section Header
// ---------------------------------------------------------------------------

class _NodeSectionHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('链路节点', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: LianjiTokens.ink)),
        const SizedBox(width: 8),
        Text('· 长按拖拽排序', style: TextStyle(fontSize: 13, color: LianjiTokens.muted)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Node List (Reorderable)
// ---------------------------------------------------------------------------

class _NodeList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = Modular.get<ChainEditorController>();
    return Obx(() {
      final nodes = c.nodes.toList(growable: false);
      if (nodes.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: LianjiTokens.stroke),
          ),
          child: Center(
            child: Text(
              '还没有节点\n从下方添加碎片',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
            ),
          ),
        );
      }
      return ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: nodes.length,
        onReorder: c.reorderNodes,
        itemBuilder: (context, i) {
          final node = nodes[i];
          return _NodeListItem(
            key: ValueKey(node.id ?? 'node_${node.fragmentId}_$i'),
            node: node,
            index: i,
          );
        },
      );
    });
  }
}

class _NodeNoteField extends StatefulWidget {
  const _NodeNoteField({
    super.key,
    required this.index,
    this.initialNote,
  });

  final int index;
  final String? initialNote;

  @override
  State<_NodeNoteField> createState() => _NodeNoteFieldState();
}

class _NodeNoteFieldState extends State<_NodeNoteField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialNote ?? '');
  }

  @override
  void didUpdateWidget(_NodeNoteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.initialNote ?? '';
    if (oldWidget.initialNote != widget.initialNote && _controller.text != next) {
      _controller.text = next;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: (v) =>
          Modular.get<ChainEditorController>().setNodeNote(widget.index, v),
      style: const TextStyle(fontSize: 14, color: LianjiTokens.ink),
      decoration: InputDecoration(
        isDense: true,
        hintText: '节点说明（可选，如：先看这篇再学下一节）',
        hintStyle: const TextStyle(
          fontSize: 13,
          color: LianjiTokens.mutedLight,
        ),
        filled: true,
        fillColor: const Color(0xFFF9F9FB),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: LianjiTokens.stroke),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: LianjiTokens.stroke),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: LianjiTokens.pinkDeep, width: 1.2),
        ),
      ),
      maxLines: 2,
      minLines: 1,
    );
  }
}

class _NodeListItem extends StatelessWidget {
  const _NodeListItem({super.key, required this.node, required this.index});

  final EditorNode node;
  final int index;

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

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LianjiTokens.stroke),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
            child: Center(
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          LianjiFragmentCover(
            coverUrl: node.coverUrl,
            seedKey: node.fragmentId,
            platform: 'link',
            width: 48,
            height: 48,
            borderRadius: 12,
            iconSize: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  node.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: LianjiTokens.ink,
                  ),
                ),
                const SizedBox(height: 8),
                _NodeNoteField(
                  key: ValueKey('note_${node.fragmentId}'),
                  index: index,
                  initialNote: node.nodeNote,
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _showDeleteConfirm(context, index),
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: LianjiHugeIcon('trash', color: Color(0xFFFF6B6B), size: 20),
            ),
          ),
          ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: LianjiHugeIcon('drag', color: LianjiTokens.muted),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirm(BuildContext context, int index) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定删除此节点吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('取消')),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Modular.get<ChainEditorController>().removeNode(index);
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }
}

class _ChainConnector extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 30),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(width: 2, height: 32, color: LianjiTokens.stroke),
              Positioned(
                top: 4,
                child: Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: LianjiTokens.pink, width: 2),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.only(left: 0),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    LianjiTokens.stroke,
                    LianjiTokens.pink.withValues(alpha: 0.4),
                    LianjiTokens.stroke,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom Actions
// ---------------------------------------------------------------------------

class _BottomActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -4)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _ActionButton(
              icon: 'folder-add',
              label: '从收藏添加',
              onTap: () => _showFragmentPicker(context),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionButton(
              icon: 'link',
              label: '粘贴链接添加',
              onTap: () => MyUtils.showToast('粘贴链接功能开发中'),
            ),
          ),
        ],
      ),
    );
  }

  void _showFragmentPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) => Obx(() {
          final c = Modular.get<ChainEditorController>();
          final fragments = c.availableFragments;
          return Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10),
                width: 36, height: 4,
                decoration: BoxDecoration(
                  color: LianjiTokens.stroke,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const Text('选择碎片', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('完成'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: fragments.isEmpty
                    ? Center(child: Text('没有可添加的碎片', style: TextStyle(color: LianjiTokens.muted)))
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: fragments.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final frag = fragments[i];
                          return GestureDetector(
                            onTap: () {
                              c.addNode(frag);
                              Navigator.of(sheetContext).pop();
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: LianjiTokens.stroke),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56, height: 56,
                                    child: LianjiFragmentCover(
                                      coverUrl: frag.coverUrl,
                                      referer: frag.url,
                                      seedKey: frag.id,
                                      platform: frag.platform.name,
                                      width: 56,
                                      height: 56,
                                      borderRadius: 12,
                                      iconSize: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(frag.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 4),
                                        Text(frag.platform.displayName,
                                          style: TextStyle(fontSize: 13, color: LianjiTokens.muted)),
                                      ],
                                    ),
                                  ),
                                  const LianjiHugeIcon('add-circle', color: LianjiTokens.pinkDeep),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.onTap});

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: LianjiTokens.pinkDeep),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            LianjiHugeIcon(icon, size: 18, color: LianjiTokens.pinkDeep),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: LianjiTokens.pinkDeep)),
          ],
        ),
      ),
    );
  }
}
