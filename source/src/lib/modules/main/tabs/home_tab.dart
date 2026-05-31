import 'package:flutter/material.dart';

import '../../../shared/theme/lianji_layout.dart';
import '../../../shared/theme/lianji_tokens.dart';
import '../../../shared/theme/lianji_typography.dart';
import '../../../shared/widgets/lianji_hero.dart';
import '../../../shared/widgets/lianji_huge_icon.dart';
import '../../../shared/widgets/lianji_memory_card.dart';
import '../../../shared/widgets/lianji_pressable.dart';
import '../../../shared/widgets/lianji_search_pill.dart';
import '../../../shared/widgets/lianji_segmented.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  int _filterIndex = 0;
  final _favs = [true, true, false];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: context.lianjiPagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LianjiHeroSection(
            title: '链记',
            subtitle: 'Hi~ 今天想收藏什么呀?',
          ),
          const SizedBox(height: lianjiAppleSectionGap),
          const LianjiSearchPill(placeholder: '搜索你想收藏的内容...'),
          _buildPromoCard(context),
          const SizedBox(height: lianjiAppleSectionGap),
          LianjiChipBar(
            labels: const ['全部', '视频', '知识', '美食'],
            icons: const ['grid', 'play', 'book', 'burger'],
            selectedIndex: _filterIndex,
            onChanged: (i) => setState(() => _filterIndex = i),
            trailing: LianjiPressable(
              child: Container(
                width: context.ls(56),
                height: context.ls(52),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: const Color(0xFFEEE5EE),
                      width: context.ls(1),
                    ),
                  ),
                ),
                child: const LianjiHugeIcon(
                  'sliders',
                  size: 26,
                  color: Color(0xFF8F88AA),
                ),
              ),
            ),
          ),
          const SizedBox(height: lianjiAppleBlockGap),
          LianjiMemoryCard(
            kind: LianjiMemoryCardKind.video,
            typeIcon: 'play',
            typeLabel: '视频',
            typeColor: const Color(0xFF8F55E9),
            coverGradient: const [Color(0xFFE8D4FF), Color(0xFFC9A8F0)],
            title: '周末公园野餐 vlog｜和小仓鼠一起晒太阳',
            source: 'Bilibili',
            time: '今天 10:30',
            tags: const ['生活记录', '治愈', '可爱'],
            duration: '12:34',
            isFav: _favs[0],
            onFavToggle: () => setState(() => _favs[0] = !_favs[0]),
          ),
          const SizedBox(height: lianjiAppleBlockGap),
          LianjiMemoryCard(
            kind: LianjiMemoryCardKind.knowledge,
            typeIcon: 'book',
            typeLabel: '知识',
            typeColor: const Color(0xFF3DA84A),
            coverGradient: const [Color(0xFFE5F5E4), Color(0xFFB8E5B6)],
            title: '时间管理入门｜番茄钟工作法笔记',
            source: '小红书',
            time: '昨天 18:45',
            tags: const ['学习', '干货', '笔记'],
            isFav: _favs[1],
            onFavToggle: () => setState(() => _favs[1] = !_favs[1]),
          ),
          const SizedBox(height: lianjiAppleBlockGap),
          LianjiMemoryCard(
            kind: LianjiMemoryCardKind.food,
            typeIcon: 'burger',
            typeLabel: '美食',
            typeColor: const Color(0xFFF17616),
            coverGradient: const [Color(0xFFFFE8D0), Color(0xFFFFC89A)],
            title: '草莓奶油舒芙蕾｜零失败烘焙教程',
            source: '下厨房',
            time: '05-13 20:20',
            tags: const ['甜品', '烘焙', '教程'],
            isFav: _favs[2],
            onFavToggle: () => setState(() => _favs[2] = !_favs[2]),
          ),
          const SizedBox(height: lianjiAppleSectionGap),
        ],
      ),
    );
  }

  Widget _buildPromoCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: lianjiAppleSectionGap),
      padding: const EdgeInsets.all(lianjiAppleCardPadding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFFFFDAEA), Color(0xFFFFFFFF)],
        ),
        border: Border.all(color: const Color(0xFFE0E0E0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '记忆收藏家',
                style: context.lianjiTitle1(color: const Color(0xFFDA5AA9)),
              ),
              const SizedBox(height: 8),
              Text(
                '收藏美好记忆，点亮每一天',
                style: context.lianjiSubhead(
                  color: LianjiTokens.purple,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: lianjiAppleBlockGap),
              LianjiPressable(
                borderRadius: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF8FC0), Color(0xFFF55F9F)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('了解更多', style: context.lianjiButton(color: Colors.white)),
                      const SizedBox(width: 6),
                      const LianjiHugeIcon('chevron', size: 16, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            right: 4,
            bottom: 0,
            child: Image.asset(
              LianjiAssets.ipCard,
              width: 100,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
