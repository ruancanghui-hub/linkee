import 'package:flutter/material.dart';
import 'package:flutter_datetime_picker_plus/flutter_datetime_picker_plus.dart';
import '../../theme/my_styles.dart';
import '../../theme/my_theme.dart';
import '../modular_nav_context.dart';
import 'my_dialog_widget.dart';
import 'my_popup_alert_message_widget.dart';
import 'popup_complete_profile.dart';

class MyDialogUtils {
  static void showMessageDialog(
    String message, {
    String title = 'prompt',
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    Function? onConfirmTap,
    Function? onCancelTap,
    TextStyle? messageStyle,
  }) {
    final ctx = modularRootContext();
    if (ctx == null) return;
    showDialog<void>(
      context: ctx,
      builder: (BuildContext context) {
        return MyDialogWidget(
          title: title,
          message: message,
          messageStyle: messageStyle,
          confirmText: confirmText,
          onConfirmTap: () => onConfirmTap?.call(),
          cancelText: cancelText,
          onCancelTap: () => onCancelTap?.call(),
        );
      },
    );
  }

  static void showCustomDialog({
    String? title = 'prompt',
    String? message,
    Widget? child,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    Function? onConfirmTap,
    Function? onCancelTap,
    TextStyle? messageStyle,
  }) {
    final ctx = modularRootContext();
    if (ctx == null) return;
    showDialog<void>(
      context: ctx,
      builder: (BuildContext context) {
        return MyDialogWidget(
          title: title,
          message: message,
          messageStyle: messageStyle,
          confirmText: confirmText,
          onConfirmTap: () => onConfirmTap?.call(),
          cancelText: cancelText,
          onCancelTap: () => onCancelTap?.call(),
          child: child,
        );
      },
    );
  }

  static void showPopupAlertMessageSheet(
    BuildContext context,
    String message, {
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    Function? onConfirmTap,
    Function? onCancelTap,
  }) {
    showModalBottomSheet<void>(
      context: context,
      elevation: 10,
      backgroundColor: MyTheme.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      builder: (ctx) {
        return MyPopupAlertMessageWidget(
          message: message,
          confirmText: confirmText,
          onConfirmTap: () => onConfirmTap?.call(),
          cancelText: cancelText,
          onCancelTap: () => onCancelTap?.call(),
        );
      },
    );
  }

  static void showUploadPhotoSheet({required Function onConfirmTap}) {
    final ctx = modularRootContext();
    if (ctx == null) return;
    showModalBottomSheet<void>(
      context: ctx,
      elevation: 10,
      backgroundColor: MyTheme.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      builder: (context) {
        return MyPopupAlertMessageWidget(
          confirmText: 'Choose from Library',
          onConfirmTap: () => onConfirmTap(),
          cancelText: 'Cancel',
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 48),
            child: Column(
              children: [
                const SizedBox(height: 16),
                Text(
                  'Please upload a photo of yourself that clearly shows your face',
                  style: MyTextStyles.textGrayDeep(14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Icon(Icons.photo_camera_front, size: 120, color: MyTheme.text_white_gray_deep),
                const SizedBox(height: 4),
              ],
            ),
          ),
        );
      },
    );
  }

  static void showCompleteProfilePopup({
    required VoidCallback onTap,
    required bool dismissable,
  }) {
    final ctx = modularRootContext();
    if (ctx == null) return;
    showModalBottomSheet<void>(
      context: ctx,
      backgroundColor: MyTheme.bg_block_tran,
      isDismissible: dismissable,
      builder: (_) => PopupCompleteProfile(onTap: onTap),
    );
  }

  static void showSelectBirthdayBottomSheet(void Function(DateTime) onConfirm) {
    final ctx = modularRootContext();
    if (ctx == null) return;
    final date = DateTime.now();
    final startYear = date.year - 100;
    final endYear = date.year - 18;
    final maxSelectYear = date.year - 18;

    DatePicker.showDatePicker(
      ctx,
      showTitleActions: true,
      minTime: DateTime(startYear, date.month, date.day),
      maxTime: DateTime(endYear, date.month, date.day),
      onChanged: (_) {},
      onConfirm: onConfirm,
      currentTime: DateTime(maxSelectYear - 4, date.month, date.day),
      locale: LocaleType.en,
    );
  }
}
