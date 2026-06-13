import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../core/services/collector_progress_service.dart';
import '../../domain/models/fragment.dart';
import '../../shared/theme/lianji_tokens.dart';
import '../../shared/widgets/lianji_fragment_cover.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../shared/widgets/collector_save_celebration.dart';
import '../../shared/widgets/lianji_pressable.dart';
import 'share_save_controller.dart';

/// 审核收藏预览卡片
class ShareReviewPreviewCard extends StatelessWidget {
  const ShareReviewPreviewCard({
    super.key,
    required this.fragment,
    required this.url,
    this.fallbackImagePath,
  });

  final Fragment fragment;
  final String url;
  final String? fallbackImagePath;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LianjiTokens.stroke),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LianjiFragmentCover.forFragment(
            fragment,
            size: FragmentCoverSize.preview,
            fallbackImagePath: fallbackImagePath,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fragment.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: LianjiTokens.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  fragment.platform.displayName,
                  style: TextStyle(fontSize: 13, color: LianjiTokens.muted),
                ),
                if (fragment.description != null &&
                    fragment.description!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    fragment.description!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: LianjiTokens.ink.withValues(alpha: 0.75),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: LianjiTokens.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 审核收藏主体（全屏页 / 底部 Sheet 共用）
class ShareReviewBody extends StatelessWidget {
  const ShareReviewBody({super.key, required this.c});

  final ShareSaveController c;

  @override
  Widget build(BuildContext context) {
    return Obx(() => _buildForState(context, c.parseState.value));
  }

  Widget _buildForState(BuildContext context, ParseState state) {
    switch (state) {
      case ParseState.loading:
        return const ShareReviewLoadingBody();
      case ParseState.success:
        return ShareReviewSuccessBody(c: c);
      case ParseState.failed:
        return ShareReviewFailedBody(c: c);
      case ParseState.alreadyExists:
        return ShareReviewExistsBody(c: c);
      case ParseState.saved:
        return ShareReviewSavedBody(c: c);
    }
  }
}

/// 识别置信度不足时提示用户核对标题与封面。
class ShareReviewIncompleteBanner extends StatelessWidget {
  const ShareReviewIncompleteBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFD666)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 20, color: Colors.amber.shade800),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '识别不完整，请核对后再收藏',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: LianjiTokens.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '标题或封面可能未从链接自动获取，可点击下方编辑补充。',
                  style: TextStyle(
                    fontSize: 12,
                    color: LianjiTokens.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ShareReviewLoadingBody extends StatelessWidget {
  const ShareReviewLoadingBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: LianjiTokens.pinkDeep),
            SizedBox(height: 20),
            Text(
              '正在识别标题与简介…',
              style: TextStyle(fontSize: 16, color: LianjiTokens.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class ShareReviewSuccessBody extends StatelessWidget {
  const ShareReviewSuccessBody({super.key, required this.c});

  final ShareSaveController c;

  @override
  Widget build(BuildContext context) {
    final fragment = c.parsedFragment.value!;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ShareTargetChainCard(c: c),
        const SizedBox(height: 12),
        Obx(() {
          if (!c.metadataNeedsReview.value) return const SizedBox.shrink();
          return const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: ShareReviewIncompleteBanner(),
          );
        }),
        ShareReviewPreviewCard(
          fragment: fragment,
          url: c.url.value,
          fallbackImagePath: c.sourceImagePath.value,
        ),
        if (c.ocrPreview.value.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: LianjiTokens.pinkSoft.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: LianjiTokens.stroke),
            ),
            child: Text(
              '图片识别预览（可手动修改）\n${c.ocrPreview.value}',
              style: TextStyle(fontSize: 12, color: LianjiTokens.muted),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Obx(() {
          if (!c.showEditForm.value) {
            return LianjiPressable(
              onTap: c.toggleEditForm,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LianjiHugeIcon('edit', size: 18, color: LianjiTokens.pinkDeep),
                  const SizedBox(width: 6),
                  Text(
                    '需要修改？点此编辑',
                    style: TextStyle(
                      fontSize: 14,
                      color: LianjiTokens.pinkDeep,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }
          return ShareReviewEditForm(c: c);
        }),
      ],
    );
  }
}

class ShareReviewFailedBody extends StatelessWidget {
  const ShareReviewFailedBody({super.key, required this.c});

  final ShareSaveController c;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ShareTargetChainCard(c: c),
        const SizedBox(height: 12),
        Text(
          '未能自动识别页面信息，将使用默认标题保存',
          style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
        ),
        const SizedBox(height: 12),
        if (c.url.value.trim().isNotEmpty)
          Text(c.url.value, style: TextStyle(fontSize: 13, color: LianjiTokens.ink)),
        if (c.sourceText.value.trim().isNotEmpty)
          Text(
            c.sourceText.value,
            style: TextStyle(fontSize: 13, color: LianjiTokens.ink),
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
          ),
        const SizedBox(height: 16),
        ShareReviewEditForm(c: c),
      ],
    );
  }
}

