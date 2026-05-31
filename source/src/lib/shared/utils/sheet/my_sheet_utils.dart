import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

import '../modular_nav_context.dart';

class MySheetUtils {
  static Future<dynamic> showSheet({
    required String title,
    required Widget widget,
    double? height,
    bool isScrollControlled = false,
  }) {
    final ctx = modularRootContext();
    if (ctx == null) return Future.value();

    return showModalBottomSheet<dynamic>(
      context: ctx,
      isScrollControlled: isScrollControlled,
      backgroundColor: TDTheme.of(ctx).bgColorContainer,
      builder: (sheetCtx) {
        final td = TDTheme.of(sheetCtx);
        return SafeArea(
          child: SizedBox(
            height: height,
            child: Column(
              children: [
                TDNavBar(
                  useDefaultBack: false,
                  title: title,
                  titleColor: td.textColorPrimary,
                  backgroundColor: td.bgColorContainer,
                  rightBarItems: [
                    TDNavBarItem(
                      icon: Icons.close,
                      action: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                Expanded(child: widget),
              ],
            ),
          ),
        );
      },
    );
  }

  static void showConfirmSheet({
    required String title,
    String? content,
    String? confirmText,
    required VoidCallback onConfirm,
    bool isShowCancel = true,
    String? cancelText,
    VoidCallback? onCancel,
    double? height,
  }) {
    final ctx = modularRootContext();
    if (ctx == null) return;

    showModalBottomSheet<void>(
      context: ctx,
      backgroundColor: TDTheme.of(ctx).bgColorContainer,
      builder: (sheetCtx) {
        final td = TDTheme.of(sheetCtx);
        return SafeArea(
          child: SizedBox(
            height: height ?? 240.w,
            child: Column(
              children: [
                TDNavBar(
                  useDefaultBack: false,
                  title: title,
                  titleColor: td.textColorPrimary,
                  backgroundColor: td.bgColorContainer,
                  rightBarItems: [
                    TDNavBarItem(
                      icon: Icons.close,
                      action: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (content != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: TDText(
                              content,
                              font: td.fontBodyMedium,
                              textColor: td.textColorPlaceholder,
                            ),
                          ),
                        const Spacer(),
                        TDButton(
                          text: confirmText ?? 'Confirm',
                          type: TDButtonType.fill,
                          theme: TDButtonTheme.primary,
                          isBlock: true,
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            onConfirm.call();
                          },
                        ),
                        if (isShowCancel)
                          Padding(
                            padding: const EdgeInsets.only(top: 20),
                            child: TDButton(
                              text: cancelText ?? 'Cancel',
                              type: TDButtonType.outline,
                              theme: TDButtonTheme.primary,
                              isBlock: true,
                              onTap: () {
                                Navigator.of(sheetCtx).pop();
                                onCancel?.call();
                              },
                            ),
                          ),
                        const Spacer(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
