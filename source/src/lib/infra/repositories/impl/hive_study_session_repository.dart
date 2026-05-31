import 'package:hive/hive.dart';
import '../../../domain/models/study_session.dart';
import '../../../domain/repositories/study_session_repository.dart';
import '../../storage/hive_constants.dart';

/// StudySessionRepository 的 Hive 实现
class HiveStudySessionRepository implements StudySessionRepository {
  Box<dynamic> get _box => Hive.box(HiveBoxNames.studySessions);

  @override
  Future<StudySession> create(StudySession session) async {
    await _box.put(session.id, session);
    return session;
  }

  @override
  Future<List<StudySession>> getByFragmentId(String fragmentId) async {
    final sessions = _box.values
        .cast<StudySession>()
        .where((s) => s.fragmentId == fragmentId)
        .toList();
    sessions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sessions;
  }

  @override
  Future<List<StudySession>> getByChainId(String chainId) async {
    return getByChainIdOrdered(chainId);
  }

  @override
  Future<List<StudySession>> getByChainIdOrdered(String chainId) async {
    final sessions = _box.values
        .cast<StudySession>()
        .where((s) => s.chainId == chainId)
        .toList();
    sessions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sessions;
  }

  @override
  Future<List<StudySession>> getByNodeId(String nodeId) async {
    final sessions = _box.values
        .cast<StudySession>()
        .where((s) => s.nodeId == nodeId)
        .toList();
    sessions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sessions;
  }

  @override
  Future<List<StudySession>> getAll() async {
    final sessions = _box.values.cast<StudySession>().toList();
    sessions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sessions;
  }

  @override
  Future<StudySession?> getLatestByFragmentId(String fragmentId) async {
    final sessions = await getByFragmentId(fragmentId);
    return sessions.isNotEmpty ? sessions.first : null;
  }

  @override
  Future<int> getCountByFragmentId(String fragmentId) async {
    return _box.values
        .cast<StudySession>()
        .where((s) => s.fragmentId == fragmentId)
        .length;
  }

  @override
  Future<int> getCountByChainId(String chainId) async {
    return _box.values
        .cast<StudySession>()
        .where((s) => s.chainId == chainId)
        .length;
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  @override
  Future<void> deleteByFragmentId(String fragmentId) async {
    final keys = _box.values
        .cast<StudySession>()
        .where((s) => s.fragmentId == fragmentId)
        .map((s) => s.id)
        .toList();
    for (final key in keys) {
      await _box.delete(key);
    }
  }
}
