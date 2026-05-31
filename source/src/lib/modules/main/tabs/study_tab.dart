import 'package:flutter/material.dart';

import '../../../shared/theme/lianji_layout.dart';
import '../../../shared/theme/lianji_tokens.dart';
import '../../../shared/widgets/lianji_hero.dart';
import '../../../shared/widgets/lianji_huge_icon.dart';
import '../../../shared/widgets/lianji_pressable.dart';

class StudyTab extends StatelessWidget {
  const StudyTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: context.lianjiPagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LianjiHeroSection(
            title: '学习',
            subtitle: '今天也来复习一下吧～',
            ipOffsetY: -8,
          ),
          _studyBanner(context),
          SizedBox(height: context.ls(18)),
          _panel(
            context,
            title: '学习进度',
            icon: 'book-fill',
            trailing: _ProgressLegend(),
            child: _ProgressGrid(),
          ),
          SizedBox(height: context.ls(18)),
          _panel(
            context,
            title: '学习记录',
            icon: 'book-fill',
            trailingText: '查看全部',
            child: const _StudyTimeline(),
          ),
          SizedBox(height: context.ls(18)),
          _panel(
            context,
            title: '学习心得',
            icon: 'heart',
            child: _notesInput(context),
          ),
          SizedBox(height: context.ls(24)),
        ],
      ),
    );
  }

  Widget _studyBanner(BuildContext context) {
    return Container(
      padding: context.lsSymmetric(horizontal: 22, vertical: 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xF2FFE6F1), Color(0xB3FFFFFF)],
        ),
        borderRadius: context.lsRadius(LianjiTokens.radiusLg),
        border: Border.all(color: LianjiTokens.stroke),
        boxShadow: context.lsCardShadow(),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: context.ls(140),
            height: context.ls(180),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE8D4FF), Color(0xFFC9A8F0)],
              ),
              borderRadius: context.lsRadius(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7D57B2).withValues(alpha: 0.2),
                  blurRadius: context.ls(18),
                  offset: Offset(0, context.ls(8)),
                ),
              ],
            ),
            child: Center(
              child: LianjiHugeIcon(
                'book-fill',
                size: 48,
                color: Colors.white.withValues(alpha: 0.95),
              ),
            ),
          ),
          SizedBox(width: context.ls(16)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '生活日记·可爱日常',
                        style: TextStyle(
                          fontSize: context.ls(28),
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFDA5AA9),
                        ),
                      ),
                    ),
                    LianjiHugeIcon('edit', size: 20, color: LianjiTokens.muted),
                  ],
                ),
                SizedBox(height: context.ls(6)),
                Text(
                  '共 128 条记忆',
                  style: TextStyle(
                    fontSize: context.ls(18),
                    fontWeight: FontWeight.w700,
                    color: LianjiTokens.purple,
                  ),
                ),
                SizedBox(height: context.ls(8)),
                Text(
                  '记录每一个可爱的瞬间',
                  style: TextStyle(
                    fontSize: context.ls(17),
                    color: const Color(0xFF8A597C),
                  ),
                ),
                SizedBox(height: context.ls(16)),
                LianjiPressable(
                  borderRadius: 26,
                  child: Container(
                    padding: context.lsSymmetric(horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF8FC0), Color(0xFFF55F9F)],
                      ),
                      borderRadius: context.lsRadius(26),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '继续学习',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: context.ls(20),
                          ),
                        ),
                        SizedBox(width: context.ls(8)),
                        const LianjiHugeIcon('play', size: 18, color: Colors.white),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: context.ls(8)),
          Image.asset(
            LianjiAssets.ipBanner,
            width: context.ls(120),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _notesInput(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: context.ls(130)),
          margin: context.lsOnly(top: 14),
          padding: context.lsOnly(left: 24, top: 22, right: 24, bottom: 22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFFAFA), Color(0xFFFFF4F6)],
            ),
            borderRadius: context.lsRadius(20),
            border: Border.all(color: const Color(0xFFF3D6DC)),
          ),
          child: Text(
            '写下今天的收获和感受吧～',
            style: TextStyle(
              fontSize: context.ls(20),
              fontWeight: FontWeight.w700,
              color: const Color(0xFFC5A7B0),
            ),
          ),
        ),
        Positioned(
          right: context.ls(100),
          bottom: context.ls(20),
          child: Container(
            width: context.ls(36),
            height: context.ls(36),
            decoration: BoxDecoration(
              color: LianjiTokens.pinkSoft,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: LianjiHugeIcon('pencil', size: 18, color: LianjiTokens.pinkDeep),
            ),
          ),
        ),
        Positioned(
          right: context.ls(12),
          bottom: 0,
          child: Image.asset(
            LianjiAssets.ipMini,
            width: context.ls(90),
            fit: BoxFit.contain,
          ),
        ),
      ],
    );
  }

  Widget _panel(
    BuildContext context, {
    required String title,
    required String icon,
    required Widget child,
    Widget? trailing,
    String? trailingText,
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LianjiHugeIcon(icon, size: 26, color: LianjiTokens.pinkDeep),
              SizedBox(width: context.ls(10)),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: context.ls(28),
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF2F2B52),
                  ),
                ),
              ),
              if (trailing != null) trailing,
              if (trailingText != null)
                Text(
                  trailingText,
                  style: TextStyle(
                    color: LianjiTokens.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: context.ls(17),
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
}

class _ProgressLegend extends StatelessWidget {
  const _ProgressLegend();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Color(0xFFCFCFD1), '未学习'),
      (Color(0xFF9466EE), '初学'),
      (Color(0xFFFF963C), '复盘'),
      (Color(0xFF63BF61), '已掌握'),
    ];
    return Wrap(
      spacing: context.ls(12),
      runSpacing: context.ls(6),
      children: items
          .map(
            (e) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: context.ls(12),
                  height: context.ls(12),
                  decoration: BoxDecoration(
                    color: e.$1,
                    borderRadius: context.lsRadius(4),
                  ),
                ),
                SizedBox(width: context.ls(6)),
                Text(
                  e.$2,
                  style: TextStyle(
                    fontSize: context.ls(13),
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF827B9F),
                  ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }
}

