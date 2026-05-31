import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'share_review_page.dart';

/// 兼容旧路由：/share/sheet 重定向到审核页。
class ShareSaveSheet extends StatelessWidget {
  const ShareSaveSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return const ShareReviewPage();
  }
}

/// 从 /share/sheet?url= 进入时由 Modular 传参，审核页自行读取。
void openShareReviewFromSheet(String? url) {
  if (url == null || url.isEmpty) return;
  Modular.to.pushReplacementNamed('/share/review?url=${Uri.encodeComponent(url)}');
}
