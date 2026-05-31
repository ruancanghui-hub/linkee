import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/fragment_learn_service.dart';
import '../../domain/models/chain.dart';
import '../../domain/models/chain_node.dart';
import '../../domain/models/fragment.dart';
import '../../domain/models/learn_status.dart';
import '../../domain/repositories/chain_repository.dart';
import '../../domain/repositories/fragment_repository.dart';
import '../../shared/utils/my_utils.dart';

/// 链路学习模式 Controller
class ChainLearnController extends GetxController {
  ChainLearnController();

  ChainRepository get _chains => Get.find<ChainRepository>();
  FragmentRepository get _fragments => Get.find<FragmentRepository>();
  FragmentLearnService get _learn => Get.find<FragmentLearnService>();

  final chain = Rxn<Chain>();
  final nodes = <ChainNode>[].obs;
  final fragments = <Fragment>[].obs;
  final currentIndex = 0.obs;
  final isLoading = true.obs;
  final isComplete = false.obs;
  final draftStatus = Rxn<LearnStatus>();

  String? _chainId;

  Fragment? get currentFragment {
    final i = currentIndex.value;
    if (i < 0 || i >= fragments.length) return null;
    return fragments[i];
  }

  ChainNode? get currentNode {
    final i = currentIndex.value;
    if (i < 0 || i >= nodes.length) return null;
    return nodes[i];
  }

  double get progress =>
      nodes.isEmpty ? 0 : (currentIndex.value + 1) / nodes.length;

  Future<void> load(String chainId) async {
    _chainId = chainId;
    isLoading.value = true;
    isComplete.value = false;
    try {
      final c = await _chains.getChainById(chainId);
      if (c == null) {
        chain.value = null;
        return;
      }
      chain.value = c;
      final nodeList = await _chains.getNodesByChainId(chainId);
      nodes.assignAll(nodeList);
      final ids = nodeList.map((n) => n.fragmentId).toList();
      final frags = ids.isEmpty ? <Fragment>[] : await _fragments.getByIds(ids);
      final map = {for (final f in frags) f.id: f};
      fragments.assignAll(
        nodeList.map((n) => map[n.fragmentId]).whereType<Fragment>().toList(),
      );

      final nodeId = Modular.args.queryParams['nodeId'];
      var start = 0;
      if (nodeId != null && nodeId.isNotEmpty) {
        final idx = nodeList.indexWhere((n) => n.id == nodeId);
        if (idx >= 0) start = idx;
      } else {
        for (var i = 0; i < nodeList.length; i++) {
          final f = map[nodeList[i].fragmentId];
          if (f != null && f.learnStatus.index < 2) {
            start = i;
            break;
          }
        }
      }
      currentIndex.value = start.clamp(0, fragments.isNotEmpty ? fragments.length - 1 : 0);
      _syncDraftStatus();
    } finally {
      isLoading.value = false;
    }
  }

  void _syncDraftStatus() {
    draftStatus.value = currentFragment?.learnStatus ?? LearnStatus.unlearned;
  }

  void setDraftStatus(LearnStatus status) {
    draftStatus.value = status;
  }

  Future<void> persistDraftStatus() async {
    final f = currentFragment;
    final s = draftStatus.value;
    if (f == null || s == null || f.learnStatus == s) return;
    final saved = await _learn.updateLearnStatus(f, s);
    final i = currentIndex.value;
    if (i >= 0 && i < fragments.length) {
      fragments[i] = saved;
    }
  }

  Future<void> openOriginalUrl() async {
    final url = currentFragment?.url;
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      MyUtils.showToast('无法打开链接');
    }
  }

  Future<void> nextNode() async {
    await persistDraftStatus();
    if (currentIndex.value >= nodes.length - 1) {
      isComplete.value = true;
      return;
    }
    currentIndex.value++;
    _syncDraftStatus();
  }

  Future<void> skipNode() async {
    if (currentIndex.value >= nodes.length - 1) {
      isComplete.value = true;
      return;
    }
    currentIndex.value++;
    _syncDraftStatus();
  }

  void onSessionRecorded(Fragment updated) {
    final i = currentIndex.value;
    if (i >= 0 && i < fragments.length) {
      fragments[i] = updated;
      draftStatus.value = updated.learnStatus;
    }
  }

  Future<void> reloadCurrentFragment() async {
    final f = currentFragment;
    if (f == null) return;
    final updated = await _fragments.getById(f.id);
    if (updated != null) onSessionRecorded(updated);
  }

  String? get chainId => _chainId;
}
