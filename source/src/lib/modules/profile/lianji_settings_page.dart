import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/services/cache_clear_service.dart';
import '../../core/services/local_profile_service.dart';
import '../../shared/theme/lianji_tokens.dart';
import '../../shared/utils/my_utils.dart';
import '../../shared/widgets/lianji_cache_clear_dialog.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../shared/widgets/lianji_pressable.dart';
import '../legal/legal_documents_pages.dart';
import 'lianji_profile_edit_page.dart';

/// 链记设置页（本地优先，无登录依赖）
class LianjiSettingsPage extends StatefulWidget {
  const LianjiSettingsPage({super.key});

  @override
  State<LianjiSettingsPage> createState() => _LianjiSettingsPageState();
}

class _LianjiSettingsPageState extends State<LianjiSettingsPage> {
  String _version = '…';
  String _cacheLabel = '—';

  @override
  void initState() {
    super.initState();
    _loadVersion();
    _estimateCache();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (_) {
      if (mounted) setState(() => _version = '1.0.0');
    }
  }

  Future<void> _estimateCache() async {
    final stats = await CacheClearService().estimate();
    if (mounted) {
      setState(() => _cacheLabel = CacheClearService.formatBytes(stats.totalBytes));
    }
  }

  Future<void> _clearCache() async {
    final service = CacheClearService();
    final stats = await service.estimate();
    if (!mounted) return;

    final result = await showLianjiCacheClearDialog(
      context,
      stats: stats,
      onConfirmClear: () => service.clear(),
    );
    if (!mounted || result == null) return;

    await _estimateCache();
    final msg = result.freedBytes > 0
        ? '已释放 ${CacheClearService.formatBytes(result.freedBytes)}'
        : '缓存已清理';
    MyUtils.showToast(msg);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: LianjiTokens.ink,
        title: const Text('设置'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsGroup(
            items: [
              _SettingsItem(
                icon: 'user',
                label: '编辑资料',
                color: LianjiTokens.pinkDeep,
                bg: const Color(0xFFFFE8F2),
                onTap: () async {
                  final ok = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const LianjiProfileEditPage()),
                  );
                  if (ok == true && mounted) {
                    await Get.find<LocalProfileService>().ensureInitialized();
                  }
                },
              ),
              _SettingsItem(
                icon: 'message',
                label: '意见反馈',
                color: LianjiTokens.purple,
                bg: const Color(0xFFF0E8FF),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FeedbackSubmitPage()),
                ),
              ),
              _SettingsItem(
                icon: 'shield',
                label: '隐私政策',
                color: LianjiTokens.green,
                bg: LianjiTokens.greenSoft,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
                ),
              ),
              _SettingsItem(
                icon: 'book',
                label: '用户协议',
                color: LianjiTokens.blue,
                bg: LianjiTokens.blueSoft,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TermsOfServicePage()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            items: [
              _SettingsItem(
                icon: 'clean',
                label: '清理缓存',
                value: _cacheLabel,
                color: LianjiTokens.orange,
                bg: LianjiTokens.orangeSoft,
                onTap: _clearCache,
              ),
              _SettingsItem(
                icon: 'info',
                label: '关于链记',
                value: 'v$_version',
                color: LianjiTokens.blue,
                bg: LianjiTokens.blueSoft,
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: '链记',
                    applicationVersion: _version,
                    applicationLegalese: '© 链记 · 本地优先的学习收藏工具',
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.items});

  final List<_SettingsItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LianjiTokens.stroke),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            items[i],
            if (i < items.length - 1)
              Divider(height: 1, color: LianjiTokens.stroke.withValues(alpha: 0.6)),
          ],
        ],
      ),
    );
  }
}

class _SettingsItem extends StatelessWidget {
  const _SettingsItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
    this.value,
  });

  final String icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
              child: Center(child: LianjiHugeIcon(icon, size: 20, color: color)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: LianjiTokens.ink,
                ),
              ),
            ),
            if (value != null)
              Text(
                value!,
                style: TextStyle(color: LianjiTokens.mutedLight, fontWeight: FontWeight.w600),
              ),
            const SizedBox(width: 8),
            const LianjiHugeIcon('chevron', size: 20, color: Color(0xFFC8C2D0)),
          ],
        ),
      ),
    );
  }
}
