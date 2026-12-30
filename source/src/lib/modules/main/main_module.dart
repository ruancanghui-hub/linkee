import 'package:flutter_modular/flutter_modular.dart';

import '../../features/weekend/weekend.dart';

class MainModule extends Module {
  @override
  void routes(r) {
    r.child(
      '/',
      child: (context) => const WeekendRoot(),
    );
  }
}
