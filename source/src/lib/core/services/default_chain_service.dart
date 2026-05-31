import 'package:get/get.dart';

import '../../domain/models/chain.dart';
import '../../domain/repositories/chain_repository.dart';
import '../../shared/constants/my_constants.dart';
import '../../shared/utils/sp_utils.dart';

/// 默认「我的收藏」裢路：系统分享入库目标。
class DefaultChainService {
  DefaultChainService({ChainRepository? chainRepo})
      : _chainRepo = chainRepo ?? Get.find<ChainRepository>();

  static const String defaultTitle = '我的收藏';
  static const String defaultDescription = '从其它 App 分享的内容会自动出现在这里';

  final ChainRepository _chainRepo;

  Future<Chain> ensureDefaultChain() async {
    final savedId = SpUtils.getString(MyConstants.storageDefaultChainId);
    if (savedId != null && savedId.isNotEmpty) {
      final existing = await _chainRepo.getChainById(savedId);
      if (existing != null) return existing;
    }

    final all = await _chainRepo.getAllChains();
    if (all.isEmpty) {
      final created = await _chainRepo.createChain(
        Chain.create(title: defaultTitle, description: defaultDescription),
      );
      await SpUtils.putString(MyConstants.storageDefaultChainId, created.id);
      return created;
    }

    final byTitle = all.where((c) => c.title == defaultTitle).toList();
    if (byTitle.isNotEmpty) {
      final chain = byTitle.first;
      await SpUtils.putString(MyConstants.storageDefaultChainId, chain.id);
      return chain;
    }

    final newest = all.first;
    await SpUtils.putString(MyConstants.storageDefaultChainId, newest.id);
    return newest;
  }

  Future<String> defaultChainId() async {
    final chain = await ensureDefaultChain();
    return chain.id;
  }
}
