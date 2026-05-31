import 'package:get/get.dart';

import '../../../core/services/incoming_share_coordinator.dart';
import '../../../core/services/local_profile_service.dart';
import '../../../core/services/study_stats_service.dart';

/// 我的 Tab 数据
class MineController extends GetxController {
  MineController({
    StudyStatsService? stats,
    LocalProfileService? profile,
  })  : _stats = stats ?? Get.find<StudyStatsService>(),
        _profile = profile ?? Get.find<LocalProfileService>();

  final StudyStatsService _stats;
  final LocalProfileService _profile;

  final dashboard = Rxn<StudyDashboardStats>();
  final isLoading = true.obs;
  final nickname = ''.obs;
  final bio = ''.obs;
  final joinDays = 1.obs;

  @override
  void onInit() {
    super.onInit();
    loadData();
    IncomingShareCoordinator.instance.addRefreshListener(loadData);
  }

  @override
  void onClose() {
    IncomingShareCoordinator.instance.removeRefreshListener(loadData);
    super.onClose();
  }

  Future<void> loadData() async {
    isLoading.value = true;
    try {
      await _profile.ensureInitialized();
      nickname.value = _profile.nickname;
      bio.value = _profile.bio;
      joinDays.value = _profile.joinDays;
      dashboard.value = await _stats.loadDashboard();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> reloadProfile() async {
    nickname.value = _profile.nickname;
    bio.value = _profile.bio;
    joinDays.value = _profile.joinDays;
  }
}
