import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

import '../my_utils.dart';

class PopupCompleteProfile extends StatefulWidget {
  const PopupCompleteProfile({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  State<PopupCompleteProfile> createState() => _PopupCompleteProfileState();
}

class _PopupCompleteProfileState extends State<PopupCompleteProfile> {
  @override
  Widget build(BuildContext context) {
    final td = TDTheme.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        24.w,
        32.h,
        24.w,
        ScreenUtil().bottomBarHeight + 16.h,
      ),
      decoration: BoxDecoration(
        color: td.bgColorContainer,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.edit_note,
            size: 120.w,
            color: td.textColorPlaceholder,
          ),
          SizedBox(height: 20.h),
          TDText(
            'Complete Your Profile',
            font: td.fontTitleMedium,
            fontWeight: FontWeight.w600,
            textColor: td.textColorPrimary,
          ),
          SizedBox(height: 6.h),
          TDText(
            'A better profile indicates better potential. Make it perfect to attract more people.',
            font: td.fontBodySmall,
            textColor: td.textColorPlaceholder,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 80.h),
          TDButton(
            text: 'Complete Profile',
            type: TDButtonType.fill,
            theme: TDButtonTheme.primary,
            isBlock: true,
            onTap: () {
              MyUtils.popPage();
              widget.onTap.call();
            },
          ),
          SizedBox(height: 40.w),
        ],
      ),
    );
  }
}
