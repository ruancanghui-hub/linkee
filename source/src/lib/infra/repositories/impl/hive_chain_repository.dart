import 'package:hive/hive.dart';
import '../../../domain/models/chain.dart';
import '../../../domain/models/chain_node.dart';
import '../../../domain/models/fragment.dart';
import '../../../domain/repositories/chain_repository.dart';
import '../../storage/hive_constants.dart';

/// ChainRepository 的 Hive 实现
class HiveChainRepository implements ChainRepository {
  Box<dynamic> get _chainBox => Hive.box(HiveBoxNames.chains);
  Box<dynamic> get _nodeBox => Hive.box(HiveBoxNames.chainNodes);
  Box<dynamic> get _fragmentBox => Hive.box(HiveBoxNames.fragments);

  // ============ 裢路 CRUD ============

  @override
  Future<Chain> createChain(Chain chain) async {
    await _chainBox.put(chain.id, chain);
    return chain;
  }

  @override
  Future<Chain?> getChainById(String id) async {
    return _chainBox.get(id) as Chain?;
  }

  @override
  Future<List<Chain>> getAllChains() async {
    final chains = _chainBox.values.cast<Chain>().toList();
    chains.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return chains;
  }

  @override
  Future<Chain> updateChain(Chain chain) async {
    final updated = chain.copyWith(updatedAt: DateTime.now());
    await _chainBox.put(chain.id, updated);
    return updated;
  }

  @override
  Future<void> deleteChain(String id) async {
    // 级联删除所有节点
    final nodes = await getNodesByChainId(id);
    for (final node in nodes) {
      await _nodeBox.delete(node.id);
    }
    await _chainBox.delete(id);
  }

  // ============ 节点 CRUD ============

  @override
  Future<List<ChainNode>> getNodesByChainId(String chainId) async {
    final nodes = _nodeBox.values
        .cast<ChainNode>()
        .where((n) => n.chainId == chainId)
        .toList();
    nodes.sort((a, b) => a.order.compareTo(b.order));
    return nodes;
  }

  @override
  Future<ChainNode> addNode(ChainNode node) async {
    await _nodeBox.put(node.id, node);
    // 更新裢路时间戳
    final chain = await getChainById(node.chainId);
    if (chain != null) {
      await updateChain(chain);
    }
    return node;
  }

  @override
  Future<List<ChainNode>> addNodes(List<ChainNode> nodes) async {
    final map = {for (final n in nodes) n.id: n};
    await _nodeBox.putAll(map);
    if (nodes.isNotEmpty) {
      final chain = await getChainById(nodes.first.chainId);
      if (chain != null) await updateChain(chain);
    }
    return nodes;
  }

  @override
  Future<ChainNode> updateNode(ChainNode node) async {
    await _nodeBox.put(node.id, node);
    return node;
  }

  @override
  Future<void> deleteNode(String nodeId) async {
    await _nodeBox.delete(nodeId);
  }

  @override
  Future<void> deleteNodeAndResort(String chainId, int deletedOrder) async {
    final nodes = await getNodesByChainId(chainId);
    for (final node in nodes) {
      if (node.order > deletedOrder) {
        // order 前移
        final updated = node.copyWith(order: node.order - 1);
        await _nodeBox.put(node.id, updated);
      }
    }
    // 删除被删节点（由调用方保证已删）
  }

  @override
  Future<void> reorderNodes(String chainId, List<String> nodeIds) async {
    for (int i = 0; i < nodeIds.length; i++) {
      final node = _nodeBox.get(nodeIds[i]) as ChainNode?;
      if (node != null && node.order != i + 1) {
        await _nodeBox.put(node.id, node.copyWith(order: i + 1));
      }
    }
    // 更新裢路时间戳
    final chain = await getChainById(chainId);
    if (chain != null) await updateChain(chain);
  }

  // ============ 统计查询 ============

  @override
  Future<int> getNodeCount(String chainId) async {
    final nodes = await getNodesByChainId(chainId);
    return nodes.length;
  }

  @override
  Future<int> getCompletedNodeCount(String chainId) async {
    final nodes = await getNodesByChainId(chainId);
    int count = 0;
    for (final node in nodes) {
      final fragment = _fragmentBox.get(node.fragmentId) as Fragment?;
      if (fragment != null &&
          (fragment.learnStatus.index >= 2)) {
        // learning=1, reviewing=2, mastered=3
        count++;
      }
    }
    return count;
  }

  @override
  Future<int> getTotalNodeCount() async {
    return _nodeBox.values.cast<ChainNode>().length;
  }

  @override
  Future<List<Chain>> getChainsContainingFragment(String fragmentId) async {
    final nodeIds = _nodeBox.values
        .cast<ChainNode>()
        .where((n) => n.fragmentId == fragmentId)
        .map((n) => n.chainId)
        .toSet();
    return nodeIds.map((id) => _chainBox.get(id)).whereType<Chain>().toList();
  }

  @override
  Future<List<({Chain chain, ChainNode node})>> getFragmentNodes(
      String fragmentId) async {
    final nodes = _nodeBox.values
        .cast<ChainNode>()
        .where((n) => n.fragmentId == fragmentId)
        .toList();
    final result = <({Chain chain, ChainNode node})>[];
    for (final node in nodes) {
      final chain = await getChainById(node.chainId);
      if (chain != null) {
        result.add((chain: chain, node: node));
      }
    }
    return result;
  }

  @override
  Future<List<Chain>> getInProgressChains() async {
    final all = await getAllChains();
    final result = <Chain>[];
    for (final chain in all) {
      final total = await getNodeCount(chain.id);
      final completed = await getCompletedNodeCount(chain.id);
      if (completed < total) {
        result.add(chain);
      }
    }
    return result;
  }
}
