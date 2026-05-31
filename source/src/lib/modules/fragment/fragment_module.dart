import 'package:flutter_modular/flutter_modular.dart';

import 'fragment_detail_page.dart';
import 'fragment_detail_controller.dart';

class FragmentModule extends Module {
  @override
  void binds(i) {
    i.add(FragmentDetailController.new);
  }

  @override
  void routes(r) {
    r.child('/:id', child: (_) => const FragmentDetailPage());
  }
}
