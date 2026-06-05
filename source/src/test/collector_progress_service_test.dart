import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/services/collector_progress_service.dart';
import 'package:lianji/domain/models/collector_profile.dart';
import 'package:lianji/domain/models/fragment.dart';
import 'package:lianji/domain/models/platform.dart';

void main() {
  late CollectorProgressService service;

  setUp(() {
    service = CollectorProgressService(store: _MemoryStore());
  });

  Fragment frag({String url = 'https://bilibili.com/video/1'}) {
    return Fragment.create(url: url, title: 't', platform: Platform.bilibili);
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
}

class _MemoryStore implements CollectorProfileStore {
  CollectorProfile _p = const CollectorProfile();

  @override
  Future<CollectorProfile> read() async => _p;

  @override
  Future<void> write(CollectorProfile profile) async {
    _p = profile;
  }
}
