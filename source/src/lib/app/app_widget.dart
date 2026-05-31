import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../core/navigation/template_route_observer.dart';
import '../core/services/app_service.dart';
import '../shared/theme/lianji_theme.dart';

class AppWidget extends StatefulWidget {
  const AppWidget({super.key});

  @override
  State<AppWidget> createState() => _AppWidgetState();
}

class _AppWidgetState extends State<AppWidget> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Modular.setObservers([
        TemplateRouteObserver(Modular.get<AppService>()),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '链记',
      debugShowCheckedModeBanner: false,
      theme: LianjiTheme.lightTheme,
      routerConfig: Modular.routerConfig,
    );
  }
}
