import 'package:flutter/material.dart';
import 'package:till365/shared/theme/till365_text_style.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

import 'package:till365/l10n/gen/app_localizations.dart';

import '../theme/design_tokens.dart';
import 'app_tab_icons.dart';

/// 宽屏左侧主导航（FD selection 条样式，业务仍为四个 Tab）。
class FdShellNav extends StatelessWidget {
  const FdShellNav({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final recordDayAsset = AppTabIcons.recordDayForLocale(
      Localizations.localeOf(context),
    );
    final items = <({String? assetPath, IconData? icon, String label})>[
      (assetPath: recordDayAsset, icon: null, label: l10n.navCountdownDay),
      (
        assetPath: AppTabIcons.countdownBook,
        icon: null,
        label: l10n.navCountdownBook,
      ),
      (assetPath: null, icon: Icons.public, label: l10n.navHistoryToday),
      (assetPath: AppTabIcons.profile, icon: null, label: l10n.navProfile),
    ];
    final td = TDTheme.of(context);

    // Compact mode when panel is narrow (e.g. 1100-1300px screens)
    final isCompact = MediaQuery.sizeOf(context).width < 1300;
    final navWidth = isCompact ? 72.0 : 260.0;

    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topRight: Radius.circular(DsRadius.xl),
        bottomRight: Radius.circular(DsRadius.xl),
      ),
      child: Material(
        color: td.bgColorContainer,
        child: SizedBox(
          width: navWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isCompact)
                Padding(
                  padding: const EdgeInsets.all(DsSpacing.shell),
                  child: Text(
                    l10n.appTitle,
                    style: Till365TextStyle.sans(
                      fontSize: DsTypography.shellTitle,
                      fontWeight: FontWeight.w700,
                      color: td.textColorPrimary,
                    ),
                  ),
                ),
              Divider(height: 1, color: td.componentStrokeColor),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: DsSpacing.sm,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final sel = selectedIndex == i;
                    final item = items[i];
                    final iconColor = sel
                        ? td.brandNormalColor
                        : td.textColorPlaceholder;
                    final labelColor = sel
                        ? td.brandNormalColor
                        : td.textColorSecondary;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: sel
                            ? td.brandNormalColor.withValues(alpha: 0.12)
                            : td.bgColorContainer,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => onSelect(i),
                          child: Padding(
                            padding: EdgeInsets.all(
                              isCompact ? 10.0 : DsSpacing.shell,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                item.assetPath != null
                                    ? appTabIconAsset(
                                        item.assetPath!,
                                        iconColor,
                                        size: 22,
                                      )
                                    : Icon(
                                        item.icon!,
                                        color: iconColor,
                                        size: 22,
                                      ),
                                if (!isCompact) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    item.label,
                                    style: Till365TextStyle.sans(
                                      fontWeight: sel
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      fontSize: DsTypography.shellNavLabel,
                                      color: labelColor,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
