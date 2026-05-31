import 'package:flutter/material.dart';

/// HTML 原型 `.phone { width: 853px }` 基准宽度
const double lianjiDesignWidth = 853.0;

/// Tab 栏区域高度（Apple 风格固定 pt）
const double lianjiTabBarHeight = 56.0;
const double lianjiTabBarBottom = 8.0;
const double lianjiHomeIndicatorBottom = 6.0;
const double lianjiHomeIndicatorHeight = 5.0;

/// 内容区底部留白 = Tab + 间距 + 指示条 + SafeArea
double lianjiContentBottomInset(BuildContext context) {
  final safeBottom = MediaQuery.paddingOf(context).bottom;
  return lianjiTabBarHeight +
      lianjiTabBarBottom +
      lianjiHomeIndicatorHeight +
      lianjiHomeIndicatorBottom +
      safeBottom;
}

/// 以下常量均为 853 设计稿像素，布局尺寸用 `context.ls(...)` 缩放
const double lianjiTabBarHorizontal = 16.0;

/// 兼容旧引用
const double lianjiPageBottomInset = 188.0;

/// Apple HIG 间距（固定 pt，不随 853 缩放）
const double lianjiApplePageH = 16.0;
const double lianjiAppleSectionGap = 20.0;
const double lianjiAppleBlockGap = 12.0;
const double lianjiAppleCardPadding = 16.0;

/// 四个主 Tab 滚动区内边距（头部对齐，切换无感）
const EdgeInsets lianjiTabScrollPadding =
    EdgeInsets.fromLTRB(20, 16, 20, 120);

/// 兼容旧引用，等同于 Apple 页边距
const double lianjiPageHorizontal = lianjiApplePageH;

class LianjiScaleScope extends InheritedWidget {
  const LianjiScaleScope({
    super.key,
    required this.scale,
    required super.child,
  });

  final double scale;

  static LianjiScaleScope of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<LianjiScaleScope>();
    assert(scope != null, 'LianjiScaleScope not found in widget tree');
    return scope!;
  }

  @override
  bool updateShouldNotify(LianjiScaleScope oldWidget) =>
      oldWidget.scale != scale;
}

/// 按设备宽度 / 853 注入缩放因子，子树用 [LianjiScaleContext.ls] 换算尺寸
class LianjiScaleProvider extends StatelessWidget {
  const LianjiScaleProvider({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = constraints.maxWidth / lianjiDesignWidth;
        return LianjiScaleScope(scale: scale, child: child);
      },
    );
  }
}

extension LianjiScaleContext on BuildContext {
  double get lianjiScale => LianjiScaleScope.of(this).scale;

  double ls(double designPx) => designPx * lianjiScale;

  EdgeInsets lsSymmetric({double horizontal = 0, double vertical = 0}) =>
      EdgeInsets.symmetric(horizontal: ls(horizontal), vertical: ls(vertical));

  /// Apple 标准页边距 / 区块间距（固定 pt）
  EdgeInsets get lianjiPagePadding =>
      const EdgeInsets.symmetric(horizontal: lianjiApplePageH);

  double get lianjiSectionGap => lianjiAppleSectionGap;

  double get lianjiBlockGap => lianjiAppleBlockGap;

  EdgeInsets lsOnly({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) =>
      EdgeInsets.fromLTRB(ls(left), ls(top), ls(right), ls(bottom));

  BorderRadius lsRadius(double designRadius) =>
      BorderRadius.circular(ls(designRadius));

  List<BoxShadow> lsCardShadow() => [
        BoxShadow(
          color: const Color(0x19744C70).withValues(alpha: 0.1),
          blurRadius: ls(28),
          offset: Offset(0, ls(10)),
        ),
      ];
}
