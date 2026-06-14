import 'package:get/get.dart';

import '../../core/ads/chain_quota_service.dart';
import '../../core/ads/vip_status_resolver.dart';
import '../../core/services/incoming_share_coordinator.dart';
import '../../domain/models/chain.dart';
import '../../domain/models/chain_color.dart';
import '../../domain/models/chain_node.dart';
import '../../domain/models/fragment.dart';
import '../../domain/repositories/chain_repository.dart';
import '../../domain/repositories/fragment_repository.dart';
import '../../shared/utils/my_utils.dart';

/// 链路编辑 Controller
class ChainEditorController extends GetxController {
  ChainEditorController();

  ChainRepository get _chainRepo => Get.find<ChainRepository>();
  FragmentRepository get _fragmentRepo => Get.find<FragmentRepository>();

  // ---------- 模式 ----------
  String? _chainId; // null = 新建模式

  // ---------- 状态 ----------
  final title = ''.obs;
  final description = ''.obs;
  final coverColor = ChainColor.pink.obs;
  final nodes = <EditorNode>[].obs;
  final isLoading = false.obs;
  final isSaving = false.obs;
  final availableFragments = <Fragment>[].obs;

  // isEditMode 改为 observable
  final isEditMode = false.obs;

  /// 初始化：新建模式
  void initNew({Fragment? firstFragment}) {
    _chainId = null;
    isEditMode.value = false;
    title.value = '';
    description.value = '';
    coverColor.value = ChainColor.pink;
    nodes.clear();
    if (firstFragment != null) {
      nodes.add(EditorNode(
        fragmentId: firstFragment.id,
        title: firstFragment.title,
        coverUrl: firstFragment.coverUrl,
        order: 1,
      ));
    }
    _loadAvailableFragments();
  }

