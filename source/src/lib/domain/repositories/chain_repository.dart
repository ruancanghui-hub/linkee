import '../models/chain.dart';
import '../models/chain_node.dart';

/// 链路仓储层接口
///
/// 定义链路和节点数据的增删改查操作。
abstract class ChainRepository {
  // ============ 链路 CRUD ============

  /// 创建链路
  Future<Chain> createChain(Chain chain);

  /// 根据 ID 获取链路
  Future<Chain?> getChainById(String id);

  /// 获取所有链路（按更新时间倒序）
  Future<List<Chain>> getAllChains();

  /// 更新链路
  Future<Chain> updateChain(Chain chain);

  /// 删除链路（级联删除所有节点）
  Future<void> deleteChain(String id);

  // ============ 节点 CRUD ============

  /// 获取链路的所有节点（按 order 排序）
  Future<List<ChainNode>> getNodesByChainId(String chainId);

  /// 添加节点到链路
  Future<ChainNode> addNode(ChainNode node);

  /// 批量添加节点
  Future<List<ChainNode>> addNodes(List<ChainNode> nodes);

  /// 更新节点（包括 order 和 nodeNote）
  Future<ChainNode> updateNode(ChainNode node);

  /// 删除节点
  Future<void> deleteNode(String nodeId);

  /// 删除节点并重新排序（order 连续）
  Future<void> deleteNodeAndResort(String chainId, int deletedOrder);

  /// 批量更新节点顺序
  Future<void> reorderNodes(String chainId, List<String> nodeIds);

  // ============ 统计查询 ============

  /// 获取链路的节点数量
  Future<int> getNodeCount(String chainId);

  /// 获取链路已完成节点数量
  Future<int> getCompletedNodeCount(String chainId);

  /// 获取所有链路的总节点数
  Future<int> getTotalNodeCount();

  /// 获取指定碎片的所属链路列表
  Future<List<Chain>> getChainsContainingFragment(String fragmentId);

  /// 获取指定碎片的节点信息列表
  Future<List<({Chain chain, ChainNode node})>> getFragmentNodes(
      String fragmentId);

  /// 获取进行中的链路（至少有一个节点未学完）
  Future<List<Chain>> getInProgressChains();
}
