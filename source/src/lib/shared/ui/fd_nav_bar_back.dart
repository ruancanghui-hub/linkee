import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

/// 使用平台返回图标，避免依赖旧版位图资源。
List<TDNavBarItem> fdNavBarBackItems(BuildContext context) {
  final td = TDTheme.of(context);
  return <TDNavBarItem>[
    TDNavBarItem(
      iconWidget: IconTheme(
        data: IconThemeData(color: td.textColorPrimary, size: 28),
        child: Semantics(
          label: MaterialLocalizations.of(context).backButtonTooltip,
          child: const BackButtonIcon(),
        ),
      ),
      action: () => Navigator.maybePop(context),
    ),
  ];
}
