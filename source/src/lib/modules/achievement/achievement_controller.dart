import 'package:get/get.dart';
import 'package:lianji/core/services/collector_badge_registry.dart';
import 'package:lianji/core/services/collector_progress_service.dart';
import 'package:lianji/core/services/collector_telemetry.dart';
import 'package:lianji/domain/models/collector_profile.dart';

class AchievementController extends GetxController {
  final profile = Rxn<CollectorProfile>();
  final badges = <BadgeDefinition>[].obs;
  final badgeGroups = <BadgeGroup>[].obs;
  final isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final svc = Get.find<CollectorProgressService>();
      final p = await svc.load();
      profile.value = p;
      final groups = CollectorBadgeRegistry.groupedForProfile(p);
      badgeGroups.assignAll(groups);
      badges.assignAll(groups.expand((g) => g.badges));
      CollectorTelemetry.track('achievement_page_load', {
        'unlocked': p.unlockedBadgeIds.length,
        'level': svc.levelFromXp(p.totalXp),
      });
    } finally {
      isLoading.value = false;
    }
  }
}
