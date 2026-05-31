// ignore_for_file: undefined_hidden_name
// Stub package doesn't export RouterConfig.
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart' hide RouterConfig;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:till365/core/locale/app_locale_holder.dart';
import 'package:till365/core/locale/app_locale_scope.dart';
import 'package:till365/core/navigation/template_route_observer.dart';
import 'package:till365/core/services/app_service.dart';
import 'package:till365/core/services/user_prefs_service.dart';
import 'package:till365/core/services/user_service.dart';
import 'package:till365/infra/network/http_utils.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/modules/legal/legal_consent_gate.dart';

import '../shared/theme/app_theme.dart';
import '../shared/theme/td_theme_scope.dart';
import '../shared/ui/fd_loading_state.dart';

class AppWidget extends StatefulWidget {
  const AppWidget({super.key});

  @override
  State<AppWidget> createState() => _AppWidgetState();
}

class _AppWidgetState extends State<AppWidget> {
  /// 默认英文；异步加载：若用户未保存过语言则跟随系统（`zh*` → 简体中文，否则英文）并写入 prefs。
  Locale _locale = const Locale('en');

  /// 法律同意状态未从 prefs 读出前为 `false`，此时显示加载占位而非主界面。
  bool _consentReady = false;

  bool _consentAccepted = false;

  @override
  void initState() {
    super.initState();
    AppLocaleHolder.set(_locale);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      HttpUtils.tokenProvider = () => Modular.tryGet<UserService>()?.token;
      Modular.setObservers([TemplateRouteObserver(Modular.get<AppService>())]);
    });
    _loadLocale();
    _loadLegalConsent();
  }

  Future<void> _loadLegalConsent() async {
    final prefs = Modular.get<UserPrefsService>();
    final ok = await prefs.getLegalConsentAccepted();
    if (!mounted) return;
    setState(() {
      _consentAccepted = ok;
      _consentReady = true;
    });
  }

  Future<void> _loadLocale() async {
    final prefs = Modular.get<UserPrefsService>();
    var tag = await prefs.getAppLocaleTag();
    if (tag == null) {
      final platform = WidgetsBinding.instance.platformDispatcher.locale;
      tag = platform.languageCode.toLowerCase().startsWith('zh') ? 'zh' : 'en';
      await prefs.setAppLocaleTag(tag);
    }
    if (!mounted) return;
    final next = tag == 'zh' ? const Locale('zh') : const Locale('en');
    AppLocaleHolder.set(next);
    if (next != _locale) setState(() => _locale = next);
  }

  Future<void> _applyLocale(Locale locale) async {
    await Modular.get<UserPrefsService>().setAppLocaleTag(locale.languageCode);
    AppLocaleHolder.set(locale);
    if (mounted) setState(() => _locale = locale);
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return AppLocaleScope(
          locale: _locale,
          onLocaleChanged: _applyLocale,
          child: MaterialApp.router(
            locale: _locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
            title: '365 Till',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            // ignore: invalid_assigment
            routerConfig: Modular.routerConfig as dynamic,
            builder: (context, child) {
              final content = child ?? const SizedBox.shrink();
              final reduced = MediaQuery.disableAnimationsOf(context);
              final base = AppTheme.dark();

              // 同意层必须与路由 [content] 同一 Stack，保证在 Navigator 子树内；
              // 否则与 [content] 并列包在外层 Stack 时，门闸的 context 找不到 Navigator。
              late final Widget body;
              if (!_consentReady) {
                body = Stack(
                  fit: StackFit.expand,
                  children: [
                    content,
                    ColoredBox(
                      color: Colors.black.withValues(alpha: 0.35),
                      child: Center(
                        child: FdLoadingStateWidget.small(
                          iconColor: TDTheme.of(context).brandNormalColor,
                        ),
                      ),
                    ),
                  ],
                );
              } else if (!_consentAccepted) {
                body = Stack(
                  fit: StackFit.expand,
                  children: [
                    AbsorbPointer(
                      child: Opacity(opacity: 0.35, child: content),
                    ),
                    LegalConsentGate(
                      onAgreed: () async {
                        await Modular.get<UserPrefsService>()
                            .setLegalConsentAccepted(true);
                        if (mounted) {
                          setState(() => _consentAccepted = true);
                        }
                      },
                    ),
                  ],
                );
              } else {
                body = content;
              }

              return tdAppThemeBuilder(
                child: Theme(
                  data: base.copyWith(
                    splashFactory: reduced
                        ? NoSplash.splashFactory
                        : InkRipple.splashFactory,
                  ),
                  child: body,
                ),
              );
            },
          ),
        );
      },
    );
  }
}
