import 'package:get/get.dart';

class MainController extends GetxController {
  final currentIndex = 0.obs;
  final pendingSearchQuery = RxnString();
  final pendingSearchFocus = false.obs;

  void switchTab(int index) {
    if (index < 0 || index > 3) return;
    currentIndex.value = index;
  }

  void openSearch({String? query}) {
    pendingSearchFocus.value = true;
    if (query != null && query.trim().isNotEmpty) {
      pendingSearchQuery.value = query.trim();
    }
    switchTab(2);
  }
}
