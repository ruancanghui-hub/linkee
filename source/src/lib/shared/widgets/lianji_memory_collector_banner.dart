import 'package:flutter/material.dart';

import '../theme/lianji_tokens.dart';
import '../theme/lianji_typography.dart';
import 'lianji_huge_icon.dart';
import 'lianji_pressable.dart';

/// 记忆收藏家 — 首页推广卡 + 详情介绍
class LianjiMemoryCollectorBanner extends StatelessWidget {
  const LianjiMemoryCollectorBanner({super.key});

  static const _tagline = '收藏美好记忆，点亮每一天';

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: () => _showIntroSheet(context),
      borderRadius: LianjiTokens.radiusLg,
      child: Container(
        height: 168,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(LianjiTokens.radiusLg),
          border: Border.all(color: LianjiTokens.stroke),
          boxShadow: LianjiTokens.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              LianjiAssets.bannerReference,
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
              errorBuilder: (_, __, ___) => Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      LianjiTokens.pinkSoft,
                      LianjiTokens.purpleSoft.withValues(alpha: 0.5),
                    ],
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.96),
                    Colors.white.withValues(alpha: 0.88),
                    Colors.white.withValues(alpha: 0.35),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.42, 0.68, 1.0],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShaderMask(
                    shaderCallback: (b) =>
                        LianjiTokens.titleGradient.createShader(b),
                    child: Text(
                      '记忆收藏家',
                      style: context.lianjiTitle1(color: Colors.white).copyWith(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _tagline,
                    style: context.lianjiSubhead(
                      color: LianjiTokens.purple,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF8FC0), Color(0xFFF55F9F)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: LianjiTokens.pinkDeep.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '了解更多',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(width: 4),
                            LianjiHugeIcon('arrow-right', size: 16, color: Colors.white),
                          ],
                        ),
                      ),
                      const Spacer(),
                      _PageDots(activeIndex: 0),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showIntroSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.82,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Color(0xFFFFFAFD),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: LianjiTokens.mutedLight.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    LianjiAssets.bannerReference,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                  ),
                ),
                const SizedBox(height: 20),
                ShaderMask(
                  shaderCallback: (b) =>
                      LianjiTokens.titleGradient.createShader(b),
                  child: Text(
                    '记忆收藏家',
                    style: context.lianjiDisplay(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _tagline,
                  style: context.lianjiSubhead(
                    color: LianjiTokens.purple,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 24),
                ...MemoryCollectorIntro.sections.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: _IntroSection(section: s),
                  ),
                ),
                LianjiPressable(
                  onTap: () => Navigator.of(ctx).pop(),
                  borderRadius: 14,
                  child: Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      color: LianjiTokens.pinkDeep,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '开始收藏',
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
        },
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.activeIndex});

  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final active = i == activeIndex;
        return Container(
          width: active ? 8 : 6,
          height: active ? 8 : 6,
          margin: const EdgeInsets.only(left: 5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active
                ? LianjiTokens.pinkDeep
                : LianjiTokens.mutedLight.withValues(alpha: 0.6),
          ),
        );
      }),
    );
  }
}

class _IntroSection extends StatelessWidget {
  const _IntroSection({required this.section});

  final MemoryCollectorSection section;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: section.tint.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: LianjiHugeIcon(section.icon, size: 20, color: section.tint),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              section.title,
              style: context.lianjiTitle2(
                color: LianjiTokens.ink,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          section.body,
          style: context.lianjiBody(color: LianjiTokens.muted),
        ),
      ],
    );
  }
}

class MemoryCollectorSection {
  const MemoryCollectorSection({
    required this.icon,
    required this.title,
    required this.body,
    required this.tint,
  });

  final String icon;
  final String title;
  final String body;
  final Color tint;
}

/// 链记 App 使用介绍文案
abstract final class MemoryCollectorIntro {
  static const sections = <MemoryCollectorSection>[
    MemoryCollectorSection(
      icon: 'heart',
      title: '谁是记忆收藏家？',
      tint: LianjiTokens.pinkDeep,
      body:
          '链记是你手机里的「记忆收藏家」。品牌 IP 链小记戴着彩虹护目镜、背着分类背包，'
          '帮你把散落在 B站、知乎、公众号、小红书等 App 里的链接与灵感，'
          '一件件收进云端小书房，不再让好内容躺在收藏夹里吃灰。',
    ),
    MemoryCollectorSection(
      icon: 'share',
      title: '三种方式，轻松收藏',
      tint: LianjiTokens.purple,
      body:
          '① 从其它 App「分享」到链记，进入审核收藏；'
          '② 复制链接后打开 App，首页会弹出审核弹窗；'
          '③ 点右下角 ＋ 手动粘贴链接，自动解析标题、简介与封面。'
          '没有封面时，会用四张品牌场景图随机做默认背景，链小记会陪在旁边。',
    ),
    MemoryCollectorSection(
      icon: 'route',
      title: '碎片与链路',
      tint: LianjiTokens.blue,
      body:
          '每一条收藏是一个「碎片」—— 视频、文章、笔记都可以。'
          '把相关碎片串成「链路」，就是一条主题学习路径。'
          '默认链路会自动收纳新收藏，你也可以创建自己的链路，拖拽排序节点。',
    ),
    MemoryCollectorSection(
      icon: 'book',
      title: '学习 · 搜索 · 回顾',
      tint: LianjiTokens.green,
      body:
          '在「学习」Tab 记录复习进度，标记未学 / 初学 / 复盘 / 已掌握；'
          '「搜索」随时找回碎片或链路；'
          '进入碎片详情可查看简介、加入链路、复制原链接。'
          '让收藏真正被消化，而不只是囤积。',
    ),
    MemoryCollectorSection(
      icon: 'grid',
      title: '分类与标签',
      tint: LianjiTokens.orange,
      body:
          '链小记的背包上有视频、知识、美食等分类按钮 —— 链记会自动识别来源平台，'
          '并为碎片打上标签。首页可按「全部 / 视频 / 知识」筛选，'
          '像整理手账一样，把数字生活过得井井有条。',
    ),
  ];
}