class _ProgressGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _progTile(context, '打开次数', '28', '本周 +6', 'book', LianjiTokens.blue)),
        SizedBox(width: context.ls(12)),
        Expanded(child: _progTile(context, '学习次数', '18', '本周 +4', 'timer', LianjiTokens.purple)),
        SizedBox(width: context.ls(12)),
        Expanded(child: _progTile(context, '最近学习', '10:30', '持续学习 5 天', 'heart', LianjiTokens.pinkDeep, smallNum: true)),
        SizedBox(width: context.ls(12)),
        Expanded(child: _ringTile(context)),
      ],
    );
  }

  Widget _progTile(
    BuildContext context,
    String label,
    String value,
    String hint,
    String icon,
    Color color, {
    bool smallNum = false,
  }) {
    return Container(
      constraints: BoxConstraints(minHeight: context.ls(200)),
      padding: context.lsSymmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: context.lsRadius(16),
        border: Border.all(color: const Color(0xFFEEE4EF)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: context.ls(44),
            height: context.ls(44),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Center(child: LianjiHugeIcon(icon, size: 22, color: color)),
          ),
          SizedBox(height: context.ls(10)),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.ls(16),
              fontWeight: FontWeight.w700,
              color: LianjiTokens.muted,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: context.ls(smallNum ? 28 : 36),
              fontWeight: FontWeight.w800,
              color: const Color(0xFF62557A),
            ),
          ),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.ls(14),
              fontWeight: FontWeight.w700,
              color: LianjiTokens.mutedLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ringTile(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: context.ls(200)),
      padding: context.lsSymmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: context.lsRadius(16),
        border: Border.all(color: const Color(0xFFEEE4EF)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: context.ls(96),
            height: context.ls(96),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                startAngle: -1.57,
                colors: [
                  const Color(0xFF9A69ED),
                  const Color(0xFF9A69ED),
                  const Color(0xFFF0E9F7),
                  const Color(0xFFF0E9F7),
                ],
                stops: const [0.0, 0.68, 0.68, 1.0],
              ),
            ),
            child: Center(
              child: Container(
                width: context.ls(52),
                height: context.ls(52),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '68%',
                  style: TextStyle(
                    fontSize: context.ls(26),
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF62557A),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: context.ls(8)),
          Text(
            '掌握进度',
            style: TextStyle(
              fontSize: context.ls(16),
              fontWeight: FontWeight.w700,
              color: LianjiTokens.muted,
            ),
          ),
          Text(
            '掌握中',
            style: TextStyle(
              fontSize: context.ls(14),
              fontWeight: FontWeight.w700,
              color: LianjiTokens.mutedLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudyTimeline extends StatelessWidget {
  const _StudyTimeline();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: context.ls(22),
          top: context.ls(28),
          bottom: context.ls(28),
          child: Container(
            width: context.ls(3),
            decoration: BoxDecoration(
              color: const Color(0xFFE5E0EE),
              borderRadius: context.lsRadius(2),
            ),
          ),
        ),
        Column(
          children: const [
            _TimelineRow(
              nodeColor: LianjiTokens.purple,
              nodeRing: Color(0xFFF1E7FF),
              iconBg: LianjiTokens.purple,
              icon: 'play',
              title: '学习了 5 条新记忆',
              pill: '初学',
              pillStyle: _PillStyle.learn,
              subtitle: '记住了「彩虹链的颜色顺序」等内容',
              time: '今天 10:30',
            ),
            _TimelineRow(
              nodeColor: LianjiTokens.orange,
              nodeRing: LianjiTokens.orangeSoft,
              iconBg: LianjiTokens.orange,
              icon: 'refresh',
              title: '复盘了 12 条记忆',
              pill: '复盘',
              pillStyle: _PillStyle.review,
              subtitle: '强化了「生日派对的细节」等内容',
              time: '昨天 19:45',
            ),
            _TimelineRow(
              nodeColor: LianjiTokens.green,
              nodeRing: LianjiTokens.greenSoft,
              iconBg: LianjiTokens.green,
              icon: 'check-circle',
              title: '掌握了 8 条记忆',
              pill: '已掌握',
              pillStyle: _PillStyle.done,
              subtitle: '「和小星星的第一次相遇」等内容',
              time: '05-13 20:20',
            ),
          ],
        ),
      ],
    );
  }
}

