import 'package:flutter_modular/flutter_modular.dart';

import '../core/services/app_service.dart';
import '../modules/main/main_module.dart';
import '../modules/not_found/not_found_module.dart';
import '../modules/splash/splash_module.dart';
import '../shared/constants/my_constants.dart';
import '../shared/utils/sp_utils.dart';
import 'routes/app_routes.dart';

class AppModule extends Module {
  @override
  void binds(i) {
    i.addSingleton(AppService.new);
  }

  @override
  void routes(r) {
    final rootTarget = SpUtils.getBool(MyConstants.storageSplashPageShowed)
        ? AppRoutes.main
        : AppRoutes.splash;
    r.redirect('/', to: rootTarget);
    r.module('/splash', module: SplashModule());
    r.module('/main', module: MainModule());
    r.module('/404', module: NotFoundModule());
  }
}
