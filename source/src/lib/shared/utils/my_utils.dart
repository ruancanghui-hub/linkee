import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:loggy/loggy.dart';
import 'package:lianji/core/config/env_config.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class MyUtils {
  static bool isProd() => EnvConfig.isProd;

  static bool isEmpty(String? str) {
    return str == null || str.isEmpty;
  }

  static double getScreenWidth(BuildContext context) {
    return MediaQuery.sizeOf(context).width;
  }

  static double getScreenHeight(BuildContext context) {
    return MediaQuery.sizeOf(context).height;
  }

  static const String regexEmail = r'^\w+([-+.]\w+)*@\w+([-.]\w+)*\.\w+([-.]\w+)*$';

  static bool isEmail(String input) {
    if (isEmpty(input)) return false;
    return RegExp(regexEmail).hasMatch(input);
  }

  static Future<dynamic>? startPage(BuildContext context, Widget page) {
    return Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  static Future<dynamic>? offPage(Widget page) {
    final nav = Modular.routerDelegate.navigatorKey.currentState;
    return nav?.pushReplacement(MaterialPageRoute<void>(builder: (_) => page));
  }

  static Future<dynamic>? offAllPage(Widget page) {
    final nav = Modular.routerDelegate.navigatorKey.currentState;
    return nav?.pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => page),
      (route) => false,
    );
  }

  static Future<dynamic>? startPageGradient(Widget page, {int duration = 350}) {
    return Modular.to.push(
      PageRouteBuilder(
        pageBuilder: (ctx, a1, a2) => page,
        transitionDuration: Duration(milliseconds: duration),
        transitionsBuilder: (ctx, animation, secondary, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  static Future<dynamic>? startPageUpAnim(Widget page, {int duration = 350}) {
    return Modular.to.push(
      PageRouteBuilder(
        pageBuilder: (ctx, a1, a2) => page,
        transitionDuration: Duration(milliseconds: duration),
        transitionsBuilder: (ctx, animation, secondary, child) {
          return SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(animation),
            child: child,
          );
        },
      ),
    );
  }

  static void popPage({dynamic result}) {
    Modular.to.pop(result);
  }

  static Future<void> exitApp() async {
    await SystemChannels.platform.invokeMethod('SystemNavigator.pop');
  }

  static Future<void> openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      throw 'Could not launch $url';
    }
  }

  static void log(dynamic object, {String? method}) {
    if (!isProd()) {
      if (!isEmpty(method)) logDebug('方法：$method');
      logDebug(object);
    }
  }

  static void copyText(String text) {
    Clipboard.setData(ClipboardData(text: text));
    showToast('复制成功');
  }

  static Future<String> getCopyText() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    return data?.text ?? '';
  }

  static Future<void> shareText(String content, {String? title}) async {
    await SharePlus.instance.share(ShareParams(text: content, subject: title));
  }

  static BuildContext? get _rootContext =>
      Modular.routerDelegate.navigatorKey.currentContext;

  static void showToast(String msg, {bool isLongTime = false, BuildContext? context}) {
    final ctx = context ?? _rootContext;
    if (ctx == null) return;

    final messenger = ScaffoldMessenger.maybeOf(ctx);
    if (messenger != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(msg),
            duration: Duration(milliseconds: isLongTime ? 2500 : 1500),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    try {
      TDToast.showText(
        msg,
        context: ctx,
        duration: Duration(milliseconds: isLongTime ? 2500 : 1500),
      );
    } catch (_) {
      // Modular 子路由可能没有 Overlay，忽略 toast 失败
    }
  }

  static String getImage(String imageName, {String format = 'png'}) {
    return 'assets/images/$imageName.$format';
  }

  static bool isLoadingDialog = false;
  static String? _loadingToastId;

  static void disMissLoadingDialog() {
    isLoadingDialog = false;
    if (_loadingToastId != null) {
      TDToast.dismissToast(_loadingToastId!);
      _loadingToastId = null;
    } else {
      TDToast.dismissLoading();
    }
  }

  static void showLoading({String loadText = 'loading...'}) {
    final ctx = _rootContext;
    if (ctx == null) return;
    isLoadingDialog = true;
    _loadingToastId = TDToast.showLoading(
      context: ctx,
      text: loadText,
    );
  }

  static Future<void> showAlertDialog(
    BuildContext context,
    String contentText, {
    Function? confirmCallback,
    Function? dismissCallback,
    String confirmText = '确定',
    String cancelText = '取消',
    String title = '提示',
    bool isShowCancel = true,
    bool isAutoClose = true,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext ctx) {
        return PopScope(
          canPop: isAutoClose,
          child: AlertDialog(
            title: Text(title),
            content: Text(contentText),
            actions: <Widget>[
              Offstage(
                offstage: !isShowCancel,
                child: TextButton(
                  child: Text(cancelText, style: const TextStyle(color: Colors.black)),
                  onPressed: () {
                    if (isAutoClose) Navigator.of(ctx).pop();
                    dismissCallback?.call();
                  },
                ),
              ),
              TextButton(
                child: Text(confirmText, style: const TextStyle(color: Colors.black)),
                onPressed: () {
                  if (isAutoClose) Navigator.of(ctx).pop();
                  confirmCallback?.call();
                },
              ),
            ],
            elevation: 20,
          ),
        );
      },
    );
  }

  static Future<Null> delDir(FileSystemEntity file) async {
    if (file is Directory) {
      final children = file.listSync();
      for (final child in children) {
        await delDir(child);
      }
    }
    await file.delete();
  }

  static int compareAppVersion(String version1, String version2) {
    final versionArray1 = version1.split('.');
    final versionArray2 = version2.split('.');
    var idx = 0;
    final minLength = min(versionArray1.length, versionArray2.length);
    var diff = 0;
    while (idx < minLength &&
        (diff = versionArray1[idx].length - versionArray2[idx].length) == 0 &&
        (diff = versionArray1[idx].compareTo(versionArray2[idx])) == 0) {
      idx++;
    }
    diff = diff != 0 ? diff : versionArray1.length - versionArray2.length;
    return diff;
  }

  static String listToStr(List? list) {
    if (list == null || list.isEmpty) return '';

    final stringBuffer = StringBuffer();
    for (final it in list) {
      stringBuffer.write(it);
      stringBuffer.write(', ');
    }
    return stringBuffer.toString();
  }

  static String getPathSuffixName(String path) {
    return path.substring(path.lastIndexOf('.') + 1);
  }

  static String getPathFileName(String path) {
    return path.substring(path.lastIndexOf('/') + 1);
  }

  static int random(int start, int end) {
    final rnd = Random();
    return rnd.nextInt(end) % (end - start + 1) + start;
  }

  static Color randomColor({double a = 1}) {
    final rnd = Random();
    return Color.fromARGB(
      (a * 255).toInt(),
      rnd.nextInt(255),
      rnd.nextInt(255),
      rnd.nextInt(255),
    );
  }

  static Future<String> getCacheDir() async {
    final tempDir = await getTemporaryDirectory();
    return tempDir.path;
  }

  static Future<String> _getCompressTargetPath() async {
    final dir = await getCacheDir();
    final compressDir = Directory('$dir/compressed');
    if (!await compressDir.exists()) {
      await compressDir.create(recursive: true);
    }
    return '${compressDir.path}/img_${DateTime.now().millisecondsSinceEpoch}.jpg';
  }

  static Future<XFile?> compressImage(String filePath) async {
    try {
      final targetPath = await _getCompressTargetPath();
      return FlutterImageCompress.compressAndGetFile(filePath, targetPath, quality: 88);
    } catch (e) {
      return null;
    }
  }
}
