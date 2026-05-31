import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppUtils {
  static Future<String> getAppVersionName() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return packageInfo.version;
  }

  static Future<String> getAppPackageName() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return packageInfo.packageName;
  }

  /// Parse hex color string (with or without '#') to Color.
  /// Examples: '#ef4444', 'ef4444', '#FF6386', 'FF6386'
  static Color parseHexColor(String hex) {
    var s = hex.replaceFirst('#', '');
    if (s.length == 6) s = 'FF$s';
    return Color(int.parse(s, radix: 16));
  }
}
