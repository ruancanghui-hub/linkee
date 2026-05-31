import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:till365/app/routes/app_routes.dart';
import 'package:till365/core/config/env_config.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:till365/shared/ui/fd_nav_bar_back.dart';

import 'login_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _registerMode = false;
  var _loading = false;

  @override
  void initState() {
    super.initState();
    Get.put(LoginController(Modular.get()));
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(LoginController controller) async {
    if (_loading) return;
    setState(() => _loading = true);
    final err = _registerMode
        ? await controller.signUp(_email.text, _password.text)
        : await controller.signIn(_email.text, _password.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (err == null) {
      Modular.to.navigate(AppRoutes.main);
    } else {
      TDToast.showText(err, context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = Get.find<LoginController>();
    final td = TDTheme.of(context);
    return Scaffold(
      backgroundColor: td.bgColorPage,
      appBar: TDNavBar(
        useDefaultBack: false,
        leftBarItems: Navigator.canPop(context)
            ? fdNavBarBackItems(context)
            : null,
        title: _registerMode ? l10n.loginTitleSignUp : l10n.loginTitleSignIn,
        titleColor: td.textColorPrimary,
        backgroundColor: td.bgColorPage,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 3,
            width: double.infinity,
            decoration: const BoxDecoration(gradient: DsGradients.brand),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (EnvConfig.hasSupabaseConfig) ...[
                    TDInput(
                      type: TDInputType.normal,
                      controller: _email,
                      hintText: l10n.loginEmail,
                      inputType: TextInputType.emailAddress,
                      leftLabel: l10n.loginEmail,
                    ),
                    const SizedBox(height: 16),
                    TDInput(
                      type: TDInputType.normal,
                      controller: _password,
                      hintText: l10n.loginPassword,
                      obscureText: true,
                      leftLabel: l10n.loginPassword,
                    ),
                    const SizedBox(height: 24),
                    TDButton(
                      text: _registerMode
                          ? l10n.loginCtaRegister
                          : l10n.loginCtaEnter,
                      type: TDButtonType.fill,
                      theme: TDButtonTheme.primary,
                      isBlock: true,
                      size: TDButtonSize.large,
                      disabled: _loading,
                      onTap: () => _submit(controller),
                    ),
                    const SizedBox(height: 8),
                    TDButton(
                      text: _registerMode
                          ? l10n.loginSwitchToSignIn
                          : l10n.loginSwitchToSignUp,
                      type: TDButtonType.text,
                      theme: TDButtonTheme.primary,
                      isBlock: true,
                      onTap: () =>
                          setState(() => _registerMode = !_registerMode),
                    ),
                  ] else ...[
                    TDText(
                      l10n.loginSupabaseMissing,
                      font: td.fontBodyLarge,
                      textColor: td.textColorPrimary,
                    ),
                    const SizedBox(height: 24),
                    TDButton(
                      text: l10n.loginDemo,
                      type: TDButtonType.fill,
                      theme: TDButtonTheme.primary,
                      isBlock: true,
                      size: TDButtonSize.large,
                      disabled: _loading,
                      onTap: () async {
                        if (_loading) return;
                        setState(() => _loading = true);
                        await controller.loginDemo();
                        if (!mounted) return;
                        setState(() => _loading = false);
                        Modular.to.navigate(AppRoutes.main);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
