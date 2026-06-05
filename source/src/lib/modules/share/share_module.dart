import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../core/services/incoming_share_coordinator.dart';
import '../../core/services/link_metadata_service.dart';
import '../../domain/models/fragment.dart';
import '../../domain/models/platform.dart';
import '../../shared/theme/lianji_tokens.dart';
import '../../shared/utils/my_utils.dart';
import '../../shared/widgets/lianji_fragment_cover.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../shared/widgets/lianji_pressable.dart';
import 'share_review_page.dart';
import 'share_save_controller.dart';
import 'share_save_sheet.dart';

class ShareModule extends Module {
  @override
  void binds(i) {
    i.add(ShareSaveController.new);
  }

  @override
  void routes(r) {
    r.child('/review', child: (_) => const ShareReviewPage());
    r.child('/sheet', child: (_) => const ShareSaveSheet());
    r.child('/add', child: (_) => const _QuickAddPage());
  }
}

/// 快速添加页面
class _QuickAddPage extends StatefulWidget {
  const _QuickAddPage();

  @override
  State<_QuickAddPage> createState() => _QuickAddPageState();
}

class _QuickAddPageState extends State<_QuickAddPage> {
  final _urlController = TextEditingController();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _tagController = TextEditingController();
  final _metadata = LinkMetadataService();
  Timer? _parseDebounce;
  String? _coverUrl;
  bool _isLoading = false;
  bool _isParsing = false;
  bool _showDetailForm = false;

