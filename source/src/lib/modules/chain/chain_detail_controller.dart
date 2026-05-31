import 'package:get/get.dart';

import '../../domain/models/chain.dart';
import '../../domain/models/chain_node.dart';
import '../../domain/models/fragment.dart';
import '../../domain/repositories/chain_repository.dart';
import '../../domain/repositories/fragment_repository.dart';
import '../../domain/repositories/study_session_repository.dart';

/// 链路详情 Controller
class ChainDetailController extends GetxController {
  ChainDetailController();

  ChainRepository get _chainRepo => Get.find<ChainRepository>();
  FragmentRepository get _fragmentRepo => Get.find<FragmentRepository>();
  StudySessionRepository get _sessionRepo => Get.find<StudySessionRepository>();

  final chain = Rxn<Chain>();
  final chainNodes = <ChainNode>[].obs;
  final fragments = <String, Fragment>{}.obs;
  final studyCount = 0.obs;
  final isLoading = true.obs;

  String? _chainId;

  /// 加载链路数据
  Future<void> load(String chainId) async {
    _chainId = chainId;
    isLoading.value = true;
    try {
      chain.value = await _chainRepo.getChainById(chainId);
      final nodes = await _chainRepo.getNodesByChainId(chainId);
      chainNodes.assignAll(nodes);
      // 批量加载碎片
      final ids = nodes.map((n) => n.fragmentId).toList();
      if (ids.isNotEmpty) {
        final frags = await _fragmentRepo.getByIds(ids);
        fragments.assignAll({for (final f in frags) f.id: f});
      }
      studyCount.value = await _sessionRepo.getCountByChainId(chainId);
    } finally {
      isLoading.value = false;
    }
  }

  /// 获取节点对应的碎片
  Fragment? getFragment(String fragmentId) => fragments[fragmentId];

  /// 完成节点数
  int get completedCount {
    int count = 0;
    for (final node in chainNodes) {
      final frag = fragments[node.fragmentId];
      if (frag != null && frag.learnStatus.index >= 2) count++;
    }
    return count;
  }

  /// 进度百分比
  double get progressPercent =>
      chainNodes.isEmpty ? 0.0 : completedCount / chainNodes.length;

  /// 删除链路
  Future<bool> delete() async {
    final id = _chainId;
    if (id == null) return false;
    await _chainRepo.deleteChain(id);
    return true;
  }
}
