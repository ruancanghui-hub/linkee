import 'package:flutter/material.dart';

import '../../../shared/theme/lianji_layout.dart';
import '../../../shared/theme/lianji_tokens.dart';
import '../../../shared/widgets/lianji_hero.dart';
import '../../../shared/widgets/lianji_huge_icon.dart';
import '../../../shared/widgets/lianji_pressable.dart';
import '../../../shared/widgets/lianji_search_pill.dart';
import '../../../shared/widgets/lianji_segmented.dart';

class SearchTab extends StatefulWidget {
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  int _segment = 0;
  int _catIndex = 0;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: context.lianjiPagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LianjiHeroSection(
            title: '搜索',
            ipOffsetY: -8,
            bottom: LianjiSegmentedControl(
              labels: const ['搜索', '归档'],
              selectedIndex: _segment,
              onChanged: (i) => setState(() => _segment = i),
            ),
          ),
          SizedBox(height: context.ls(16)),
          const LianjiSearchPill(placeholder: '搜索你想找的内容...'),
          Padding(
            padding: context.lsSymmetric(vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const LianjiHugeIcon('sparkles', size: 18, color: Color(0xFFE8A0E0)),
                SizedBox(width: context.ls(10)),
                Text(
                  '找找你的记忆碎片',
                  style: TextStyle(
                    fontSize: context.ls(24),
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFD879D6),
                  ),
                ),
                SizedBox(width: context.ls(10)),
                const LianjiHugeIcon('sparkles', size: 18, color: Color(0xFFE8A0E0)),
              ],
            ),
          ),
          _panel(
            context,
            title: '最近搜索',
            titleIcon: 'clock-fill',
            action: '清空',
            actionIcon: 'trash',
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: context.ls(12),
              crossAxisSpacing: context.ls(12),
              childAspectRatio: 3.2,
              children: ['彩虹链条', '野餐 vlog', '舒芙蕾', '番茄钟', '学习笔记']
                  .map((t) => _recentItem(context, t))
                  .toList(),
            ),
          ),
          SizedBox(height: context.ls(18)),
          _panel(
            context,
            title: '热门标签',
            titleIcon: 'fire',
            action: '换一批',
            actionIcon: 'refresh',
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: context.ls(12),
              crossAxisSpacing: context.ls(16),
              childAspectRatio: 3.4,
              children: [
                '学习笔记',
                '生活记录',
                '美食探店',
                '旅行 vlog',
                '读书笔记',
                '好物分享',
                '动画推荐',
                '科技资讯',
              ].asMap().entries.map((e) => _hotTag(context, e.value, e.key)).toList(),
            ),
          ),
          SizedBox(height: context.ls(18)),
          _panel(
            context,
            title: '智能分类',
            titleIcon: 'archive',
            action: '管理',
            child: Column(
              children: [
                Row(
                  children: List.generate(5, (i) {
                    final cats = [
                      ('视频', 'play', LianjiTokens.purple, const Color(0xFFEADCFF)),
                      ('知识', 'book', LianjiTokens.green, const Color(0xFFDFF3DF)),
                      ('美食', 'burger', LianjiTokens.orange, const Color(0xFFFFEAD8)),
                      ('网页', 'globe', LianjiTokens.blue, const Color(0xFFDCEEFF)),
                      ('图片', 'image', LianjiTokens.pinkDeep, const Color(0xFFFFE8F0)),
                    ];
                    final c = cats[i];
                    final active = _catIndex == i;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: i == 0 ? 0 : context.ls(10)),
                        child: LianjiPressable(
                          onTap: () => setState(() => _catIndex = i),
                          borderRadius: 16,
                          child: Container(
                            height: context.ls(72),
                            decoration: BoxDecoration(
                              color: active ? Colors.white : const Color(0xFFF5F0FE),
                              borderRadius: context.lsRadius(16),
                              border: active
                                  ? Border.all(color: const Color(0xFFE8DCFF))
                                  : null,
                              boxShadow: active
                                  ? [
                                      BoxShadow(
                                        color: const Color(0xFF8E63ED).withValues(alpha: 0.15),
                                        blurRadius: context.ls(12),
                                        offset: Offset(0, context.ls(4)),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: context.ls(36),
                                  height: context.ls(36),
                                  decoration: BoxDecoration(
                                    color: c.$4,
                                    borderRadius: context.lsRadius(12),
                                  ),
                                  child: Center(
                                    child: LianjiHugeIcon(c.$2, size: 20, color: c.$3),
                                  ),
                                ),
                                SizedBox(height: context.ls(6)),
                                Text(
                                  c.$1,
                                  style: TextStyle(
                                    fontSize: context.ls(16),
                                    fontWeight: FontWeight.w700,
                                    color: c.$3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                SizedBox(height: context.ls(18)),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: context.ls(14),
                  crossAxisSpacing: context.ls(14),
                  childAspectRatio: 1.55,
                  children: const [
                    _FolderTile(title: '学习资料', count: '128 条内容', icon: 'book', color: LianjiTokens.green, soft: LianjiTokens.greenSoft),
                    _FolderTile(title: '美食收藏', count: '86 条内容', icon: 'burger', color: LianjiTokens.orange, soft: LianjiTokens.orangeSoft),
                    _FolderTile(title: '生活记录', count: '156 条内容', icon: 'heart', color: LianjiTokens.pinkDeep, soft: LianjiTokens.pinkSoft),
                    _FolderTile(title: '视频剪辑', count: '64 条内容', icon: 'play', color: LianjiTokens.purple, soft: LianjiTokens.purpleSoft),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: context.ls(24)),
        ],
      ),
    );
  }

  Widget _panel(
    BuildContext context, {
    required String title,
    required String titleIcon,
    required Widget child,
    String? action,
    String? actionIcon,
  }) {
    return Container(
      width: double.infinity,
      padding: context.lsSymmetric(horizontal: 24, vertical: 24),
      decoration: BoxDecoration(
        color: LianjiTokens.panel,
        borderRadius: context.lsRadius(LianjiTokens.radiusMd),
        border: Border.all(color: LianjiTokens.stroke),
        boxShadow: context.lsCardShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LianjiHugeIcon(titleIcon, size: 26, color: LianjiTokens.pinkDeep),
              SizedBox(width: context.ls(10)),
              Text(
                title,
                style: TextStyle(
                  fontSize: context.ls(28),
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF2F2B52),
                ),
              ),
              const Spacer(),
              if (action != null)
                LianjiPressable(
                  child: Row(
                    children: [
                      if (actionIcon != null)
                        LianjiHugeIcon(actionIcon, size: 18, color: LianjiTokens.muted),
                      if (actionIcon != null) SizedBox(width: context.ls(6)),
                      Text(
                        action,
                        style: TextStyle(
                          color: LianjiTokens.muted,
                          fontWeight: FontWeight.w700,
                          fontSize: context.ls(17),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: context.ls(18)),
          child,
        ],
      ),
    );
  }

  Widget _recentItem(BuildContext context, String text) {
    return Container(
      height: context.ls(48),
      padding: context.lsSymmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F3FA),
        borderRadius: context.lsRadius(24),
      ),
      child: Row(
        children: [
          const LianjiHugeIcon('clock', size: 18, color: Color(0xFFB0A8C8)),
          SizedBox(width: context.ls(10)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: context.ls(17),
                fontWeight: FontWeight.w600,
                color: LianjiTokens.muted,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _hotTag(BuildContext context, String text, int index) {
    final styles = [
      (const Color(0xFFFFF2F7), const Color(0xFFFF4F93)),
      (const Color(0xFFF2EBFF), const Color(0xFF8E63ED)),
      (const Color(0xFFFFF4E9), const Color(0xFFFF7B15)),
      (const Color(0xFFECF8EE), const Color(0xFF3EB04C)),
    ];
    final s = styles[index % styles.length];
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: s.$1,
        borderRadius: context.lsRadius(14),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: context.ls(18),
          fontWeight: FontWeight.w700,
          color: s.$2,
        ),
      ),
    );
  }
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.soft,
  });

  final String title;
  final String count;
  final String icon;
  final Color color;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      borderRadius: 16,
      child: Container(
        padding: context.lsSymmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: context.lsRadius(16),
          border: Border.all(color: const Color(0xFFF0E7EF)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF62486E).withValues(alpha: 0.05),
              blurRadius: context.ls(12),
              offset: Offset(0, context.ls(4)),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: context.ls(56),
              height: context.ls(56),
              decoration: BoxDecoration(
                color: soft,
                borderRadius: context.lsRadius(14),
              ),
              child: Center(child: LianjiHugeIcon(icon, size: 24, color: color)),
            ),
            SizedBox(width: context.ls(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: context.ls(19),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const LianjiHugeIcon('more', size: 18, color: Color(0xFF9B94BB)),
                    ],
                  ),
                  SizedBox(height: context.ls(8)),
                  Container(
                    height: context.ls(6),
                    decoration: BoxDecoration(
                      borderRadius: context.lsRadius(4),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE8DFF5), Color(0xFFF0E8F8)],
                      ),
                    ),
                  ),
                  SizedBox(height: context.ls(6)),
                  Text(
                    count,
                    style: TextStyle(
                      fontSize: context.ls(15),
                      color: LianjiTokens.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
