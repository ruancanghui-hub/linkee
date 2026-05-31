import 'package:get/get.dart';

import '../../domain/models/chain.dart';
import '../../domain/repositories/chain_repository.dart';

/// 链路列表 Controller
class ChainListController extends GetxController {
  ChainListController();

  ChainRepository get _chainRepo => Get.find<ChainRepository>();

  final chains = <Chain>[].obs;
  final isLoading = true.obs;
  final sortBy = SortBy.updated.obs; // updated / created / progress

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final all = await _chainRepo.getAllChains();
      chains.assignAll(_sort(all));
    } finally {
      isLoading.value = false;
    }
  }

  List<Chain> _sort(List<Chain> list) {
    switch (sortBy.value) {
      case SortBy.updated:
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        break;
      case SortBy.created:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case SortBy.progress:
        // 暂按更新倒序，progress 排序需要额外查询
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
    }
    return list;
  }

  void setSort(SortBy s) {
    sortBy.value = s;
    chains.assignAll(_sort(chains.toList()));
  }

  Future<void> deleteChain(String id) async {
    await _chainRepo.deleteChain(id);
    chains.removeWhere((c) => c.id == id);
  }

  /// 获取链路节点数（异步，由 View 缓存）
  Future<int> getNodeCount(String chainId) => _chainRepo.getNodeCount(chainId);
  Future<int> getCompletedCount(String chainId) => _chainRepo.getCompletedNodeCount(chainId);
}

enum SortBy { updated, created, progress }
