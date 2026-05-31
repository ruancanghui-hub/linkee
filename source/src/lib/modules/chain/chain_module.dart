import 'package:flutter_modular/flutter_modular.dart';

import 'chain_list_page.dart';
import 'chain_list_controller.dart';
import 'chain_editor_page.dart';
import 'chain_editor_controller.dart';
import 'chain_detail_page.dart';
import 'chain_detail_controller.dart';
import '../chain_learn/chain_learn_page.dart';
import '../chain_learn/chain_learn_controller.dart';

class ChainModule extends Module {
  @override
  void binds(i) {
    i.add(ChainListController.new);
    i.add(ChainEditorController.new);
    i.add(ChainDetailController.new);
    i.add(ChainLearnController.new);
  }

  @override
  void routes(r) {
    r.child('/chains', child: (_) => const ChainListPage());
    r.child('/edit/:id', child: (_) => const ChainEditorPage());
    r.child('/edit', child: (_) => const ChainEditorPage());
    r.child('/learn/:id', child: (_) => const ChainLearnPage());
    r.child('/:id', child: (_) => const ChainDetailPage());
  }
}
