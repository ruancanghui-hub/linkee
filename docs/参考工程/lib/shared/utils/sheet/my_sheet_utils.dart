import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:till365/shared/theme/my_styles.dart';
import 'package:till365/shared/theme/my_theme.dart';
import 'package:till365/shared/utils/modular_nav_context.dart';

/// Utility class for showing bottom sheets.
class MySheetUtils {
  /// Shows a confirmation bottom sheet with a title, message, and optional confirm callback.
  ///
  /// [context] defaults to `modularRootContext()` when null, enabling testing
  /// by passing a concrete BuildContext from the test widget tree.
  static void showConfirmSheet({
    required String title,
    String? message,
    String confirmText = 'Confirm',
    VoidCallback? onConfirm,
    BuildContext? context,
  }) {
    final ctx = context ?? modularRootContext();
    if (ctx == null) return;

    showModalBottomSheet<void>(
      context: ctx,
      backgroundColor: MyTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24.w,
            right: 24.w,
            top: 32.h,
            bottom: ScreenUtil().bottomBarHeight + 16.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: MyTextStyles.title(18, color: MyTheme.block),
                textAlign: TextAlign.center,
              ),
              if (message != null) ...[
                SizedBox(height: 16.h),
                Text(
                  message,
                  style: MyTextStyles.text(14, color: MyTheme.primaryGreyText),
                  textAlign: TextAlign.center,
                ),
              ],
              SizedBox(height: 32.h),
              // Confirm button
              TextButton(
                onPressed: () {
                  Navigator.of(sheetCtx).pop();
                  onConfirm?.call();
                },
                style: TextButton.styleFrom(
                  backgroundColor: MyTheme.bg_btn_block,
                  foregroundColor: MyTheme.white,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: Text(confirmText),
              ),
              SizedBox(height: 12.h),
              // Cancel button
              TextButton(
                onPressed: () => Navigator.of(sheetCtx).pop(),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                ),
                child: Text(
                  'Cancel',
                  style: MyTextStyles.text(14, color: MyTheme.primaryGreyText),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
