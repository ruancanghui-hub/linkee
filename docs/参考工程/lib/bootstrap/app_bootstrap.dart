import 'package:flutter/widgets.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/app_module.dart';
import '../app/app_widget.dart';
import '../core/config/env_config.dart';
import '../modules/splash/splash_video_preloader.dart';
import '../shared/utils/sp_utils.dart';

Future<void> appBootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  SplashVideoPreloader.instance.start();
  await SpUtils.getInstance();
  EnvConfig.load(Flavor.dev);
  if (EnvConfig.hasSupabaseConfig) {
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      anonKey: EnvConfig.supabaseAnonKey,
    );
  }
  runApp(ModularApp(module: AppModule(), child: const AppWidget()));
}
