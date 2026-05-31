import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 中文正文字体：移动端用 [GoogleFonts.notoSansSc]；Web 用 [web/index.html] 注入的 CSS 字体名，
/// 避免 dart2js / tree-shake 阶段触发「Could not find Noto fonts」相关编译问题。
abstract final class Till365TextStyle {
  static const String _webFamily = 'Noto Sans SC';

  static TextStyle sans({
    double? fontSize,
    double? height,
    Color? color,
    FontWeight? fontWeight,
    double? letterSpacing,
  }) {
    if (kIsWeb) {
      return TextStyle(
        fontFamily: _webFamily,
        fontFamilyFallback: const [
          'PingFang SC',
          'Microsoft YaHei UI',
          'Microsoft YaHei',
          'sans-serif',
        ],
        fontSize: fontSize,
        height: height,
        color: color,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
      );
    }
    return GoogleFonts.notoSansSc(
      fontSize: fontSize,
      height: height,
      color: color,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
    );
  }
}
