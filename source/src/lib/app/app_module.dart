import 'package:flutter/widgets.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../core/services/app_service.dart';
import '../domain/repositories/fragment_repository.dart';
import '../domain/repositories/chain_repository.dart';
import '../domain/repositories/study_session_repository.dart';
import '../infra/repositories/impl/hive_fragment_repository.dart';
import '../infra/repositories/impl/hive_chain_repository.dart';
import '../infra/repositories/impl/hive_study_session_repository.dart';
import '../modules/main/main_module.dart';
import '../modules/not_found/not_found_module.dart';
import '../modules/share/share_module.dart';
import '../modules/splash/splash_module.dart';
import '../modules/fragment/fragment_module.dart';
import '../modules/chain/chain_module.dart';
import '../shared/constants/my_constants.dart';
import '../shared/utils/sp_utils.dart';
import 'routes/app_routes.dart';

class AppModule extends Module {
  @override
  void binds(i) {
    // 全局服务
    i.addSingleton(AppService.new);

    // Repository 只注册到 Modular（GetX 在 bootstrap 中注册）
    // 这里只创建实例，由 bootstrap 中的 Get.put() 管理
    i.addSingleton<FragmentRepository>(() => HiveFragmentRepository());
    i.addSingleton<ChainRepository>(() => HiveChainRepository());
    i.addSingleton<StudySessionRepository>(() => HiveStudySessionRepository());
  }

  @override
  void routes(r) {
    final rootTarget = SpUtils.getBool(MyConstants.storageSplashPageShowed)
        ? AppRoutes.main
        : AppRoutes.splash;
    r.redirect('/', to: rootTarget);
    r.module('/splash', module: SplashModule());
    r.module('/main', module: MainModule());
    r.module('/share', module: ShareModule());
    r.module('/fragment', module: FragmentModule());
    r.module('/chain', module: ChainModule());
    r.module('/404', module: NotFoundModule());
  }
}
