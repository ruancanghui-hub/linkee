import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';

import '../../core/services/feedback_local_store.dart';
import '../../shared/theme/lianji_tokens.dart';
import '../../shared/utils/my_utils.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../shared/widgets/lianji_pressable.dart';

/// 链记 · 意见反馈（本地保存，Lianji 风格）
class LianjiFeedbackPage extends StatefulWidget {
  const LianjiFeedbackPage({super.key});

  @override
  State<LianjiFeedbackPage> createState() => _LianjiFeedbackPageState();
}

class _LianjiFeedbackPageState extends State<LianjiFeedbackPage> {
  static const _categories = [
    ('feature', '功能建议', 'lightbulb'),
    ('bug', '问题反馈', 'bug'),
    ('content', '链接与内容', 'link'),
    ('other', '其他', 'message'),
  ];

  var _categoryKey = _categories.first.$1;
  final _contentCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  static const _contentMax = 2000;
  var _submitting = false;
  var _historyCount = 0;

  @override
  void initState() {
    super.initState();
    _loadHistoryCount();
  }

  Future<void> _loadHistoryCount() async {
    final list = await FeedbackLocalStore.loadAll();
    if (mounted) setState(() => _historyCount = list.length);
  }

  @override
  void dispose() {
    _contentCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _contentCtrl.text.trim();
    if (text.isEmpty) {
      MyUtils.showToast('请填写反馈内容');
      return;
    }
    if (text.length > _contentMax) {
      MyUtils.showToast('内容不超过 $_contentMax 字');
      return;
    }

    setState(() => _submitting = true);
    try {
      var body = text;
      final contact = _contactCtrl.text.trim();
      if (contact.isNotEmpty) {
        body = '$text\n\n【联系方式】$contact';
      }
      String version = '1.3.5';
      try {
        version = (await PackageInfo.fromPlatform()).version;
      } catch (_) {}

      await FeedbackLocalStore.append(
        id: const Uuid().v4(),
        category: _categoryKey,
        content: '【链记 v$version】\n$body',
        createdAt: DateTime.now(),
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      MyUtils.showToast('感谢反馈，已保存到本机');
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF2F2F7),
        elevation: 0,
        foregroundColor: LianjiTokens.ink,
        title: const Text(
          '意见反馈',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: LianjiTokens.pinkSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LianjiHugeIcon('message', size: 22, color: LianjiTokens.pinkDeep),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '你的建议会帮助我们改进链记。反馈将保存在本机（${_historyCount} 条历史），我们不会自动上传到服务器。',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: LianjiTokens.ink.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            '反馈类型',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: LianjiTokens.muted,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _categories.map((c) {
              final active = _categoryKey == c.$1;
              return LianjiPressable(
                onTap: () => setState(() => _categoryKey = c.$1),
                borderRadius: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: active ? LianjiTokens.pinkSoft : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: active ? LianjiTokens.pinkDeep : const Color(0xFFE5E5EA),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LianjiHugeIcon(c.$3, size: 16, color: active ? LianjiTokens.pinkDeep : LianjiTokens.muted),
                      const SizedBox(width: 6),
                      Text(
                        c.$2,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: active ? LianjiTokens.pinkDeep : LianjiTokens.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          const Text(
            '详细描述',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: LianjiTokens.muted,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _contentCtrl,
            maxLines: 8,
            maxLength: _contentMax,
            decoration: InputDecoration(
              hintText: '请描述你的想法、遇到的问题或期望的功能…',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '联系方式（选填）',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: LianjiTokens.muted,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _contactCtrl,
            decoration: InputDecoration(
              hintText: '邮箱 / 微信，方便我们回复你',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 24),
          LianjiPressable(
            onTap: _submitting ? null : _submit,
            borderRadius: 14,
            child: Container(
              width: double.infinity,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: LianjiTokens.pinkDeep,
                borderRadius: BorderRadius.circular(14),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text(
                      '提交反馈',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
