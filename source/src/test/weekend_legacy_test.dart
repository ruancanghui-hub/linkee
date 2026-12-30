import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:lianji/domain/models/fragment.dart';
import 'package:lianji/features/weekend/import_service.dart';
import 'package:lianji/features/weekend/store.dart';
import 'package:lianji/infra/repositories/impl/hive_fragment_repository.dart';
import 'package:lianji/infra/storage/adapters/platform_adapter.dart';
import 'package:lianji/infra/storage/adapters/learn_status_adapter.dart';
import 'package:lianji/infra/storage/adapters/fragment_adapter.dart';
import 'package:lianji/infra/storage/hive_constants.dart';

void main() {
  test(
    'legacy Hive import is idempotent, survives restart and keeps notes local',
    () async {
      final dir = await Directory.systemTemp.createTemp('weekend_legacy');
      Hive.init(dir.path);
      addTearDown(() async {
        await Hive.close();
        await dir.delete(recursive: true);
      });
      Hive.registerAdapter(PlatformAdapter());
      Hive.registerAdapter(LearnStatusAdapter());
      Hive.registerAdapter(FragmentAdapter());
      await Hive.openBox<dynamic>(HiveBoxNames.fragments);
      final old = HiveFragmentRepository();
      const url = 'https://www.dianping.com/shop/A1';
      expect(await old.existsByUrl(url), isFalse);
      final f = await old.create(
        Fragment.create(url: url, title: '周末小馆', note: '只给自己看'),
      );
      expect(await old.existsByUrl(url), isTrue);
      final s = await WeekendStore.load();
      final imports = WeekendImports(s);
      expect(await imports.refresh(), 1);
      expect(s.clips.single.note, '只给自己看');
      expect(s.current!.name, '周末小馆');
      await s.decide(s.current!, Destination.weekend);
      imports.dispose();
      await Hive.close();
      await Hive.openBox<dynamic>(HiveBoxNames.fragments);
      final again = await WeekendStore.load();
      final reload = WeekendImports(again);
      expect(await reload.refresh(), 0);
      expect(again.candidates.single.name, '周末小馆');
      expect(again.byUrl(url)!.note, '只给自己看');
      expect((await old.getById(f.id))!.note, '只给自己看');
      expect(await old.existsByUrl('https://example.com/unseen'), isFalse);
      reload.dispose();
    },
  );
}
