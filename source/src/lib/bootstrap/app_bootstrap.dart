import 'package:flutter/widgets.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../app/app_module.dart';
import '../app/app_widget.dart';
import '../shared/utils/sp_utils.dart';

Future<void> appBootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SpUtils.getInstance();
  runApp(ModularApp(module: AppModule(), child: const AppWidget()));
}
