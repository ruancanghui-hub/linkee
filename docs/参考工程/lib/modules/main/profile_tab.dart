import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart' as fm;
import 'package:get/get.dart';
import 'package:till365/app/routes/app_routes.dart';
import 'package:till365/core/locale/repo_last_error_localization.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/modules/legal/legal_documents_pages.dart';
import 'package:till365/modules/profile/feedback_submit_page.dart';
import 'package:till365/modules/profile/account_settings_page.dart';
import 'package:till365/modules/profile/event_export.dart';
import 'package:till365/core/services/user_service.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:till365/shared/utils/my_utils.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

/// 我的 Tab（首页第四 Tab）
class ProfileTab extends StatelessWidget {
  const ProfileTab({
    super.key,
    required this.user,
    required this.onOpenSettings,
  });

  final UserService user;
  final Future<void> Function() onOpenSettings;

  static const double _tileHorizontalPadding = 20;

  Future<void> _requestDeleteAccount(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final uid = user.account?.id ?? '-';
    final email = user.account?.email ?? '-';
    final subject = Uri.encodeComponent(l10n.profileDeleteAccountEmailSubject);
    final body = Uri.encodeComponent(
      'UID: $uid\nEmail: $email\n\nPlease help delete my account.',
    );
    final mailto = 'mailto:ruancanghui@163.com?subject=$subject&body=$body';

    try {
      await MyUtils.openUrl(mailto);
    } catch (_) {
      if (context.mounted) {
        TDToast.showText(
          l10n.profileDeleteAccountEmailFallback,
          context: context,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final td = TDTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final titleStyle = TextStyle(
      fontSize: DsTypography.bodyLg,
      fontWeight: FontWeight.w600,
      color: cs.onSurface,
      height: 1.25,
    );

    Widget fullBleedGroup(List<Widget> rows) {
      return Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: cs.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        shape: const RoundedRectangleBorder(),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        ),
      );
    }

    Widget divider() => Divider(
      height: 1,
      thickness: 1,
      indent: 56,
      color: cs.outlineVariant.withValues(alpha: 0.6),
    );

    Widget tile({
      required IconData icon,
      required String title,
      required VoidCallback onTap,
      Color? iconColor,
      Color? titleColor,
    }) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: _tileHorizontalPadding,
          vertical: 6,
        ),
        minVerticalPadding: 14,
        leading: Icon(icon, size: 26, color: iconColor ?? cs.primary),
        title: Text(title, style: titleStyle.copyWith(color: titleColor)),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: cs.onSurfaceVariant,
          size: 26,
        ),
        onTap: onTap,
      );
    }

    return ColoredBox(
      color: td.bgColorPage,
      child: ListView(
        padding: EdgeInsets.zero,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 36, 16, 32),
            color: td.bgColorPage,
            child: Column(
              children: [
                TDAvatar(
                  backgroundColor: td.textColorPrimary,
                  size: TDAvatarSize.large,
                  type: TDAvatarType.icon,
                  icon: Icons.person,
                ),
                const SizedBox(height: 16),
                Obx(
                  () => Text(
                    user.account?.nickname ?? 'User',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: DsTypography.h3,
                      fontWeight: FontWeight.w700,
                      color: td.textColorPrimary,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Text(
              l10n.profileSectionCommon,
              style: TextStyle(
                fontSize: DsTypography.sm,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
                letterSpacing: 0.8,
              ),
            ),
          ),
          fullBleedGroup([
            tile(
              icon: Icons.settings_outlined,
              title: l10n.profileSettings,
              onTap: () async {
                HapticFeedback.selectionClick();
                await onOpenSettings();
              },
            ),
            divider(),
            tile(
              icon: Icons.feedback_outlined,
              title: l10n.profileFeedback,
              onTap: () async {
                HapticFeedback.selectionClick();
                await Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const FeedbackSubmitPage(),
                  ),
                );
              },
            ),
            divider(),
            tile(
              icon: Icons.person_outline,
              title: l10n.profileAccountSecurity,
              onTap: () async {
                HapticFeedback.selectionClick();
                await Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const AccountSettingsPage(),
                  ),
                );
              },
            ),
            divider(),
            tile(
              icon: Icons.upload_file_outlined,
              title: l10n.profileExportPng,
              onTap: () async {
                HapticFeedback.selectionClick();
                final err = await shareExportedEventsPng(context);
                if (!context.mounted) return;
                if (err == null) {
                  TDToast.showText(l10n.toastExportOk, context: context);
                } else if (err == 'empty') {
                  TDToast.showText(l10n.toastExportEmpty, context: context);
                } else {
                  TDToast.showText(
                    localizeRepoLastError(err, l10n),
                    context: context,
                  );
                }
              },
            ),
          ]),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Text(
              l10n.profileSectionAboutAccount,
              style: TextStyle(
                fontSize: DsTypography.sm,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
                letterSpacing: 0.8,
              ),
            ),
          ),
          fullBleedGroup([
            tile(
              icon: Icons.privacy_tip_outlined,
              title: l10n.profilePrivacy,
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacyPolicyPage(),
                  ),
                );
              },
            ),
            divider(),
            tile(
              icon: Icons.logout_rounded,
              title: l10n.profileLogout,
              iconColor: cs.error,
              titleColor: cs.error,
              onTap: () async {
                HapticFeedback.mediumImpact();
                await user.logout();
                if (context.mounted) {
                  fm.Modular.to.navigate(AppRoutes.main);
                }
              },
            ),
            divider(),
            tile(
              icon: Icons.delete_forever_outlined,
              title: l10n.profileDeleteAccount,
              iconColor: cs.error,
              titleColor: cs.error,
              onTap: () async {
                HapticFeedback.mediumImpact();
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(l10n.profileDeleteAccountConfirmTitle),
                    content: Text(l10n.profileDeleteAccountConfirmBody),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(l10n.commonCancel),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(l10n.commonSubmit),
                      ),
                    ],
                  ),
                );
                if (ok == true && context.mounted) {
                  await _requestDeleteAccount(context, l10n);
                }
              },
            ),
          ]),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
