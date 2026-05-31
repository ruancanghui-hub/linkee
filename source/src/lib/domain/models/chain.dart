import 'package:uuid/uuid.dart';
import 'chain_color.dart';

/// 裢路实体
///
/// 用户手动排序、串联多条碎片 + 路线说明，是「点」连成的「线」。
class Chain {
  final String id;
  final String title;
  final String? description;
  final ChainColor coverColor;
  final bool isPublic;
  final String? shareToken;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Chain({
    required this.id,
    required this.title,
    this.description,
    this.coverColor = ChainColor.pink,
    this.isPublic = false,
    this.shareToken,
    required this.createdAt,
    required this.updatedAt,
  });

  /// 创建新裢路（自动生成 ID 和时间戳）
  factory Chain.create({
    required String title,
    String? description,
    ChainColor? coverColor,
    bool isPublic = false,
  }) {
    final now = DateTime.now();
    return Chain(
      id: const Uuid().v4(),
      title: title,
      description: description,
      coverColor: coverColor ?? ChainColor.pink,
      isPublic: isPublic,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// 从 JSON 创建（用于持久化反序列化）
  factory Chain.fromJson(Map<String, dynamic> json) {
    return Chain(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      coverColor: ChainColor.values.firstWhere(
        (e) => e.name == json['coverColor'],
        orElse: () => ChainColor.pink,
      ),
      isPublic: json['isPublic'] as bool? ?? false,
      shareToken: json['shareToken'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  /// 转为 JSON（用于持久化序列化）
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'coverColor': coverColor.name,
      'isPublic': isPublic,
      'shareToken': shareToken,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// 创建副本（支持不可变更新）
  Chain copyWith({
    String? id,
    String? title,
    String? description,
    ChainColor? coverColor,
    bool? isPublic,
    String? shareToken,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Chain(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      coverColor: coverColor ?? this.coverColor,
      isPublic: isPublic ?? this.isPublic,
      shareToken: shareToken ?? this.shareToken,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Chain && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Chain(id: $id, title: $title)';
}