class ShareReviewExistsBody extends StatelessWidget {
  const ShareReviewExistsBody({super.key, required this.c});

  final ShareSaveController c;

  @override
  Widget build(BuildContext context) {
    final f = c.existingFragment.value!;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ShareTargetChainCard(c: c),
        const SizedBox(height: 12),
        const Text(
          '这条链接已在收藏中',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: LianjiTokens.ink,
          ),
        ),
        const SizedBox(height: 16),
        ShareReviewPreviewCard(
          fragment: f,
          url: f.url,
          fallbackImagePath: c.sourceImagePath.value,
        ),
        const SizedBox(height: 12),
        LianjiPressable(
          onTap: () => Modular.to.pushNamed('/share/add?url=${Uri.encodeComponent(f.url)}'),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LianjiHugeIcon('add-circle', size: 18, color: LianjiTokens.pinkDeep),
              const SizedBox(width: 6),
              Text(
                '需要自定义？改用手动添加',
                style: TextStyle(
                  fontSize: 14,
                  color: LianjiTokens.pinkDeep,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ShareTargetChainCard extends StatelessWidget {
  const ShareTargetChainCard({super.key, required this.c});

  final ShareSaveController c;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final hasChains = c.chains.isNotEmpty;
      return LianjiPressable(
        onTap: hasChains ? () => _showChainPicker(context) : null,
        borderRadius: 12,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: LianjiTokens.stroke),
          ),
          child: Row(
            children: [
              LianjiHugeIcon('route', size: 18, color: LianjiTokens.pinkDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '保存到链路：${c.selectedChainTitle.value.isEmpty ? c.defaultChainTitle.value : c.selectedChainTitle.value}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: LianjiTokens.ink,
                  ),
                ),
              ),
              if (hasChains)
                const LianjiHugeIcon('chevron-right', size: 16, color: LianjiTokens.muted),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _showChainPicker(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return SafeArea(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            itemCount: c.chains.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final chain = c.chains[i];
              final selected = chain.id == c.selectedChainId.value;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(chain.title),
                trailing: selected
                    ? const LianjiHugeIcon('check', size: 18, color: LianjiTokens.pinkDeep)
                    : null,
                onTap: () {
                  c.selectChain(chain);
                  Navigator.of(context).pop();
                },
              );
            },
          ),
        );
      },
    );
  }
}

class ShareReviewSavedBody extends StatelessWidget {
  const ShareReviewSavedBody({super.key, required this.c});

  final ShareSaveController c;

  @override
  Widget build(BuildContext context) {
    final reward = c.lastSaveReward.value;
    if (reward != null && reward.xpGained > 0) {
      return FutureBuilder(
        future: Get.isRegistered<CollectorProgressService>()
            ? Get.find<CollectorProgressService>().load()
            : null,
        builder: (context, snap) {
          return CollectorSaveCelebration(
            reward: reward,
            reduceMotion: snap.data?.reduceCelebration ?? false,
            onDone: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                Modular.to.navigate('/main/');
              }
            },
          );
        },
      );
    }
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const LianjiHugeIcon('check', size: 48, color: LianjiTokens.pinkDeep),
          const SizedBox(height: 16),
          const Text(
            '收藏成功',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                Modular.to.navigate('/main/');
              }
            },
            child: const Text('完成'),
          ),
        ],
      ),
    );
  }
}

