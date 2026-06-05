/// Hive Box 名称常量
class HiveBoxNames {
  HiveBoxNames._();

  static const String fragments = 'fragments';
  static const String chains = 'chains';
  static const String chainNodes = 'chain_nodes';
  static const String studySessions = 'study_sessions';
  static const String collectorProgress = 'collector_progress';
}

/// Hive TypeId（每个模型一个唯一 ID，用于 Adapter）
class HiveTypeIds {
  HiveTypeIds._();

  // 枚举
  static const int platform = 0;
  static const int learnStatus = 1;
  static const int chainColor = 2;

  // 实体
  static const int fragment = 10;
  static const int chain = 11;
  static const int chainNode = 12;
  static const int studySession = 13;
}
