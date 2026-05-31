import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:till365/shared/theme/till365_text_style.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

import 'package:till365/core/services/user_service.dart';
import 'package:till365/l10n/gen/app_localizations.dart';

import '../theme/design_tokens.dart';

/// 宽屏右侧摘要区（快捷设置 + 装饰插图，不替代「我的」Tab）。
class FdSidePanel extends StatelessWidget {
  const FdSidePanel({
    super.key,
    required this.user,
    required this.onOpenSettings,
  });

  final UserService user;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final td = TDTheme.of(context);
    return Material(
      color: td.bgColorPage,
      child: SizedBox(
        width: 280,
        child: Padding(
          padding: const EdgeInsets.all(DsSpacing.shell),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Obx(() {
                final a = user.currentUser.value?.account;
                final name = a?.nickname ?? a?.email ?? l10n.sidePanelGuest;
                final avatar = a?.avatarUrl;
                return Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: td.bgColorContainer,
                      backgroundImage: avatar != null && avatar.isNotEmpty
                          ? NetworkImage(avatar)
                          : null,
                      child: avatar == null || avatar.isEmpty
                          ? Icon(Icons.person, color: td.textColorPlaceholder)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Till365TextStyle.sans(
                              fontWeight: FontWeight.w600,
                              fontSize: DsTypography.body,
                              color: td.textColorPrimary,
                            ),
                          ),
                          Text(
                            l10n.appTitle,
                            style: Till365TextStyle.sans(
                              fontSize: DsTypography.caption,
                              color: td.textColorPlaceholder,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
              const SizedBox(height: DsSpacing.md),
              OutlinedButton.icon(
                onPressed: onOpenSettings,
                icon: Icon(Icons.settings_outlined, color: td.brandNormalColor),
                label: Text(
                  l10n.profileSettings,
                  style: Till365TextStyle.sans(color: td.textColorPrimary),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: td.componentStrokeColor),
                  backgroundColor: td.bgColorContainer,
                  padding: const EdgeInsets.symmetric(
                    vertical: DsSpacing.sm,
                    horizontal: DsSpacing.md,
                  ),
                ),
              ),
              const Spacer(),
              SvgPicture.asset(
                'assets/images/vector/wavy-bus.svg',
                fit: BoxFit.contain,
                height: 120,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
