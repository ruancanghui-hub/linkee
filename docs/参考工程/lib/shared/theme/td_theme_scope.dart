import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

import 'app_theme.dart';
import 'design_tokens.dart';

/// 根节点包裹：合并 [AppTheme] 与 TDesign [TDThemeData]（暗色 FD token 覆盖）。
Widget tdAppThemeBuilder({required Widget child}) {
  return TDTheme(
    data: _fdTdThemeData(),
    systemData: AppTheme.dark(),
    child: child,
  );
}

/// 基于 TDesign `defaultDark` 合并 FD 色板，作为全局唯一 [TDThemeData]（应用仅深色）。
TDThemeData _fdTdThemeData() {
  final root = TDThemeData.defaultData();
  final darkBase = root.dark;
  if (darkBase == null) {
    return root;
  }

  final patched =
      darkBase.copyWith(
            name: darkBase.name,
            colorMap: <String, Color>{
              'brandNormalColor': DsColors.accentBlue,
              'brandHoverColor': DsColors.accentPurple,
              'brandClickColor': DsColors.primaryDark,
              'brandFocusColor': DsColors.accentPurple,
              'bgColorPage': DsColors.bgPrimary,
              'bgColorContainer': DsColors.bgCard,
              'bgColorContainerHover': DsColors.bgHover,
              'bgColorContainerActive': DsColors.borderDefault,
              'bgColorSecondaryContainer': DsColors.bgCard,
              'bgColorComponent': DsColors.bgHover,
              'bgColorComponentHover': DsColors.borderDefault,
              'componentStrokeColor': DsColors.borderDefault,
              'componentBorderColor': DsColors.borderDefault,
              'textColorPrimary': DsColors.textPrimary,
              'textColorSecondary': DsColors.textSecondary,
              'textColorPlaceholder': DsColors.textMuted,
              'grayColor11': DsColors.borderDefault,
              'grayColor12': DsColors.bgHover,
              'grayColor13': DsColors.bgCard,
              'grayColor14': DsColors.bgPrimary,
            },
            fontMap: <String, Font>{
              'fontDisplayLarge': Font(
                size: DsTypography.hero.round(),
                lineHeight: (DsTypography.hero * DsTypography.lineHeightHero)
                    .round(),
              ),
              'fontDisplayMedium': Font(
                size: DsTypography.h1.round(),
                lineHeight: (DsTypography.h1 * DsTypography.lineHeightHeading)
                    .round(),
              ),
              'fontDisplaySmall': Font(
                size: DsTypography.h2.round(),
                lineHeight: (DsTypography.h2 * DsTypography.lineHeightHeading)
                    .round(),
              ),
              'fontHeadlineLarge': Font(
                size: 28,
                lineHeight: 35,
                fontWeight: FontWeight.w600,
              ),
              'fontHeadlineMedium': Font(
                size: DsTypography.h3.round(),
                lineHeight: (DsTypography.h3 * DsTypography.lineHeightHeading)
                    .round(),
                fontWeight: FontWeight.w600,
              ),
              'fontHeadlineSmall': Font(
                size: 22,
                lineHeight: 28,
                fontWeight: FontWeight.w600,
              ),
              'fontTitleExtraLarge': Font(
                size: 20,
                lineHeight: 28,
                fontWeight: FontWeight.w600,
              ),
              'fontTitleLarge': Font(
                size: DsTypography.bodyLg.round(),
                lineHeight: (DsTypography.bodyLg * DsTypography.lineHeightBody)
                    .round(),
                fontWeight: FontWeight.w600,
              ),
              'fontTitleMedium': Font(
                size: DsTypography.body.round(),
                lineHeight: (DsTypography.body * DsTypography.lineHeightBody)
                    .round(),
                fontWeight: FontWeight.w600,
              ),
              'fontTitleSmall': Font(size: 15, lineHeight: 22),
              'fontBodyExtraLarge': Font(size: 20, lineHeight: 32),
              'fontBodyLarge': Font(
                size: DsTypography.bodyLg.round(),
                lineHeight: (DsTypography.bodyLg * DsTypography.lineHeightBody)
                    .round(),
              ),
              'fontBodyMedium': Font(
                size: DsTypography.body.round(),
                lineHeight: (DsTypography.body * DsTypography.lineHeightBody)
                    .round(),
              ),
              'fontBodySmall': Font(
                size: DsTypography.sm.round(),
                lineHeight: (DsTypography.sm * DsTypography.lineHeightTight)
                    .round(),
              ),
              'fontBodyExtraSmall': Font(
                size: DsTypography.caption.round(),
                lineHeight:
                    (DsTypography.caption * DsTypography.lineHeightTight)
                        .round(),
              ),
              'fontMarkLarge': Font(
                size: DsTypography.body.round(),
                lineHeight: (DsTypography.body * DsTypography.lineHeightBody)
                    .round(),
                fontWeight: FontWeight.w600,
              ),
              'fontMarkMedium': Font(
                size: 15,
                lineHeight: 24,
                fontWeight: FontWeight.w600,
              ),
              'fontMarkSmall': Font(
                size: DsTypography.sm.round(),
                lineHeight: (DsTypography.sm * DsTypography.lineHeightTight)
                    .round(),
                fontWeight: FontWeight.w600,
              ),
              'fontMarkExtraSmall': Font(
                size: DsTypography.caption.round(),
                lineHeight:
                    (DsTypography.caption * DsTypography.lineHeightTight)
                        .round(),
                fontWeight: FontWeight.w600,
              ),
              'fontLinkLarge': Font(
                size: DsTypography.body.round(),
                lineHeight: (DsTypography.body * DsTypography.lineHeightBody)
                    .round(),
              ),
              'fontLinkMedium': Font(
                size: DsTypography.body.round(),
                lineHeight: (DsTypography.body * DsTypography.lineHeightBody)
                    .round(),
              ),
              'fontLinkSmall': Font(
                size: DsTypography.sm.round(),
                lineHeight: (DsTypography.sm * DsTypography.lineHeightTight)
                    .round(),
              ),
            },
          )
          as TDThemeData;

  patched.light = root;
  patched.dark = patched;
  return patched;
}
