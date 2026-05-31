import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// 与 ui-ux-pro-max 对齐：尊重系统「减少动态效果」，短时长微交互用 [DsMotion.microInteraction]。
extension AppMotionContext on BuildContext {
  /// 系统是否要求关闭/弱化动画（含 iOS「减少动态效果」、Android 无障碍等）。
  bool get prefersReducedMotion => MediaQuery.disableAnimationsOf(this);

  /// 微交互时长；在 [prefersReducedMotion] 时为 [Duration.zero]。
  Duration get microInteractionDuration =>
      prefersReducedMotion ? Duration.zero : DsMotion.microInteraction;
}
