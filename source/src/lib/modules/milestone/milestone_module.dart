import 'package:flutter_modular/flutter_modular.dart';
import 'package:lianji/modules/milestone/milestone_controller.dart';
import 'package:lianji/modules/milestone/milestone_page.dart';

class MilestoneModule extends Module {
  @override
  void routes(r) {
    r.child('/milestone', child: (_) => const MilestonePage());
  }

  @override
  void binds(Injector i) {
    i.add(MilestoneController.new);
  }

  @override
  List<Module> get imports => [
        // DaysMatterModule — ensures DaysMatterController is already available
        // (it's registered globally via Get.put in MainPage)
      ];
}
