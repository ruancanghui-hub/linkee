import 'package:flutter_modular/flutter_modular.dart';

import '../../app/routes/app_routes.dart';
import '../services/user_service.dart';

/// 未登录则重定向到登录页。当前主入口 [MainModule] 未使用，保留供将来需登录的子路由复用。
class AuthGuard extends RouteGuard {
  AuthGuard() : super(redirectTo: AppRoutes.login);

  @override
  Future<bool> canActivate(String path, ParallelRoute route) async {
    final userService = Modular.get<UserService>();
    await userService.ensureReady();
    return userService.isLoggedIn;
  }
}
