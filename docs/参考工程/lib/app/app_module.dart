import 'package:flutter_modular/flutter_modular.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../core/logging/app_logger.dart';
import '../core/services/app_service.dart';
import '../core/services/event_categories_service.dart';
import '../core/services/history_of_today_service.dart';
import '../core/services/iap_service.dart';
import '../core/services/calendar_export_service.dart';
import '../core/services/home_widget_sync_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/user_prefs_service.dart';
import '../core/services/user_service.dart';
import '../core/services/vip_service.dart';
import '../infra/repositories/day_events_repository.dart';
import '../modules/login/login_module.dart';
import '../modules/main/main_module.dart';
import '../modules/not_found/not_found_module.dart';
import '../modules/splash/splash_module.dart';
import '../shared/constants/my_constants.dart';
import '../shared/utils/sp_utils.dart';
import 'routes/app_routes.dart';

class AppModule extends Module {
  void binds(i) {
    i.addSingleton(AppService.new);
    i.addSingleton(UserService.new);
    i.addSingleton(DayEventsRepository.new);
    i.addSingleton(EventCategoriesService.new);
    i.addSingleton(UserPrefsService.new);
    i.addSingleton(NotificationService.new);
    i.addSingleton(HomeWidgetSyncService.new);
    i.addSingleton(CalendarExportService.new);
    i.addSingleton(HistoryOfTodayService.new);
    i.addSingleton(IapService.new);
    i.addSingleton<VipService>(() => VipService(i.get<IapService>()));
    i.addInstance<Talker>(AppLogger.talker);
  }

  void routes(r) {
    // 冷启动默认路径为 `/`：仅首次（未完成闪屏流程）进闪屏，否则进主页（未登录也可使用，登录为可选）。
    // 热重载可能保留当前路由，故开发时若看不到 Splash 请清数据或卸载重装。
    final rootTarget = SpUtils.getBool(MyConstants.storageSplashPageShowed)
        ? AppRoutes.main
        : AppRoutes.splash;
    r.redirect('/', to: rootTarget);
    r.module('/splash', module: SplashModule());
    r.module('/login', module: LoginModule());
    r.module('/main', module: MainModule());
    r.module('/404', module: NotFoundModule());
  }
}
