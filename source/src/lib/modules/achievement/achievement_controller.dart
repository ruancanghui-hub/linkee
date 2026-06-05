import 'package:get/get.dart';
import 'package:lianji/core/services/collector_badge_registry.dart';
import 'package:lianji/core/services/collector_progress_service.dart';
import 'package:lianji/core/services/collector_telemetry.dart';
import 'package:lianji/domain/models/collector_profile.dart';

class AchievementController extends GetxController {
  final profile = Rxn<CollectorProfile>();
  final badges = <BadgeDefinition>[].obs;
  final badgeGroups = <BadgeGroup>[].obs;
  final nearUnlock = <BadgeDefinition>[].obs;
  final setProgress = Rxn<BadgeSetProgress>();
  final isLoading = true.obs;
  final highlightBadgeId = RxnString();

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
      nearUnlock.assignAll(svc.nearUnlockBadges(p));
      setProgress.value = svc.platformExplorerProgress(p);
      CollectorTelemetry.track('achievement_page_load', {
        'unlocked': p.unlockedBadgeIds.length,
        'level': svc.levelFromXp(p.totalXp),
        'total_badges': badges.length,
      });
    } finally {
      isLoading.value = false;
    }
  }

  void focusBadge(String badgeId) {
    highlightBadgeId.value = badgeId;
    Future.delayed(const Duration(seconds: 2), () {
      if (highlightBadgeId.value == badgeId) {
        highlightBadgeId.value = null;
      }
    });
  }
}
