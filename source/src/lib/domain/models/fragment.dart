import 'package:uuid/uuid.dart';
import 'platform.dart';
import 'learn_status.dart';

/// 碎片（链接）实体
///
/// 从外部分享存入的单条链接/内容，是链路上的一个「点」。
class Fragment {
  final String id;
  final String url;
  final String title;
  final String? description;
  final String? coverUrl;
  /// 分享带入的本地封面（优先于 [coverUrl] 展示）
  final String? localCoverPath;
  final Platform platform;
  final List<String> tags;
  final String? note;
  final LearnStatus learnStatus;
  final int openCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Fragment({
    required this.id,
    required this.url,
    required this.title,
    this.description,
    this.coverUrl,
    this.localCoverPath,
    required this.platform,
    this.tags = const [],
    this.note,
    this.learnStatus = LearnStatus.unlearned,
    this.openCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  /// 创建新碎片（自动生成 ID 和时间戳）
  factory Fragment.create({
    required String url,
    required String title,
    String? description,
    String? coverUrl,
    String? localCoverPath,
    Platform? platform,
    List<String>? tags,
    String? note,
  }) {
    final now = DateTime.now();
    return Fragment(
      id: const Uuid().v4(),
      url: url,
      title: title,
      description: description,
      coverUrl: coverUrl,
      localCoverPath: localCoverPath,
      platform: platform ?? Platform.fromUrl(url),
      tags: tags ?? [],
      note: note,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// 从 JSON 创建（用于持久化反序列化）
  factory Fragment.fromJson(Map<String, dynamic> json) {
    return Fragment(
      id: json['id'] as String,
      url: json['url'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      coverUrl: json['coverUrl'] as String?,
      localCoverPath: json['localCoverPath'] as String?,
      platform: Platform.values.firstWhere(
        (e) => e.name == json['platform'],
        orElse: () => Platform.web,
      ),
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
      note: json['note'] as String?,
      learnStatus: LearnStatus.values.firstWhere(
        (e) => e.name == json['learnStatus'],
        orElse: () => LearnStatus.unlearned,
      ),
      openCount: json['openCount'] as int? ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  /// 转为 JSON（用于持久化序列化）
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'url': url,
      'title': title,
      'description': description,
      'coverUrl': coverUrl,
      'localCoverPath': localCoverPath,
      'platform': platform.name,
      'tags': tags,
      'note': note,
      'learnStatus': learnStatus.name,
      'openCount': openCount,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// 创建副本（支持不可变更新）
  Fragment copyWith({
    String? id,
    String? url,
    String? title,
    String? description,
    String? coverUrl,
    String? localCoverPath,
    Platform? platform,
    List<String>? tags,
    String? note,
    LearnStatus? learnStatus,
    int? openCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Fragment(
      id: id ?? this.id,
      url: url ?? this.url,
      title: title ?? this.title,
      description: description ?? this.description,
      coverUrl: coverUrl ?? this.coverUrl,
      localCoverPath: localCoverPath ?? this.localCoverPath,
      platform: platform ?? this.platform,
      tags: tags ?? this.tags,
      note: note ?? this.note,
      learnStatus: learnStatus ?? this.learnStatus,
      openCount: openCount ?? this.openCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Fragment &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Fragment(id: $id, title: $title, platform: $platform)';
}