  @override
  void initState() {
    super.initState();
    _urlController.addListener(_onUrlChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final url = Modular.args.queryParams['url'];
      if (url != null && url.isNotEmpty) {
        _urlController.text = url;
        _parseUrl();
      }
    });
  }

  void _onUrlChanged() {
    _parseDebounce?.cancel();
    _parseDebounce = Timer(const Duration(milliseconds: 700), () {
      final url = _urlController.text.trim();
      if (url.startsWith('http')) _parseUrl();
    });
  }

  @override
  void dispose() {
    _parseDebounce?.cancel();
    _urlController.removeListener(_onUrlChanged);
    _urlController.dispose();
    _titleController.dispose();
    _descController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const LianjiHugeIcon('close', size: 22, color: LianjiTokens.ink),
          onPressed: () => Modular.to.pop(),
        ),
        title: const Text(
          '添加碎片',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 链接输入
            _buildSectionTitle('链接'),
            const SizedBox(height: 8),
            TextField(
              controller: _urlController,
              decoration: InputDecoration(
                hintText: '粘贴链接，支持 B站/知乎/小红书/公众号…',
                suffixIcon: _isParsing
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        icon: const LianjiHugeIcon('refresh', size: 20, color: LianjiTokens.muted),
                        onPressed: _parseUrl,
                      ),
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 14, right: 8),
                  child: LianjiHugeIcon('link', size: 20, color: LianjiTokens.muted),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.stroke),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.stroke),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.pinkDeep, width: 1.5),
                ),
              ),
              style: const TextStyle(fontSize: 15),
              keyboardType: TextInputType.url,
              onSubmitted: (_) => _parseUrl(),
            ),
            const SizedBox(height: 20),

            // 解析结果预览（如果有）
            if (_showDetailForm) ...[
              _buildParsedPreview(),
              const SizedBox(height: 20),
            ],

            // 标题
            _buildSectionTitle('标题'),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: '自动解析或手动输入',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.stroke),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.stroke),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.pinkDeep, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 简介
            _buildSectionTitle('简介（可选）'),
            const SizedBox(height: 8),
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: '简单描述一下这个内容…',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.stroke),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.stroke),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.pinkDeep, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 标签
            _buildSectionTitle('标签（可选）'),
            const SizedBox(height: 8),
            TextField(
              controller: _tagController,
              decoration: InputDecoration(
                hintText: '添加标签，多个用逗号分隔',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.stroke),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.stroke),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: LianjiTokens.pinkDeep, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // 保存按钮
            _SaveButton(
              isLoading: _isLoading,
              onSave: _handleSave,
            ),
            const SizedBox(height: 16),

            // 加入链路按钮
            OutlinedButton(
              onPressed: _handleSave,
              style: OutlinedButton.styleFrom(
                foregroundColor: LianjiTokens.pinkDeep,
                side: BorderSide(color: LianjiTokens.pinkDeep),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  LianjiHugeIcon('route', size: 18, color: LianjiTokens.pinkDeep),
                  SizedBox(width: 8),
                  Text('保存并加入链路'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: LianjiTokens.ink,
      ),
    );
  }

  Widget _buildParsedPreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: LianjiTokens.pinkSoft.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LianjiTokens.pink.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          LianjiFragmentCover(
            coverUrl: _coverUrl,
            referer: _urlController.text.trim(),
            seedKey: _urlController.text.trim(),
            platform: Platform.fromUrl(_urlController.text).name,
            width: FragmentCoverSize.compact.width,
            height: FragmentCoverSize.compact.height,
            borderRadius: 10,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '链接解析成功',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: LianjiTokens.ink,
                  ),
                ),
                Text(
                  _titleController.text.isNotEmpty
                      ? _titleController.text
                      : (_urlController.text.length > 30
                          ? '${_urlController.text.substring(0, 30)}...'
                          : _urlController.text),
                  style: TextStyle(fontSize: 12, color: LianjiTokens.muted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _parseUrl() async {
    final url = _urlController.text.trim();
    if (url.isEmpty || !url.startsWith('http')) return;

    setState(() => _isParsing = true);
    try {
      final meta = await _metadata.resolve(url);
      if (!mounted) return;
      _titleController.text = meta.title;
      _descController.text = meta.description ?? '';
      _tagController.text = _inferTag(url, meta.platform);
      _coverUrl = meta.coverUrl;
      setState(() => _showDetailForm = true);
    } catch (_) {
      if (!mounted) return;
      _titleController.text = LinkMetadataService.fallbackTitleFor(url);
      _descController.text = '';
      _tagController.text = Platform.fromUrl(url).displayName;
      _coverUrl = null;
      setState(() => _showDetailForm = true);
    } finally {
      if (mounted) setState(() => _isParsing = false);
    }
  }

  String _inferTag(String url, Platform platform) {
    if (url.contains('bilibili')) return '视频';
    if (url.contains('zhihu') || url.contains('weixin')) return '知识';
    if (url.contains('weibo')) return '资讯';
    return platform.displayName;
  }

  Future<void> _handleSave() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      _showToast('请先粘贴链接');
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      await _parseUrl();
    }
    if (_titleController.text.trim().isEmpty) {
      _showToast('无法解析标题，请手动填写');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final saveC = Modular.get<ShareSaveController>();
      final platform = Platform.fromUrl(url);
      final tagText = _tagController.text.trim();
      final tags = <String>[];
      if (tagText.isNotEmpty) {
        for (final t in tagText.split(RegExp(r'[,，]'))) {
          final tag = t.trim();
          if (tag.isNotEmpty) tags.add(tag);
        }
      }
      saveC.url.value = url;
      saveC.setEditTitle(_titleController.text.trim());
      saveC.setEditDescription(_descController.text.trim());
      saveC.tags.clear();
      saveC.tags.addAll(tags);
      saveC.parsedFragment.value = Fragment.create(
        url: url,
        title: _titleController.text.trim(),
        description: _descController.text.trim().isEmpty
            ? null
            : _descController.text.trim(),
        coverUrl: _coverUrl,
        platform: platform,
        tags: tags.isNotEmpty ? tags : [_inferTag(url, platform)],
      );
      final ok = await saveC.confirmSave();
      if (!mounted) return;
      if (ok) {
        Modular.to.pop();
        IncomingShareCoordinator.instance.notifyRefreshed();
      } else {
        _showToast(saveC.errorMessage.value.isNotEmpty
            ? saveC.errorMessage.value
            : '保存失败');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showToast(String msg) {
    MyUtils.showToast(msg);
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.isLoading, required this.onSave});

  final bool isLoading;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: isLoading ? null : onSave,
      borderRadius: 16,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: isLoading ? LianjiTokens.pinkDeep.withValues(alpha: 0.4) : LianjiTokens.pinkDeep,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isLoading ? null : [
            BoxShadow(
              color: LianjiTokens.pinkDeep.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  '保存碎片',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}

/// 从外部唤起分享保存弹窗
///
/// ```dart
/// Get.bottomSheet(
///   const ShareSaveSheetWrapper(),
///   isScrollControlled: true,
///   backgroundColor: Colors.transparent,
/// );
/// ```
///
/// 或通过路由：
/// ```dart
/// Modular.to.pushNamed('/share/sheet?url=...');
/// ```
class ShareSheetRoute extends StatelessWidget {
  const ShareSheetRoute({super.key});

  @override
  Widget build(BuildContext context) {
    return const ShareSaveSheet();
  }
}
