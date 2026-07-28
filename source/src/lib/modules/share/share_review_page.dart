import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../shared/theme/lianji_tokens.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../core/services/incoming_share_coordinator.dart';
import 'share_review_widgets.dart';
import 'share_save_controller.dart';

/// 分享审核页：自动解析后一键「确认收藏」。
class ShareReviewPage extends StatefulWidget {
  const ShareReviewPage({super.key});

  @override
  State<ShareReviewPage> createState() => _ShareReviewPageState();
}

class _ShareReviewPageState extends State<ShareReviewPage> {
  late final ShareSaveController _c;

  @override
  void initState() {
    super.initState();
    _c = Modular.get<ShareSaveController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final payload = IncomingShareCoordinator.instance.consumePendingPayload();
      final url = Modular.args.queryParams['url'];
      final routeUrl = url != null && url.isNotEmpty
          ? Uri.decodeComponent(url)
          : null;
      if (routeUrl != null || payload != null) {
        _c.initWithPayload(
          ShareImportPayload(
            url: routeUrl ?? payload?.url,
            title: payload?.title,
            text: payload?.text,
            imagePath: payload?.imagePath,
          ),
        );
        return;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const LianjiHugeIcon(
            'close',
            size: 22,
            color: LianjiTokens.muted,
          ),
          onPressed: () => Modular.to.pop(),
        ),
        title: const Text(
          '审核收藏',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: LianjiTokens.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: ShareReviewBody(c: _c),
      bottomNavigationBar: ShareReviewBottomBar(
        c: _c,
        onConfirm: _onConfirm,
        onViewExisting: () {
          final id = _c.existingFragment.value?.id;
          if (id != null) {
            Modular.to.pop();
            Modular.to.pushNamed('/fragment/$id');
          }
        },
      ),
    );
  }

  Future<void> _onConfirm() async {
    final ok = await _c.confirmSave();
    if (!mounted) return;
    if (ok) {
      Modular.to.navigate('/main/');
    } else if (_c.errorMessage.value.isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_c.errorMessage.value)));
    }
  }
}
