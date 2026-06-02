import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../core/navigation/template_route_observer.dart';
import '../core/services/app_service.dart';
import '../core/services/incoming_share_coordinator.dart';
import '../core/services/clipboard_link_coordinator.dart';
import '../l10n/gen/app_localizations.dart';
import '../modules/legal/legal_consent_wrapper.dart';
import '../shared/theme/lianji_theme.dart';

class AppWidget extends StatefulWidget {
  const AppWidget({super.key});

  @override
  State<AppWidget> createState() => _AppWidgetState();
}

class _AppWidgetState extends State<AppWidget> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
      IncomingShareCoordinator.instance.init();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    IncomingShareCoordinator.instance.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      IncomingShareCoordinator.instance.onAppResumed();
      ClipboardLinkCoordinator.instance.check(onHomeTab: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '链记',
      debugShowCheckedModeBanner: false,
      theme: LianjiTheme.lightTheme,
      locale: const Locale('zh'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        return LegalConsentWrapper(child: child ?? const SizedBox.shrink());
      },
      routerConfig: Modular.routerConfig,
    );
  }
}