enum _PillStyle { learn, review, done }

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.nodeColor,
    required this.nodeRing,
    required this.iconBg,
    required this.icon,
    required this.title,
    required this.pill,
    required this.pillStyle,
    required this.subtitle,
    required this.time,
  });

  final Color nodeColor;
  final Color nodeRing;
  final Color iconBg;
  final String icon;
  final String title;
  final String pill;
  final _PillStyle pillStyle;
  final String subtitle;
  final String time;

  (Color bg, Color fg) get _pillColors => switch (pillStyle) {
        _PillStyle.learn => (const Color(0xFFEADCFF), const Color(0xFF8F55E9)),
        _PillStyle.review => (const Color(0xFFFFEAD8), const Color(0xFFF17616)),
        _PillStyle.done => (const Color(0xFFDFF3DF), const Color(0xFF3DA84A)),
      };

  @override
  Widget build(BuildContext context) {
    final pc = _pillColors;
    return Padding(
      padding: context.lsOnly(bottom: 12),
      child: LianjiPressable(
        borderRadius: 16,
        child: Container(
          padding: context.lsOnly(left: 8, top: 14, right: 16, bottom: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFBF7FF), Colors.white],
            ),
            borderRadius: context.lsRadius(16),
            border: Border.all(color: const Color(0xFFEEE4EF)),
          ),
          child: Row(
            children: [
              Container(
                width: context.ls(14),
                height: context.ls(14),
                margin: context.lsOnly(left: 16),
                decoration: BoxDecoration(
                  color: nodeColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: nodeRing,
                      blurRadius: 0,
                      spreadRadius: context.ls(6),
                    ),
                  ],
                ),
              ),
              SizedBox(width: context.ls(12)),
              Container(
                width: context.ls(52),
                height: context.ls(52),
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                child: Center(
                  child: LianjiHugeIcon(icon, size: 22, color: Colors.white),
                ),
              ),
              SizedBox(width: context.ls(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: title,
                        style: TextStyle(
                          fontSize: context.ls(20),
                          fontWeight: FontWeight.w800,
                          color: LianjiTokens.ink,
                        ),
                        children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Container(
                              margin: context.lsOnly(left: 6),
                              padding: context.lsSymmetric(horizontal: 10, vertical: 2),
                              decoration: BoxDecoration(
                                color: pc.$1,
                                borderRadius: context.lsRadius(10),
                              ),
                              child: Text(
                                pill,
                                style: TextStyle(
                                  fontSize: context.ls(13),
                                  fontWeight: FontWeight.w800,
                                  color: pc.$2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: context.ls(6)),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: context.ls(16),
                        color: LianjiTokens.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: context.ls(15),
                      fontWeight: FontWeight.w600,
                      color: LianjiTokens.mutedLight,
                    ),
                  ),
                  LianjiHugeIcon('chevron', size: 14, color: LianjiTokens.mutedLight),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