class ShareReviewEditForm extends StatefulWidget {
  const ShareReviewEditForm({super.key, required this.c});

  final ShareSaveController c;

  @override
  State<ShareReviewEditForm> createState() => _ShareReviewEditFormState();
}

class _ShareReviewEditFormState extends State<ShareReviewEditForm> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.c.editTitle.value);
    _descCtrl = TextEditingController(text: widget.c.editDescription.value);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _titleCtrl,
          onChanged: widget.c.setEditTitle,
          decoration: const InputDecoration(
            labelText: '标题',
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _descCtrl,
          onChanged: widget.c.setEditDescription,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: '简介',
            filled: true,
            fillColor: Colors.white,
          ),
        ),
      ],
    );
  }
}

class ShareReviewPrimaryButton extends StatelessWidget {
  const ShareReviewPrimaryButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onTap,
  });

  final String label;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: loading ? null : onTap,
      borderRadius: 14,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: LianjiTokens.pinkDeep,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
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

/// 审核收藏底部操作栏
class ShareReviewBottomBar extends StatelessWidget {
  const ShareReviewBottomBar({
    super.key,
    required this.c,
    required this.onConfirm,
    this.onViewExisting,
  });

  final ShareSaveController c;
  final Future<void> Function() onConfirm;
  final VoidCallback? onViewExisting;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final state = c.parseState.value;
      if (state == ParseState.loading || state == ParseState.saved) {
        return const SizedBox.shrink();
      }
      if (state == ParseState.alreadyExists) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: ShareReviewPrimaryButton(
              label: '添加到链路',
              loading: c.isSaving.value,
              onTap: () => onConfirm(),
            ),
          ),
        );
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state == ParseState.success || state == ParseState.failed)
                Text(
                  '将保存到链路「${c.selectedChainTitle.value.isEmpty ? c.defaultChainTitle.value : c.selectedChainTitle.value}」',
                  style: TextStyle(fontSize: 13, color: LianjiTokens.muted),
                ),
              const SizedBox(height: 8),
              ShareReviewPrimaryButton(
                label: state == ParseState.failed ? '仍要收藏' : '确认收藏',
                loading: c.isSaving.value,
                onTap: () => onConfirm(),
              ),
            ],
          ),
        ),
      );
    });
  }
}

/// 在首页弹出审核收藏底部 Sheet
Future<void> showShareReviewBottomSheet(
  BuildContext context, {
  required String url,
  VoidCallback? onDismiss,
}) async {
  final c = Modular.get<ShareSaveController>();
  c.initWithUrl(url);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (_, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF5F5F7),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: LianjiTokens.mutedLight.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '检测到链接，要收藏吗？',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: LianjiTokens.ink,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const LianjiHugeIcon(
                          'close',
                          size: 22,
                          color: LianjiTokens.muted,
                        ),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ShareReviewBody(c: c),
                ),
                ShareReviewBottomBar(
                  c: c,
                  onConfirm: () async {
                    final ok = await c.confirmSave();
                    if (!sheetContext.mounted) return;
                    if (ok) {
                      Navigator.of(sheetContext).pop();
                    } else if (c.errorMessage.value.isNotEmpty) {
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        SnackBar(content: Text(c.errorMessage.value)),
                      );
                    }
                  },
                  onViewExisting: () {
                    final id = c.existingFragment.value?.id;
                    Navigator.of(sheetContext).pop();
                    if (id != null) {
                      Modular.to.pushNamed('/fragment/$id');
                    }
                  },
                ),
              ],
            ),
          );
        },
      );
    },
  );

  onDismiss?.call();
}
