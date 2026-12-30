import 'dart:async';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/app_module.dart';
import '../core/config/env_config.dart';
import '../app/app_widget.dart';
import '../infra/storage/hive_init.dart' show initHive, ensureDefaultChainAfterBootstrap;
import '../shared/utils/sp_utils.dart';
import '../domain/repositories/fragment_repository.dart';
import '../domain/repositories/chain_repository.dart';
import '../domain/repositories/study_session_repository.dart';
import '../infra/repositories/impl/hive_fragment_repository.dart';
import '../infra/repositories/impl/hive_chain_repository.dart';
import '../infra/repositories/impl/hive_study_session_repository.dart';
import '../core/services/study_stats_service.dart';
import '../core/services/fragment_learn_service.dart';
import '../core/services/local_profile_service.dart';
import '../core/services/check_in_service.dart';
import '../core/services/collector_progress_service.dart';
import '../core/ads/ad_app_open_service.dart';
import '../core/ads/ad_consent_service.dart';
import '../core/ads/ad_region_service.dart';
import '../core/ads/ad_rewarded_service.dart';
import '../core/ads/chain_quota_service.dart';

Future<void> appBootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  EnvConfig.load(kReleaseMode ? Flavor.prod : Flavor.dev);
  if (EnvConfig.hasSupabaseConfig) {
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      anonKey: EnvConfig.supabaseAnonKey,
    );
  }
  await SpUtils.getInstance();
  await initHive();

  // 在 GetX 中注册 Repository（确保所有页面都能用 Get.find() 获取）
  await _registerRepositories();
  await ensureAppDataReady();

  // VIP 状态在展示广告时再检查；启动阶段默认 isVip: false
  if (await Get.find<AdRegionService>().isAdsAllowed(isVip: false)) {
    await AdConsentService().requestIfNeeded();
    await MobileAds.instance.initialize();
    if (!Get.isRegistered<AdAppOpenService>()) {
      Get.put(AdAppOpenService(), permanent: true);
    }
    if (!Get.isRegistered<AdRewardedService>()) {
      Get.put(AdRewardedService(), permanent: true);
    }
    unawaited(Get.find<AdAppOpenService>().preload());
    unawaited(Get.find<AdRewardedService>().preload());
  }

  runApp(ModularApp(module: AppModule(), child: const AppWidget()));
}

/// 注册所有 Repository 到 GetX
Future<void> _registerRepositories() async {
  // 避免重复注册
  if (Get.isRegistered<FragmentRepository>()) return;

  final fragmentRepo = HiveFragmentRepository();
  final chainRepo = HiveChainRepository();
  final sessionRepo = HiveStudySessionRepository();

  Get.put<FragmentRepository>(fragmentRepo, permanent: true);
  Get.put<ChainRepository>(chainRepo, permanent: true);
  Get.put<StudySessionRepository>(sessionRepo, permanent: true);

  if (!Get.isRegistered<StudyStatsService>()) {
    Get.put(StudyStatsService(), permanent: true);
  }
  if (!Get.isRegistered<FragmentLearnService>()) {
    Get.put(FragmentLearnService(), permanent: true);
  }
  if (!Get.isRegistered<LocalProfileService>()) {
    final profile = LocalProfileService();
    Get.put(profile, permanent: true);
    profile.ensureInitialized();
  }
  if (!Get.isRegistered<CheckInService>()) {
    final checkIn = CheckInService();
    Get.put(checkIn, permanent: true);
    checkIn.load();
  }
  if (!Get.isRegistered<CollectorProgressService>()) {
    final collector = CollectorProgressService();
    Get.put(collector, permanent: true);
    collector.load();
  }
  if (!Get.isRegistered<ChainQuotaService>()) {
    Get.put(await ChainQuotaService.load(), permanent: true);
  }
  if (!Get.isRegistered<AdRegionService>()) {
    Get.put(AdRegionService(), permanent: true);
  }
}

/// Hive 与 GetX 就绪后确保默认链路。
Future<void> ensureAppDataReady() async {
  await ensureDefaultChainAfterBootstrap();
}
