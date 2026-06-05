import 'package:hive_flutter/hive_flutter.dart';
import 'hive_constants.dart';
import 'adapters/platform_adapter.dart';
import 'adapters/learn_status_adapter.dart';
import 'adapters/chain_color_adapter.dart';
import 'adapters/fragment_adapter.dart';
import 'adapters/chain_adapter.dart';
import 'adapters/chain_node_adapter.dart';
import 'adapters/study_session_adapter.dart';
import 'demo_seed.dart';
import '../../core/services/default_chain_service.dart';
import 'package:get/get.dart';
import '../../domain/repositories/chain_repository.dart';
import '../../infra/repositories/impl/hive_chain_repository.dart';

/// Hive 初始化
///
/// 在 main() 中 App 启动前调用一次。
Future<void> initHive() async {
  await Hive.initFlutter();

  // 注册 adapters（顺序：枚举先，实体后）
  Hive.registerAdapter(PlatformAdapter());
  Hive.registerAdapter(LearnStatusAdapter());
  Hive.registerAdapter(ChainColorAdapter());
  Hive.registerAdapter(FragmentAdapter());
  Hive.registerAdapter(ChainAdapter());
  Hive.registerAdapter(ChainNodeAdapter());
  Hive.registerAdapter(StudySessionAdapter());

  // 打开 Box
  await Hive.openBox<dynamic>(HiveBoxNames.fragments);
  await Hive.openBox<dynamic>(HiveBoxNames.chains);
  await Hive.openBox<dynamic>(HiveBoxNames.chainNodes);
  await Hive.openBox<dynamic>(HiveBoxNames.studySessions);
  await Hive.openBox<dynamic>(HiveBoxNames.collectorProgress);

  await seedDemoFragmentsIfEmpty();
}

/// 在 Repository 注册后调用，确保默认链路存在。
Future<void> ensureDefaultChainAfterBootstrap() async {
  if (!Get.isRegistered<ChainRepository>()) {
    Get.put<ChainRepository>(HiveChainRepository(), permanent: true);
  }
  await DefaultChainService().ensureDefaultChain();
}
