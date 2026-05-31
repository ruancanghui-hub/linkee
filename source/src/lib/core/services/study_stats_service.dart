import 'package:get/get.dart';

import '../../domain/models/chain.dart';
import '../../domain/models/fragment.dart';
import '../../domain/models/learn_status.dart';
import '../../domain/models/study_session.dart';
import '../../domain/repositories/chain_repository.dart';
import '../../domain/repositories/fragment_repository.dart';
import '../../domain/repositories/study_session_repository.dart';

/// 进行中链路摘要（学习 Tab 大卡）
class InProgressChainSummary {
  const InProgressChainSummary({
    required this.chainId,
    required this.title,
    required this.subtitle,
    required this.nodeCount,
    required this.learnedCount,
    required this.nextTitle,
    required this.nextNodeId,
    required this.accentColor,
  });

  final String chainId;
  final String title;
  final String subtitle;
  final int nodeCount;
  final int learnedCount;
  final String nextTitle;
  final String? nextNodeId;
  final int accentColor;

  double get progress => nodeCount > 0 ? learnedCount / nodeCount : 0;
}

/// 待续节点
class PendingNodeSummary {
  const PendingNodeSummary({
    required this.chainId,
    required this.nodeId,
    required this.fragmentId,
    required this.label,
    required this.title,
    required this.order,
  });

  final String chainId;
  final String nodeId;
  final String fragmentId;
  final String label;
  final String title;
  final int order;
}

/// 时间线条目
class StudyTimelineEntry {
  const StudyTimelineEntry({
    required this.sessionId,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.createdAt,
  });

  final String sessionId;
  final String title;
  final String subtitle;
  final LearnStatus status;
  final DateTime createdAt;
}

/// 学习 / 我的 Tab 共享统计
class StudyDashboardStats {
  const StudyDashboardStats({
    this.inProgressChain,
    this.pendingNodes = const [],
    this.totalFragments = 0,
    this.sessionCount = 0,
    this.masteredCount = 0,
    this.inProgressChainCount = 0,
    this.streakDays = 0,
    this.totalStudyMinutes = 0,
    this.masteryRate = 0,
    this.timeline = const [],
    this.last7DaySessionCounts = const [0, 0, 0, 0, 0, 0, 0],
    this.last7DayHasSession = const [false, false, false, false, false, false, false],
    this.statusDistribution = const {},
  });

  final InProgressChainSummary? inProgressChain;
  final List<PendingNodeSummary> pendingNodes;
  final int totalFragments;
  final int sessionCount;
  final int masteredCount;
  final int inProgressChainCount;
  final int streakDays;
  final int totalStudyMinutes;
  final double masteryRate;
  final List<StudyTimelineEntry> timeline;
  final List<int> last7DaySessionCounts;
  final List<bool> last7DayHasSession;
  final Map<LearnStatus, int> statusDistribution;
}

/// 聚合 Fragment / Chain / Session 统计
class StudyStatsService {
  StudyStatsService({
    FragmentRepository? fragmentRepo,
    ChainRepository? chainRepo,
    StudySessionRepository? sessionRepo,
  })  : _fragments = fragmentRepo ?? Get.find<FragmentRepository>(),
        _chains = chainRepo ?? Get.find<ChainRepository>(),
        _sessions = sessionRepo ?? Get.find<StudySessionRepository>();

  final FragmentRepository _fragments;
  final ChainRepository _chains;
  final StudySessionRepository _sessions;

  static const _accentColors = [
    0xFF9D70EE,
    0xFF619CE8,
    0xFF71C76D,
    0xFFFF9745,
    0xFFF56AA2,
  ];

  Future<StudyDashboardStats> loadDashboard() async {
    final allFragments = await _fragments.getAll();
    final allSessions = await _sessions.getAll();
    final inProgress = await _chains.getInProgressChains();

    InProgressChainSummary? featured;
    final pending = <PendingNodeSummary>[];

    if (inProgress.isNotEmpty) {
      final chain = inProgress.first;
      featured = await _buildInProgressSummary(chain, 0);
      pending.addAll(await _pendingNodesForChain(chain));
    }

    final mastered = allFragments.where((f) => f.learnStatus == LearnStatus.mastered).length;
    final masteryRate = allFragments.isEmpty ? 0.0 : mastered / allFragments.length;

    final statusDistribution = <LearnStatus, int>{};
    for (final s in LearnStatus.values) {
      statusDistribution[s] = allFragments.where((f) => f.learnStatus == s).length;
    }

    final timeline = await _buildTimeline(allSessions, allFragments);
    final last7Counts = _last7DaySessionCounts(allSessions);
    final last7Flags = last7Counts.map((c) => c > 0).toList();

    return StudyDashboardStats(
      inProgressChain: featured,
      pendingNodes: pending,
      totalFragments: allFragments.length,
      sessionCount: allSessions.length,
      masteredCount: mastered,
      inProgressChainCount: inProgress.length,
      streakDays: _computeStreak(allSessions),
      totalStudyMinutes: _totalMinutes(allSessions),
      masteryRate: masteryRate,
      timeline: timeline,
      last7DaySessionCounts: last7Counts,
      last7DayHasSession: last7Flags,
      statusDistribution: statusDistribution,
    );
  }

