import 'package:get/get.dart';

import '../../../core/services/collector_progress_service.dart';
import '../../../core/services/incoming_share_coordinator.dart';
import '../../../core/services/study_stats_service.dart';

/// 学习 Tab 数据
class StudyController extends GetxController {
  StudyController({StudyStatsService? stats})
      : _stats = stats ?? Get.find<StudyStatsService>();

  final StudyStatsService _stats;

  final dashboard = Rxn<StudyDashboardStats>();
  final collectorLevel = 1.obs;
  final isLoading = true.obs;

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
      dashboard.value = await _stats.loadDashboard();
      if (Get.isRegistered<CollectorProgressService>()) {
        final p = await Get.find<CollectorProgressService>().load();
        collectorLevel.value =
            Get.find<CollectorProgressService>().levelFromXp(p.totalXp);
      }
    } finally {
      isLoading.value = false;
    }
  }
}
