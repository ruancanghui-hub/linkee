import 'package:flutter/widgets.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../app/app_module.dart';
import '../app/app_widget.dart';
import '../infra/storage/hive_init.dart' show initHive, ensureDefaultChainAfterBootstrap;
import '../shared/utils/sp_utils.dart';
import '../domain/repositories/fragment_repository.dart';
import '../domain/repositories/chain_repository.dart';
import '../domain/repositories/study_session_repository.dart';
import '../infra/repositories/impl/hive_fragment_repository.dart';
import '../infra/repositories/impl/hive_chain_repository.dart';
import '../infra/repositories/impl/hive_study_session_repository.dart';

Future<void> appBootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SpUtils.getInstance();
  await initHive();

  // 在 GetX 中注册 Repository（确保所有页面都能用 Get.find() 获取）
  _registerRepositories();
  await ensureAppDataReady();

  runApp(ModularApp(module: AppModule(), child: const AppWidget()));
}

/// 注册所有 Repository 到 GetX
void _registerRepositories() {
  // 避免重复注册
  if (Get.isRegistered<FragmentRepository>()) return;

  final fragmentRepo = HiveFragmentRepository();
  final chainRepo = HiveChainRepository();
  final sessionRepo = HiveStudySessionRepository();

  Get.put<FragmentRepository>(fragmentRepo, permanent: true);
  Get.put<ChainRepository>(chainRepo, permanent: true);
  Get.put<StudySessionRepository>(sessionRepo, permanent: true);
}

/// Hive 与 GetX 就绪后确保默认裢路。
Future<void> ensureAppDataReady() async {
  await ensureDefaultChainAfterBootstrap();
}