  Future<InProgressChainSummary?> inProgressForChain(String chainId) async {
    final chain = await _chains.getChainById(chainId);
    if (chain == null) return null;
    return _buildInProgressSummary(chain, chainId.hashCode);
  }

  Future<InProgressChainSummary> _buildInProgressSummary(Chain chain, int colorSeed) async {
    final nodes = await _chains.getNodesByChainId(chain.id);
    final total = nodes.length;
    final learned = await _chains.getCompletedNodeCount(chain.id);

    String nextTitle = '暂无待学节点';
    String? nextNodeId;
    for (final node in nodes) {
      final frag = await _fragments.getById(node.fragmentId);
      if (frag != null && frag.learnStatus.index < 2) {
        nextTitle = '第 ${node.order} 节 · ${frag.title}';
        nextNodeId = node.id;
        break;
      }
    }

    return InProgressChainSummary(
      chainId: chain.id,
      title: chain.title,
      subtitle: chain.description ?? '继续你的学习路线',
      nodeCount: total,
      learnedCount: learned,
      nextTitle: nextTitle,
      nextNodeId: nextNodeId,
      accentColor: _accentColors[colorSeed.abs() % _accentColors.length],
    );
  }

  Future<List<PendingNodeSummary>> _pendingNodesForChain(Chain chain) async {
    final nodes = await _chains.getNodesByChainId(chain.id);
    final result = <PendingNodeSummary>[];
    for (final node in nodes) {
      final frag = await _fragments.getById(node.fragmentId);
      if (frag == null || frag.learnStatus.index >= 2) continue;
      result.add(
        PendingNodeSummary(
          chainId: chain.id,
          nodeId: node.id,
          fragmentId: frag.id,
          label: '第 ${node.order} 节',
          title: frag.title,
          order: node.order,
        ),
      );
      if (result.length >= 6) break;
    }
    return result;
  }

  Future<List<StudyTimelineEntry>> _buildTimeline(
    List<StudySession> sessions,
    List<Fragment> fragments,
  ) async {
    final fragMap = {for (final f in fragments) f.id: f};
    final sorted = List<StudySession>.from(sessions)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return sorted.take(20).map((s) {
      final frag = fragMap[s.fragmentId];
      final title = frag?.title ?? '学习记录';
      final status = frag?.learnStatus ?? LearnStatus.learning;
      final note = s.note?.trim();
      return StudyTimelineEntry(
        sessionId: s.id,
        title: title,
        subtitle: note != null && note.isNotEmpty ? note : status.displayName,
        status: status,
        createdAt: s.createdAt,
      );
    }).toList();
  }

  int _computeStreak(List<StudySession> sessions) {
    if (sessions.isEmpty) return 0;
    final days = sessions
        .map((s) => DateTime(s.createdAt.year, s.createdAt.month, s.createdAt.day))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    var streak = 0;
    var cursor = DateTime.now();
    final today = DateTime(cursor.year, cursor.month, cursor.day);

    if (!days.contains(today)) {
      final yesterday = today.subtract(const Duration(days: 1));
      if (!days.contains(yesterday)) return 0;
      cursor = yesterday;
    } else {
      cursor = today;
    }

    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int _totalMinutes(List<StudySession> sessions) {
    final seconds = sessions.fold<int>(0, (sum, s) => sum + (s.duration ?? 0));
    return (seconds / 60).round();
  }

  List<int> _last7DaySessionCounts(List<StudySession> sessions) {
    final now = DateTime.now();
    final counts = List<int>.filled(7, 0);
    for (final s in sessions) {
      final day = DateTime(s.createdAt.year, s.createdAt.month, s.createdAt.day);
      for (var i = 0; i < 7; i++) {
        final target = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
        if (day == target) {
          counts[i]++;
          break;
        }
      }
    }
    return counts;
  }
}
