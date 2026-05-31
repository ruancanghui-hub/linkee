/// 学习状态枚举
/// 用于追踪用户对单个碎片的学习进度
enum LearnStatus {
  /// 未学习
  unlearned,
  /// 初学
  learning,
  /// 复盘
  reviewing,
  /// 已掌握
  mastered;

  /// 显示名称
  String get displayName {
    switch (this) {
      case LearnStatus.unlearned:
        return '未学';
      case LearnStatus.learning:
        return '初学';
      case LearnStatus.reviewing:
        return '复盘';
      case LearnStatus.mastered:
        return '已掌握';
    }
  }

  /// 颜色 token（对应 Design-Brief）
  // ignore: constant_identifier_names
  String get colorToken {
    switch (this) {
      case LearnStatus.unlearned:
        return 'textSecondary';
      case LearnStatus.learning:
        return 'brandBlue';
      case LearnStatus.reviewing:
        return 'warning';
      case LearnStatus.mastered:
        return 'success';
    }
  }
}
