import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:till365/app/routes/app_routes.dart';
import 'package:till365/core/config/env_config.dart';
import 'package:till365/core/services/user_service.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/ui/fd_nav_bar_back.dart';

/// 「我的」- 账号与安全：展示标识与本地昵称编辑
class AccountSettingsPage extends StatefulWidget {
  const AccountSettingsPage({super.key});

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  late final TextEditingController _nicknameCtrl;
  final UserService _user = Modular.get<UserService>();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nicknameCtrl = TextEditingController(text: _user.account?.nickname ?? '');
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    _saving = true;
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    final n = _nicknameCtrl.text.trim();
    if (n.isEmpty) {
      TDToast.showText(l10n.toastNicknameEmpty, context: context);
      _saving = false;
      return;
    }
    if (n.length > 32) {
      TDToast.showText(l10n.toastNicknameTooLong, context: context);
      _saving = false;
      return;
    }
    try {
      await _user.updateLocalProfile(nickname: n);
      if (mounted) {
        TDToast.showText(l10n.toastSaved, context: context);
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final td = TDTheme.of(context);
    final loggedIn = _user.isLoggedIn && _user.account != null;
    if (!loggedIn) {
      return Scaffold(
        backgroundColor: td.bgColorPage,
        appBar: TDNavBar(
          useDefaultBack: false,
          leftBarItems: fdNavBarBackItems(context),
          title: l10n.accountSecurityTitle,
          titleColor: td.textColorPrimary,
          backgroundColor: td.bgColorPage,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TDText(
                  l10n.accountLoginPrompt,
                  font: td.fontBodyLarge,
                  textColor: td.textColorPrimary,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TDButton(
                  text: l10n.accountGoLogin,
                  type: TDButtonType.fill,
                  theme: TDButtonTheme.primary,
                  isBlock: true,
                  onTap: () => Modular.to.navigate(AppRoutes.login),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final a = _user.account!;
    return Scaffold(
      backgroundColor: td.bgColorPage,
      appBar: TDNavBar(
        useDefaultBack: false,
        leftBarItems: fdNavBarBackItems(context),
        title: l10n.accountSecurityTitle,
        titleColor: td.textColorPrimary,
        backgroundColor: td.bgColorPage,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TDCell(
            title: l10n.accountUserId,
            description: a.id ?? '—',
            arrow: false,
          ),
          if (a.email != null && a.email!.isNotEmpty)
            TDCell(
              title: l10n.accountEmail,
              description: a.email!,
              arrow: false,
            ),
          if (EnvConfig.hasSupabaseConfig)
            TDCell(
              title: l10n.accountLoginMethod,
              description: l10n.accountLoginMethodSupabase,
              arrow: false,
            ),
          const TDDivider(margin: EdgeInsets.symmetric(vertical: 12)),
          TDInput(
            type: TDInputType.normal,
            controller: _nicknameCtrl,
            leftLabel: l10n.accountNickname,
            hintText: l10n.accountNicknameHint,
            maxLength: 32,
            additionInfo: l10n.accountNicknameHint,
          ),
          const SizedBox(height: 24),
          TDButton(
            text: l10n.commonSave,
            type: TDButtonType.fill,
            theme: TDButtonTheme.primary,
            isBlock: true,
            size: TDButtonSize.large,
            disabled: _saving,
            onTap: _save,
          ),
        ],
      ),
    );
  }
}
