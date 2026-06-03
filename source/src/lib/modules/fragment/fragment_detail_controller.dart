import 'package:get/get.dart';

import '../../domain/models/fragment.dart';
import '../../domain/models/learn_status.dart';
import '../../domain/models/chain.dart';
import '../../domain/models/chain_node.dart';
import '../../domain/models/study_session.dart';
import '../../domain/repositories/fragment_repository.dart';
import '../../domain/repositories/chain_repository.dart';
import '../../domain/repositories/study_session_repository.dart';
import '../../core/services/incoming_share_coordinator.dart';
import '../../core/services/link_metadata_service.dart';
import '../../core/services/fragment_learn_service.dart';
import '../../shared/utils/my_utils.dart';

/// 碎片详情页 Controller
class FragmentDetailController extends GetxController {
  FragmentDetailController();

  FragmentRepository get _fragmentRepo => Get.find<FragmentRepository>();
  ChainRepository get _chainRepo => Get.find<ChainRepository>();
  StudySessionRepository get _sessionRepo => Get.find<StudySessionRepository>();
  LinkMetadataService get _metadata => LinkMetadataService();

  final fragment = Rxn<Fragment>();
  final chainsOfFragment = <({Chain chain, ChainNode node})>[].obs;
  final sessions = <StudySession>[].obs;
  final isLoading = true.obs;
  final isDeleting = false.obs;

  String? _fragmentId;

  /// 加载碎片数据
  Future<void> load(String fragmentId) async {
    _fragmentId = fragmentId;
    isLoading.value = true;
    try {
      fragment.value = await _fragmentRepo.getById(fragmentId);
      if (fragment.value != null) {
        await Future.wait([
          _loadChainsOfFragment(fragmentId),
          _loadSessions(fragmentId),
        ]);
        await _maybeResolveCover(fragment.value!);
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadChainsOfFragment(String id) async {
    final result = await _chainRepo.getFragmentNodes(id);
    chainsOfFragment.assignAll(result);
  }

  Future<void> _loadSessions(String id) async {
    final result = await _sessionRepo.getByFragmentId(id);
    sessions.assignAll(result);
  }

  /// 无封面时懒解析 OG 图并持久化（仅用最新碎片，避免覆盖用户刚改的学习状态）
  Future<void> _maybeResolveCover(Fragment f) async {
    if (f.localCoverPath != null && f.localCoverPath!.trim().isNotEmpty) return;
    if (f.coverUrl != null && f.coverUrl!.trim().isNotEmpty) return;
    if (f.url.trim().isEmpty) return;
    try {
      final meta = await _metadata.resolve(f.url);
      final cover = meta.coverUrl;
      if (cover == null || cover.trim().isEmpty) return;
      final latest = await _fragmentRepo.getById(f.id);
      if (latest == null) return;
      if (latest.coverUrl != null && latest.coverUrl!.trim().isNotEmpty) return;
      if (_fragmentId != f.id) return;
      final updated = latest.copyWith(coverUrl: cover);
      fragment.value = await _fragmentRepo.update(updated);
    } catch (_) {}
  }

  /// 更新学习状态
  Future<void> updateLearnStatus(LearnStatus status) async {
    final f = fragment.value;
    if (f == null || f.learnStatus == status) return;
    fragment.value = f.copyWith(learnStatus: status);
    try {
      fragment.value =
          await Get.find<FragmentLearnService>().updateLearnStatus(f, status);
    } catch (_) {
      fragment.value = f;
    }
  }

  /// 复制链接
  void copyUrl() {
    final url = fragment.value?.url;
    if (url != null) {
      MyUtils.copyText(url);
    }
  }

  /// 删除碎片
  Future<bool> delete() async {
    final id = _fragmentId;
    if (id == null) return false;
    isDeleting.value = true;
    try {
      await _sessionRepo.deleteByFragmentId(id);
      await _fragmentRepo.delete(id);
      IncomingShareCoordinator.instance.notifyRefreshed();
      return true;
    } catch (e) {
      return false;
    } finally {
      isDeleting.value = false;
    }
  }

  /// 刷新数据
  @override
  Future<void> refresh() async {
    if (_fragmentId != null) {
      await load(_fragmentId!);
    }
  }

  /// 获取可加入的链路（排除已加入）
  Future<List<Chain>> fetchChainsAvailableToJoin() async {
    final all = await _chainRepo.getAllChains();
    final existingIds = chainsOfFragment.map((e) => e.chain.id).toSet();
    return all.where((c) => !existingIds.contains(c.id)).toList();
  }

  /// 将当前碎片加入指定链路
  Future<bool> addToChain(String chainId) async {
    final frag = fragment.value;
    if (frag == null) return false;

    try {
      final nodes = await _chainRepo.getNodesByChainId(chainId);
      if (nodes.any((n) => n.fragmentId == frag.id)) {
        MyUtils.showToast('该碎片已在此链路中');
        return false;
      }
      await _chainRepo.addNode(
        ChainNode.create(
          chainId: chainId,
          fragmentId: frag.id,
          order: nodes.length + 1,
        ),
      );
      await _loadChainsOfFragment(frag.id);
      IncomingShareCoordinator.instance.notifyRefreshed();
      MyUtils.showToast('已加入链路');
      return true;
    } catch (e) {
      MyUtils.showToast('加入失败：$e');
      return false;
    }
  }
}
