import '../models/study_session.dart';

/// 学习记录仓储层接口
abstract class StudySessionRepository {
  /// 创建学习记录
  Future<StudySession> create(StudySession session);

  /// 获取碎片的所有学习记录（按时间倒序）
  Future<List<StudySession>> getByFragmentId(String fragmentId);

  /// 获取链路的所有学习记录
  Future<List<StudySession>> getByChainId(String chainId);

  /// 获取链路的学习记录（按时间倒序）
  Future<List<StudySession>> getByChainIdOrdered(String chainId);

  /// 获取指定节点的学习记录
  Future<List<StudySession>> getByNodeId(String nodeId);

  /// 获取所有学习记录（全局，按时间倒序）
  Future<List<StudySession>> getAll();

  /// 获取碎片的最近一次学习记录
  Future<StudySession?> getLatestByFragmentId(String fragmentId);

  /// 获取碎片的总学习次数
  Future<int> getCountByFragmentId(String fragmentId);

  /// 获取链路的总学习次数
  Future<int> getCountByChainId(String chainId);

  /// 删除学习记录
  Future<void> delete(String id);

  /// 删除碎片的所有学习记录
  Future<void> deleteByFragmentId(String fragmentId);
}
