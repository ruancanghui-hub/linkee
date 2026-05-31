import 'package:get/get.dart';

import '../../domain/models/fragment.dart';
import '../../domain/models/learn_status.dart';
import '../../domain/models/study_session.dart';
import '../../domain/repositories/fragment_repository.dart';
import '../../domain/repositories/study_session_repository.dart';
import 'incoming_share_coordinator.dart';

/// 碎片学习状态与学习记录写入（链路学习 / 详情 / 心得 Sheet 共用）
class FragmentLearnService {
  FragmentLearnService({
    FragmentRepository? fragmentRepo,
    StudySessionRepository? sessionRepo,
  })  : _fragments = fragmentRepo ?? Get.find<FragmentRepository>(),
        _sessions = sessionRepo ?? Get.find<StudySessionRepository>();

  final FragmentRepository _fragments;
  final StudySessionRepository _sessions;

  Future<Fragment> updateLearnStatus(Fragment fragment, LearnStatus status) async {
    final updated = fragment.copyWith(learnStatus: status);
    final saved = await _fragments.update(updated);
    IncomingShareCoordinator.instance.notifyRefreshed();
    return saved;
  }

  Future<StudySession> recordSession({
    required Fragment fragment,
    String? chainId,
    String? nodeId,
    String? note,
    int? durationSeconds,
    bool markMastered = false,
  }) async {
    Fragment current = fragment;
    if (markMastered) {
      current = await updateLearnStatus(fragment, LearnStatus.mastered);
    }

    final session = await _sessions.create(
      StudySession.create(
        chainId: chainId,
        fragmentId: current.id,
        nodeId: nodeId,
        note: note,
        duration: durationSeconds,
      ),
    );
    IncomingShareCoordinator.instance.notifyRefreshed();
    return session;
  }
}
