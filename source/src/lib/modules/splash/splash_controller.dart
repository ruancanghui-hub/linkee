import 'dart:async';

import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/ads/ad_app_open_service.dart';
import '../../core/ads/vip_status_resolver.dart';
import '../../shared/constants/my_constants.dart';
import '../../shared/utils/sp_utils.dart';

class SplashController extends GetxController {
  final bootstrapComplete = false.obs;
  void Function()? onBootstrapReady;
  bool _navigated = false;

  @override
  void onReady() {
    super.onReady();
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    bootstrapComplete.value = true;
    onBootstrapReady?.call();
  }

  Future<void> onSplashSequenceComplete() async {
    if (_navigated) return;
    _navigated = true;
    await SpUtils.putBool(MyConstants.storageSplashPageShowed, true);
    if (Get.isRegistered<AdAppOpenService>()) {
      await Get.find<AdAppOpenService>().showIfAvailable(isVip: resolveIsVip());
    }
    Modular.to.navigate(AppRoutes.main);
  }
}