  /// 初始化：编辑模式
  Future<void> initEdit(String chainId) async {
    _chainId = chainId;
    isEditMode.value = true;
    isLoading.value = true;
    try {
      final chain = await _chainRepo.getChainById(chainId);
      if (chain == null) return;
      title.value = chain.title;
      description.value = chain.description ?? '';
      coverColor.value = chain.coverColor;

      final rawNodes = await _chainRepo.getNodesByChainId(chainId);
      final fragments = await _fragmentRepo.getByIds(rawNodes.map((n) => n.fragmentId).toList());
      final fragMap = {for (final f in fragments) f.id: f};

      nodes.assignAll(rawNodes.map((n) {
        final frag = fragMap[n.fragmentId];
        return EditorNode(
          id: n.id,
          fragmentId: n.fragmentId,
          title: frag?.title ?? '未知碎片',
          coverUrl: frag?.coverUrl,
          localCoverPath: frag?.localCoverPath,
          referer: frag?.url,
          platform: frag?.platform.name ?? 'other',
          order: n.order,
          nodeNote: n.nodeNote,
        );
      }));

      _loadAvailableFragments();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadAvailableFragments() async {
    final all = await _fragmentRepo.getAll();
    // 过滤掉已在列表中的碎片
    final existingIds = nodes.map((n) => n.fragmentId).toSet();
    availableFragments.assignAll(all.where((f) => !existingIds.contains(f.id)));
  }

  void setTitle(String v) => title.value = v;
  void setDescription(String v) => description.value = v;
  void setCoverColor(ChainColor c) => coverColor.value = c;

  void addNode(Fragment fragment) {
    nodes.add(EditorNode(
      fragmentId: fragment.id,
      title: fragment.title,
      coverUrl: fragment.coverUrl,
      localCoverPath: fragment.localCoverPath,
      referer: fragment.url,
      platform: fragment.platform.name,
      order: nodes.length + 1,
    ));
    _loadAvailableFragments();
  }

  void removeNode(int index) {
    if (index < 0 || index >= nodes.length) return;
    nodes.removeAt(index);
    _reorder();
    _loadAvailableFragments();
  }

  void reorderNodes(int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    if (oldIndex < newIndex) newIndex -= 1;
    final item = nodes.removeAt(oldIndex);
    nodes.insert(newIndex, item);
    _reorder();
  }

  void _reorder() {
    final updated = <EditorNode>[
      for (int i = 0; i < nodes.length; i++) nodes[i].copyWith(order: i + 1),
    ];
    nodes.assignAll(updated);
  }

  void setNodeNote(int index, String note) {
    if (index < 0 || index >= nodes.length) return;
    final trimmed = note.trim();
    final n = nodes[index];
    nodes[index] = EditorNode(
      id: n.id,
      fragmentId: n.fragmentId,
      title: n.title,
      coverUrl: n.coverUrl,
      localCoverPath: n.localCoverPath,
      referer: n.referer,
      platform: n.platform,
      order: n.order,
      nodeNote: trimmed.isEmpty ? null : trimmed,
    );
  }

  /// 校验：标题必填
  String? validate() {
    if (title.value.trim().isEmpty) return '请输入链路标题';
    if (title.value.length > 30) return '标题不能超过 30 字';
    if (nodes.length > 50) return '建议控制在 50 个节点以内';
    return null;
  }

  /// 保存
  Future<bool> save() async {
    final err = validate();
    if (err != null) {
      _showToast(err);
      return false;
    }

    isSaving.value = true;
    try {
      if (!isEditMode.value) {
        final allChains = await _chainRepo.getAllChains();
        final quota = Get.find<ChainQuotaService>();
        if (!quota.canCreateChain(
          currentCount: allChains.length,
          isVip: resolveIsVip(),
        )) {
          _showToast('已达免费链路上限');
          return false;
        }
      }

      Chain chain;
      if (isEditMode.value) {
        chain = (await _chainRepo.getChainById(_chainId!))!.copyWith(
          title: title.value.trim(),
          description: description.value.trim().isEmpty ? null : description.value.trim(),
          coverColor: coverColor.value,
        );
        await _chainRepo.updateChain(chain);
      } else {
        chain = Chain.create(
          title: title.value.trim(),
          description: description.value.trim().isEmpty ? null : description.value.trim(),
          coverColor: coverColor.value,
        );
        await _chainRepo.createChain(chain);
      }

      if (isEditMode.value) {
        final oldNodes = await _chainRepo.getNodesByChainId(_chainId!);
        for (final n in oldNodes) {
          await _chainRepo.deleteNode(n.id);
        }
      }

      for (final node in nodes) {
        final chainNode = ChainNode.create(
          chainId: chain.id,
          fragmentId: node.fragmentId,
          order: node.order,
          nodeNote: node.nodeNote,
        );
        await _chainRepo.addNode(chainNode);
      }

      _showToast('链路保存成功');
      IncomingShareCoordinator.instance.notifyRefreshed();
      return true;
    } catch (e) {
      _showToast('保存失败: $e');
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  void _showToast(String msg) {
    MyUtils.showToast(msg);
  }
}

/// 编辑中的节点数据（内存中，非持久化）
class EditorNode {
  final String? id;
  final String fragmentId;
  final String title;
  final String? coverUrl;
  final String? localCoverPath;
  final String? referer;
  final String platform;
  final int order;
  final String? nodeNote;

  const EditorNode({
    this.id,
    required this.fragmentId,
    required this.title,
    this.coverUrl,
    this.localCoverPath,
    this.referer,
    this.platform = 'other',
    required this.order,
    this.nodeNote,
  });

  EditorNode copyWith({
    String? id,
    String? fragmentId,
    String? title,
    String? coverUrl,
    String? localCoverPath,
    String? referer,
    String? platform,
    int? order,
    String? nodeNote,
  }) {
    return EditorNode(
      id: id ?? this.id,
      fragmentId: fragmentId ?? this.fragmentId,
      title: title ?? this.title,
      coverUrl: coverUrl ?? this.coverUrl,
      localCoverPath: localCoverPath ?? this.localCoverPath,
      referer: referer ?? this.referer,
      platform: platform ?? this.platform,
      order: order ?? this.order,
      nodeNote: nodeNote ?? this.nodeNote,
    );
  }
}
