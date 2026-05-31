import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/services/study_stats_service.dart';
import 'package:lianji/domain/models/chain.dart';
import 'package:lianji/domain/models/chain_node.dart';
import 'package:lianji/domain/models/fragment.dart';
import 'package:lianji/domain/models/learn_status.dart';
import 'package:lianji/domain/models/platform.dart';
import 'package:lianji/domain/models/study_session.dart';
import 'package:lianji/domain/repositories/chain_repository.dart';
import 'package:lianji/domain/repositories/fragment_repository.dart';
import 'package:lianji/domain/repositories/study_session_repository.dart';

void main() {
  group('StudyStatsService', () {
    late _FakeFragmentRepo fragments;
    late _FakeChainRepo chains;
    late _FakeSessionRepo sessions;
    late StudyStatsService service;

    setUp(() {
      fragments = _FakeFragmentRepo();
      chains = _FakeChainRepo();
      sessions = _FakeSessionRepo();
      service = StudyStatsService(
        fragmentRepo: fragments,
        chainRepo: chains,
        sessionRepo: sessions,
      );
    });

    test('loadDashboard aggregates KPI and streak', () async {
      final f1 = _frag('f1', LearnStatus.mastered);
      final f2 = _frag('f2', LearnStatus.learning);
      fragments.all = [f1, f2];

      final chain = Chain(
        id: 'c1',
        title: 'Test Chain',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      chains.chains = [chain];
      chains.inProgress = [chain];
      chains.nodes = [
        ChainNode(id: 'n1', chainId: 'c1', fragmentId: 'f1', order: 1),
        ChainNode(id: 'n2', chainId: 'c1', fragmentId: 'f2', order: 2),
      ];
      chains.completedCount = 1;

      final today = DateTime.now();
      sessions.all = [
        StudySession(
          id: 's1',
          fragmentId: 'f1',
          createdAt: today,
        ),
      ];

      final dash = await service.loadDashboard();

      expect(dash.totalFragments, 2);
      expect(dash.sessionCount, 1);
      expect(dash.masteredCount, 1);
      expect(dash.inProgressChainCount, 1);
      expect(dash.streakDays, 1);
      expect(dash.inProgressChain?.chainId, 'c1');
      expect(dash.pendingNodes.length, 1);
      expect(dash.pendingNodes.first.nodeId, 'n2');
    });
  });
}

Fragment _frag(String id, LearnStatus status) {
  return Fragment(
    id: id,
    title: 'Title $id',
    url: 'https://example.com/$id',
    platform: Platform.other,
    learnStatus: status,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
}

class _FakeFragmentRepo implements FragmentRepository {
  List<Fragment> all = [];

  @override
  Future<Fragment> create(Fragment fragment) async => fragment;

  @override
  Future<void> delete(String id) async {}

  @override
  Future<bool> existsByUrl(String url) async => false;

  @override
  Future<Fragment?> findByUrl(String url) async => null;

  @override
  Future<List<Fragment>> getAll() async => all;

  @override
  Future<Fragment?> getById(String id) async {
    for (final f in all) {
      if (f.id == id) return f;
    }
    return null;
  }

  @override
  Future<List<Fragment>> getByIds(List<String> ids) async =>
      all.where((f) => ids.contains(f.id)).toList();

  @override
  Future<List<Fragment>> getByLearnStatus(LearnStatus status) async =>
      all.where((f) => f.learnStatus == status).toList();

  @override
  Future<List<Fragment>> getByPlatform(Platform platform) async => all;

  @override
  Future<List<Fragment>> getUnchained() async => all;

  @override
  Future<List<Fragment>> search(String keyword) async => all;

  @override
  Future<Fragment> update(Fragment fragment) async => fragment;
}

class _FakeChainRepo implements ChainRepository {
  List<Chain> chains = [];
  List<Chain> inProgress = [];
  List<ChainNode> nodes = [];
  int completedCount = 0;

  @override
  Future<ChainNode> addNode(ChainNode node) async => node;

  @override
  Future<Chain> createChain(Chain chain) async => chain;

  @override
  Future<void> deleteChain(String id) async {}

  @override
  Future<void> deleteNode(String nodeId) async {}

  @override
  Future<List<Chain>> getAllChains() async => chains;

  @override
  Future<List<ChainNode>> addNodes(List<ChainNode> nodes) async => nodes;

  @override
  Future<void> deleteNodeAndResort(String chainId, int deletedOrder) async {}

  @override
  Future<void> reorderNodes(String chainId, List<String> nodeIds) async {}

  @override
  Future<int> getNodeCount(String chainId) async => nodes.length;

  @override
  Future<int> getTotalNodeCount() async => nodes.length;

  @override
  Future<List<Chain>> getChainsContainingFragment(String fragmentId) async => [];

  @override
  Future<Chain?> getChainById(String id) async {
    for (final c in chains) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  Future<int> getCompletedNodeCount(String chainId) async => completedCount;

  @override
  Future<List<({Chain chain, ChainNode node})>> getFragmentNodes(String fragmentId) async => [];

  @override
  Future<List<Chain>> getInProgressChains() async => inProgress;

  @override
  Future<List<ChainNode>> getNodesByChainId(String chainId) async => nodes;

  @override
  Future<Chain> updateChain(Chain chain) async => chain;

  @override
  Future<ChainNode> updateNode(ChainNode node) async => node;
}

class _FakeSessionRepo implements StudySessionRepository {
  List<StudySession> all = [];

  @override
  Future<StudySession> create(StudySession session) async {
    all.add(session);
    return session;
  }

  @override
  Future<void> delete(String id) async {}

  @override
  Future<void> deleteByFragmentId(String fragmentId) async {
    all.removeWhere((s) => s.fragmentId == fragmentId);
  }

  @override
  Future<List<StudySession>> getByChainIdOrdered(String chainId) async => all;

  @override
  Future<List<StudySession>> getByNodeId(String nodeId) async => all;

  @override
  Future<StudySession?> getLatestByFragmentId(String fragmentId) async => null;

  @override
  Future<int> getCountByFragmentId(String fragmentId) async =>
      all.where((s) => s.fragmentId == fragmentId).length;

  @override
  Future<List<StudySession>> getAll() async => all;

  @override
  Future<List<StudySession>> getByChainId(String chainId) async => all;

  @override
  Future<List<StudySession>> getByFragmentId(String fragmentId) async =>
      all.where((s) => s.fragmentId == fragmentId).toList();

  @override
  Future<int> getCountByChainId(String chainId) async => all.length;
}