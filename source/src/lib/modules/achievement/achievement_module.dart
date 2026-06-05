import 'package:flutter_modular/flutter_modular.dart';

import 'achievement_page.dart';

class AchievementModule extends Module {
  @override
  void routes(RouteManager r) {
    r.child('/', child: (_) => const AchievementPage());
  }
}
