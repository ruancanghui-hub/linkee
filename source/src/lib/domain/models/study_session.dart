import 'package:uuid/uuid.dart';

/// 学习记录实体
///
/// 记录用户每次学习的行为，包括心得、时长等。
/// 支持两种模式：
/// - 碎片独立学习（chainId=null, nodeId=null）
/// - 裢路内学习（chainId=xxx, nodeId=xxx）
class StudySession {
  final String id;
  final String? chainId;
  final String fragmentId;
  final String? nodeId;
  final String? note;
  final int? duration; // 学习时长（秒）
  final DateTime createdAt;

  const StudySession({
    required this.id,
    this.chainId,
    required this.fragmentId,
    this.nodeId,
    this.note,
    this.duration,
    required this.createdAt,
  });

  /// 创建新学习记录
  factory StudySession.create({
    String? chainId,
    required String fragmentId,
    String? nodeId,
    String? note,
    int? duration,
  }) {
    return StudySession(
      id: const Uuid().v4(),
      chainId: chainId,
      fragmentId: fragmentId,
      nodeId: nodeId,
      note: note,
      duration: duration,
      createdAt: DateTime.now(),
    );
  }

  /// 从 JSON 创建（用于持久化反序列化）
  factory StudySession.fromJson(Map<String, dynamic> json) {
    return StudySession(
      id: json['id'] as String,
      chainId: json['chainId'] as String?,
      fragmentId: json['fragmentId'] as String,
      nodeId: json['nodeId'] as String?,
      note: json['note'] as String?,
      duration: json['duration'] as int?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  /// 转为 JSON（用于持久化序列化）
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chainId': chainId,
      'fragmentId': fragmentId,
      'nodeId': nodeId,
      'note': note,
      'duration': duration,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// 创建副本（支持不可变更新）
  StudySession copyWith({
    String? id,
    String? chainId,
    String? fragmentId,
    String? nodeId,
    String? note,
    int? duration,
    DateTime? createdAt,
  }) {
    return StudySession(
      id: id ?? this.id,
      chainId: chainId ?? this.chainId,
      fragmentId: fragmentId ?? this.fragmentId,
      nodeId: nodeId ?? this.nodeId,
      note: note ?? this.note,
      duration: duration ?? this.duration,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// 是否为裢路内学习
  bool get isChainLearning => chainId != null && nodeId != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudySession &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'StudySession(id: $id, fragmentId: $fragmentId, chainId: $chainId, nodeId: $nodeId)';
}
