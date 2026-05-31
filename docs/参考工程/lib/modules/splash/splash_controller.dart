import 'dart:async';

import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/services/user_service.dart';
import '../../shared/constants/my_constants.dart';
import '../../shared/utils/sp_utils.dart';

/// 与闪屏并行；超时后仍标记完成，避免无限卡在闪屏。登录非必需，结束后统一进入主页。
const Duration _kBootstrapTimeout = Duration(seconds: 8);

class SplashController extends GetxController {
  SplashController(this._userService);

  final UserService _userService;

  /// 用户服务等初始化完成（可与闪屏动画并行；可能因超时提前为 true）。
  final bootstrapComplete = false.obs;

  /// 在 [bootstrapComplete] 置为 true 时调用（由页面注册），用于触发结束条件检测。
  void Function()? onBootstrapReady;

  bool _navigated = false;

  void onReady() {
    super.onReady();
    unawaited(_prepareUser());
  }

  Future<void> _prepareUser() async {
    try {
      await _userService.ensureReady().timeout(_kBootstrapTimeout);
    } catch (_) {
      // 超时或异常：仍允许结束闪屏；后续路由会再次 ensureReady
    }
    bootstrapComplete.value = true;
    onBootstrapReady?.call();
  }

  /// 视频与打字流程结束，且已满最短展示时间后由页面调用。
  Future<void> onSplashSequenceComplete() async {
    if (_navigated) return;
    try {
      await _userService.ensureReady().timeout(_kBootstrapTimeout);
    } catch (_) {
      // 同上
    }
    if (_navigated) return;
    _navigated = true;
    await SpUtils.putBool(MyConstants.storageSplashPageShowed, true);
    _goNext();
  }

  void _goNext() {
    Modular.to.navigate(AppRoutes.main);
  }
}
