import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../services/vip_service.dart';

bool resolveIsVip() {
  try {
    if (Get.isRegistered<VipService>()) return Get.find<VipService>().isVip;
  } catch (_) {}
  try {
    return Modular.get<VipService>().isVip;
  } catch (_) {}
  return false;
}
