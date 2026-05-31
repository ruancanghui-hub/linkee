import 'package:uuid/uuid.dart';

/// 裢路节点实体
///
/// 表示一条裢路上的一个节点，关联一个碎片。
/// 唯一性约束：(chainId, order) 组合唯一。
class ChainNode {
  final String id;
  final String chainId;
  final String fragmentId;
  final int order;
  final String? nodeNote; // 节点间过渡说明

  const ChainNode({
    required this.id,
    required this.chainId,
    required this.fragmentId,
    required this.order,
    this.nodeNote,
  });

  /// 创建新节点（自动生成 ID）
  factory ChainNode.create({
    required String chainId,
    required String fragmentId,
    required int order,
    String? nodeNote,
  }) {
    return ChainNode(
      id: const Uuid().v4(),
      chainId: chainId,
      fragmentId: fragmentId,
      order: order,
      nodeNote: nodeNote,
    );
  }

  /// 从 JSON 创建（用于持久化反序列化）
  factory ChainNode.fromJson(Map<String, dynamic> json) {
    return ChainNode(
      id: json['id'] as String,
      chainId: json['chainId'] as String,
      fragmentId: json['fragmentId'] as String,
      order: json['order'] as int,
      nodeNote: json['nodeNote'] as String?,
    );
  }

  /// 转为 JSON（用于持久化序列化）
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chainId': chainId,
      'fragmentId': fragmentId,
      'order': order,
      'nodeNote': nodeNote,
    };
  }

  /// 创建副本（支持不可变更新）
  ChainNode copyWith({
    String? id,
    String? chainId,
    String? fragmentId,
    int? order,
    String? nodeNote,
  }) {
    return ChainNode(
      id: id ?? this.id,
      chainId: chainId ?? this.chainId,
      fragmentId: fragmentId ?? this.fragmentId,
      order: order ?? this.order,
      nodeNote: nodeNote ?? this.nodeNote,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChainNode &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'ChainNode(id: $id, chainId: $chainId, fragmentId: $fragmentId, order: $order)';
}
