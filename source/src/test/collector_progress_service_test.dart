import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/services/collector_badge_registry.dart';
import 'package:lianji/core/services/collector_progress_service.dart';
import 'package:lianji/domain/models/collector_profile.dart';
import 'package:lianji/domain/models/fragment.dart';
import 'package:lianji/domain/models/fragment_save_context.dart';
import 'package:lianji/domain/models/platform.dart';

void main() {
  late CollectorProgressService service;

  setUp(() {
    service = CollectorProgressService(store: _MemoryStore());
  });

  Fragment frag({
    String url = 'https://bilibili.com/video/1',
    Platform platform = Platform.bilibili,
    List<String> tags = const [],
    String? localCoverPath,
  }) {
    return Fragment.create(
      url: url,
      title: 't',
      platform: platform,
      tags: tags,
      localCoverPath: localCoverPath,
    );
  }

  test('levelFromXp thresholds', () {
    expect(service.levelFromXp(0), 1);
    expect(service.levelFromXp(30), 2);
    expect(service.levelFromXp(29), 1);
    expect(service.titleForLevel(4), '收藏能手');
  });

  test('onFragmentSaved grants base xp and increments count', () async {
    final r = await service.onFragmentSaved(frag(), isNew: true);
    expect(r.xpGained, greaterThanOrEqualTo(10));
    expect(r.totalSavedCount, 1);
    final p = await service.load();
    expect(p.totalSavedCount, 1);
  });

  test('duplicate url after delete does not grant xp', () async {
    await service.onFragmentSaved(frag(), isNew: true);
    final r2 = await service.onFragmentSaved(frag(), isNew: true);
    expect(r2.xpGained, 0);
    expect(r2.totalSavedCount, 1);
  });

  test('isNew false grants nothing', () async {
    final r = await service.onFragmentSaved(frag(), isNew: false);
    expect(r.xpGained, 0);
  });

  test('collection streak increments on consecutive days', () async {
    service.debugSetToday('2026-06-01');
    await service.onFragmentSaved(frag(), isNew: true);
    service.debugSetToday('2026-06-02');
    final r = await service.onFragmentSaved(
      frag(url: 'https://bilibili.com/video/2'),
      isNew: true,
    );
    expect(r.collectionStreakDays, 2);
    expect(r.streakIncreased, isTrue);
  });

  test('first platform grants bonus xp', () async {
    final r = await service.onFragmentSaved(frag(), isNew: true);
    expect(r.xpGained, greaterThanOrEqualTo(25));
  });

  test('daily quest completes on first save', () async {
    service.debugSetToday('2026-06-10');
    final r = await service.onFragmentSaved(frag(), isNew: true);
    expect(r.completedQuestIds, contains('daily_save_1'));
    final p = await service.load();
    expect(p.dailyQuests.length, 3);
    expect(p.todaySaveCount, 1);
  });

  test('badge_day_3 unlocks on third save same day', () async {
    service.debugSetToday('2026-06-15');
    await service.onFragmentSaved(
      frag(url: 'https://bilibili.com/v/1'),
      isNew: true,
    );
    await service.onFragmentSaved(
      frag(url: 'https://bilibili.com/v/2'),
      isNew: true,
    );
    final r = await service.onFragmentSaved(
      frag(url: 'https://bilibili.com/v/3'),
      isNew: true,
    );
    expect(r.newBadgeIds, contains('badge_day_3'));
    final p = await service.load();
    expect(p.maxDaySaveCount, 3);
  });

  test('hidden hoarder unlocks when mastered is zero and count high', () async {
    final store = _MemoryStore();
    store.seed(const CollectorProfile(totalSavedCount: 49));
    final svc = CollectorProgressService(store: store);
    svc.debugSetToday('2026-06-20');
    final r = await svc.onFragmentSaved(
      frag(url: 'https://bilibili.com/hoard'),
      isNew: true,
      ctx: const FragmentSaveContext(masteredFragmentCount: 0),
    );
    expect(r.newBadgeIds, contains('badge_hidden_hoarder'));
  });

  test('nearUnlockBadges returns closest non-hidden badges', () async {
    service.debugSetToday('2026-06-11');
    await service.onFragmentSaved(frag(), isNew: true);
    final p = await service.load();
    final near = service.nearUnlockBadges(p);
    expect(near, isNotEmpty);
    expect(near.every((b) => !b.hidden), isTrue);
    expect(near.length, lessThanOrEqualTo(3));
  });

  test('v1 badge_first still unlocks on first save', () async {
    final r = await service.onFragmentSaved(frag(), isNew: true);
    expect(r.newBadgeIds, contains('badge_first'));
  });

  test('image save count increments with share image context', () async {
    await service.onFragmentSaved(
      frag(localCoverPath: '/tmp/cover.jpg'),
      isNew: true,
      ctx: const FragmentSaveContext(hasShareImage: true),
    );
    final p = await service.load();
    expect(p.imageSaveCount, 1);
  });

  test('tag keys merge from fragment tags', () async {
    await service.onFragmentSaved(
      frag(tags: ['flutter', 'dart']),
      isNew: true,
    );
    final p = await service.load();
    expect(p.usedTagKeys, containsAll(['flutter', 'dart']));
  });
}

class _MemoryStore implements CollectorProfileStore {
  CollectorProfile _p = const CollectorProfile();

  void seed(CollectorProfile p) => _p = p;

  @override
  Future<CollectorProfile> read() async => _p;

  @override
  Future<void> write(CollectorProfile profile) async {
    _p = profile;
  }
}
