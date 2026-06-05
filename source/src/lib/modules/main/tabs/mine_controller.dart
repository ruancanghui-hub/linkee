import 'package:get/get.dart';

import '../../../core/services/check_in_service.dart';
import '../../../core/services/collector_progress_service.dart';
import '../../../domain/models/collector_profile.dart';
import '../../../core/services/incoming_share_coordinator.dart';
import '../../../core/services/local_profile_service.dart';
import '../../../core/services/study_stats_service.dart';
import '../../../shared/utils/my_utils.dart';

/// 我的 Tab 数据
class MineController extends GetxController {
  MineController({
    StudyStatsService? stats,
    LocalProfileService? profile,
    CheckInService? checkIn,
  })  : _stats = stats ?? Get.find<StudyStatsService>(),
        _profile = profile ?? Get.find<LocalProfileService>(),
        _checkIn = checkIn ?? Get.find<CheckInService>();

  final StudyStatsService _stats;
  final LocalProfileService _profile;
  final CheckInService _checkIn;

  final dashboard = Rxn<StudyDashboardStats>();
  final isLoading = true.obs;
  final nickname = ''.obs;
  final bio = ''.obs;
  final joinDays = 1.obs;

  final checkedInToday = false.obs;
  final checkInStreak = 0.obs;
  final checkInTotal = 0.obs;
  final weekCheckFlags = <bool>[].obs;
  final collectorProfile = Rxn<CollectorProfile>();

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
      await _loadCheckIn();
      await _loadCollector();
      dashboard.value = await _stats.loadDashboard();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadCollector() async {
    if (!Get.isRegistered<CollectorProgressService>()) return;
    collectorProfile.value =
        await Get.find<CollectorProgressService>().load();
  }

  Future<void> _loadCheckIn() async {
    final s = await _checkIn.load();
    checkedInToday.value = s.checkedInToday;
    checkInStreak.value = s.streakDays;
    checkInTotal.value = s.totalDays;
    weekCheckFlags.assignAll(s.last7Days);
  }

  /// 今日签到，成功返回 true
  Future<bool> performCheckIn() async {
    final ok = await _checkIn.checkInToday();
    if (ok) {
      await _loadCheckIn();
      MyUtils.showToast('签到成功 · 连续 ${checkInStreak.value} 天');
    } else if (_checkIn.state.checkedInToday) {
      MyUtils.showToast('今日已签到');
    }
    return ok;
  }

  CheckInState get checkInState => _checkIn.state;

  Future<void> setReduceCelebration(bool value) async {
    if (!Get.isRegistered<CollectorProgressService>()) return;
    await Get.find<CollectorProgressService>().setReduceCelebration(value);
    await _loadCollector();
  }

  Future<void> reloadProfile() async {
    nickname.value = _profile.nickname;
    bio.value = _profile.bio;
    joinDays.value = _profile.joinDays;
  }
}
