import 'package:flutter/material.dart';

import '../../../shared/theme/lianji_layout.dart';
import '../../../shared/theme/lianji_tokens.dart';
import '../../../shared/widgets/lianji_hero.dart';
import '../../../shared/widgets/lianji_huge_icon.dart';
import '../../../shared/widgets/lianji_pressable.dart';

class MineTab extends StatelessWidget {
  const MineTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: lianjiTabScrollPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LianjiHeroSection(
            title: '我的',
            subtitle: 'Hi~ 欢迎回来!',
            imageAsset: LianjiAssets.ipTabProfile,
          ),
          _profileCard(context),
          SizedBox(height: context.ls(20)),
          _statsRow(context),
          SizedBox(height: context.ls(18)),
          _dataPanel(context),
          SizedBox(height: context.ls(16)),
          _checkinRow(context),
          SizedBox(height: context.ls(18)),
          _settingsList(context),
          SizedBox(height: context.ls(24)),
        ],
      ),
    );
  }

  Widget _profileCard(BuildContext context) {
    return Container(
      padding: context.lsSymmetric(horizontal: 22, vertical: 22),
      decoration: BoxDecoration(
        color: LianjiTokens.panel,
        borderRadius: context.lsRadius(LianjiTokens.radiusLg),
        border: Border.all(color: LianjiTokens.stroke),
        boxShadow: context.lsCardShadow(),
      ),
      child: Row(
        children: [
          Container(
            width: context.ls(120),
            height: context.ls(120),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: LianjiTokens.pinkSoft,
              border: Border.all(color: Colors.white, width: context.ls(4)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD577A3).withValues(alpha: 0.18),
                  blurRadius: context.ls(16),
                  offset: Offset(0, context.ls(6)),
                ),
              ],
            ),
            child: Center(
              child: LianjiHugeIcon(
                'user',
                size: context.ls(56),
                color: LianjiTokens.pinkDeep,
              ),
            ),
          ),
          SizedBox(width: context.ls(18)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: context.ls(8),
                  children: [
                    Text(
                      '小葵记',
                      style: TextStyle(
                        fontSize: context.ls(30),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    LianjiHugeIcon('edit', size: 20, color: LianjiTokens.muted),
                    const _LvBadge(),
                  ],
                ),
                SizedBox(height: context.ls(8)),
                Text(
                  '收藏美好记忆，点亮每一天 ✨',
                  style: TextStyle(
                    fontSize: context.ls(18),
                    fontWeight: FontWeight.w600,
                    color: LianjiTokens.purple,
                  ),
                ),
                SizedBox(height: context.ls(12)),
                Wrap(
                  spacing: context.ls(8),
                  runSpacing: context.ls(8),
                  children: const [
                    _TagChip(text: '加入 128 天', icon: 'calendar'),
                    _TagChip(text: '已收藏 256 条', icon: 'heart', pink: true),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: context.ls(48),
            height: context.ls(48),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF594169).withValues(alpha: 0.12),
                  blurRadius: context.ls(12),
                  offset: Offset(0, context.ls(4)),
                ),
              ],
            ),
            child: const Center(
              child: LianjiHugeIcon('chevron', size: 20, color: LianjiTokens.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsRow(BuildContext context) {
    const items = [
      ('总收藏', '256', '条内容', 'heart', LianjiTokens.pinkDeep, Color(0xFFFFF0F7)),
      ('累计学习', '128', '小时', 'book', LianjiTokens.purple, Color(0xFFF7F0FF)),
      ('连续记录', '28', '天', 'calendar', LianjiTokens.orange, Color(0xFFFFF6E9)),
      ('平台占比', '68%', '学习比例', 'pie-chart', LianjiTokens.blue, Color(0xFFEDF6FF)),
    ];
    return Row(
      children: items.map((e) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: e != items.first ? context.ls(12) : 0),
            child: LianjiPressable(
              borderRadius: LianjiTokens.radiusMd,
              child: Container(
                constraints: BoxConstraints(minHeight: context.ls(200)),
                padding: context.lsSymmetric(horizontal: 8, vertical: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [e.$6, Colors.white],
                  ),
                  borderRadius: context.lsRadius(LianjiTokens.radiusMd),
                  border: Border.all(color: const Color(0xFFF2DBE6)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF8A5275).withValues(alpha: 0.06),
                      blurRadius: context.ls(14),
                      offset: Offset(0, context.ls(6)),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: context.ls(48),
                      height: context.ls(48),
                      decoration: BoxDecoration(
                        color: e.$5.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: LianjiHugeIcon(e.$4, size: 22, color: e.$5),
                      ),
                    ),
                    SizedBox(height: context.ls(6)),
                    Text(
                      e.$1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: context.ls(17),
                        fontWeight: FontWeight.w700,
                        color: LianjiTokens.muted,
                      ),
                    ),
                    Text(
                      e.$2,
                      style: TextStyle(
                        fontSize: context.ls(36),
                        fontWeight: FontWeight.w800,
                        color: LianjiTokens.ink,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      e.$3,
                      style: TextStyle(
                        fontSize: context.ls(15),
                        fontWeight: FontWeight.w700,
                        color: LianjiTokens.mutedLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _dataPanel(BuildContext context) {
    return Container(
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
              const LianjiHugeIcon('chart', size: 26, color: LianjiTokens.pinkDeep),
              SizedBox(width: context.ls(10)),
              Text(
                '学习数据概览',
                style: TextStyle(
                  fontSize: context.ls(28),
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF2F2B52),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Text(
                    '近 7 天',
                    style: TextStyle(
                      color: LianjiTokens.muted,
                      fontWeight: FontWeight.w700,
                      fontSize: context.ls(17),
                    ),
                  ),
                  LianjiHugeIcon('chevron', size: 16, color: LianjiTokens.muted),
                ],
              ),
            ],
          ),
          SizedBox(height: context.ls(16)),
          Row(
            children: [
              Expanded(child: _lineChartCard(context)),
              SizedBox(width: context.ls(14)),
              Expanded(child: _donutCard(context)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _lineChartCard(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: context.ls(220)),
      padding: context.lsSymmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: context.lsRadius(16),
        border: Border.all(color: const Color(0xFFEEE4EF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '学习时长',
            style: TextStyle(
              color: const Color(0xFFA378EB),
              fontSize: context.ls(18),
              fontWeight: FontWeight.w700,
            ),
          ),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: context.ls(32),
                fontWeight: FontWeight.w800,
                color: const Color(0xFF62557A),
              ),
              children: [
                const TextSpan(text: '18.6 '),
                TextSpan(
                  text: '小时',
                  style: TextStyle(
                    fontSize: context.ls(18),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '较上周 +23%',
            style: TextStyle(
              color: const Color(0xFFF25F9A),
              fontWeight: FontWeight.w800,
              fontSize: context.ls(15),
            ),
          ),
          SizedBox(height: context.ls(12)),
          SizedBox(
            height: context.ls(60),
            child: CustomPaint(
              size: Size.infinite,
              painter: _MiniLineChartPainter(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _donutCard(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: context.ls(220)),
      padding: context.lsSymmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: context.lsRadius(16),
        border: Border.all(color: const Color(0xFFEEE4EF)),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '内容类型分布',
              style: TextStyle(
                color: const Color(0xFFA378EB),
                fontSize: context.ls(18),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(
            width: context.ls(100),
            height: context.ls(100),
            margin: context.lsSymmetric(vertical: 12),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: [
                  Color(0xFF9D70EE),
                  Color(0xFF9D70EE),
                  Color(0xFF97D18B),
                  Color(0xFF97D18B),
                  Color(0xFFFFB36D),
                  Color(0xFFFFB36D),
                  Color(0xFF9BC1FF),
                  Color(0xFF9BC1FF),
                ],
                stops: [0.0, 0.48, 0.48, 0.76, 0.76, 0.90, 0.90, 1.0],
              ),
            ),
            child: Center(
              child: Container(
                width: context.ls(52),
                height: context.ls(52),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              ),
            ),
          ),
          ...[
            ('视频 48%', const Color(0xFF9D70EE)),
            ('知识 28%', const Color(0xFF97D18B)),
            ('美食 14%', const Color(0xFFFFB36D)),
            ('其他 10%', const Color(0xFF9BC1FF)),
          ].map(
            (e) => Padding(
              padding: context.lsOnly(bottom: 4),
              child: Row(
                children: [
                  Container(
                    width: context.ls(10),
                    height: context.ls(10),
                    decoration: BoxDecoration(color: e.$2, shape: BoxShape.circle),
                  ),
                  SizedBox(width: context.ls(8)),
                  Text(
                    e.$1,
                    style: TextStyle(
                      fontSize: context.ls(14),
                      fontWeight: FontWeight.w700,
                      color: LianjiTokens.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _checkinRow(BuildContext context) {
    return Container(
      padding: context.lsSymmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF4DF), Colors.white],
        ),
        borderRadius: context.lsRadius(16),
        border: Border.all(color: const Color(0xFFF4D5AA)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '连续打卡',
                  style: TextStyle(
                    fontSize: context.ls(18),
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFF37622),
                  ),
                ),
                Text(
                  '已连续记录 28 天',
                  style: TextStyle(
                    fontSize: context.ls(14),
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFC98A4A),
                  ),
                ),
              ],
            ),
          ),
          ...List.generate(7, (i) {
            final done = i < 6;
            final today = i == 6;
            return Padding(
              padding: EdgeInsets.only(left: context.ls(8)),
              child: Container(
                width: context.ls(today ? 48 : 40),
                height: context.ls(today ? 48 : 40),
                decoration: BoxDecoration(
                  color: today
                      ? const Color(0xFFF26AA5)
                      : done
                          ? const Color(0xFFEE74B7)
                          : const Color(0xFFF5C4DC),
                  shape: BoxShape.circle,
                  border: today
                      ? Border.all(color: const Color(0xFFFFD4E6), width: context.ls(4))
                      : null,
                  boxShadow: today
                      ? [
                          BoxShadow(
                            color: const Color(0xFFF26AA5).withValues(alpha: 0.35),
                            blurRadius: context.ls(12),
                            offset: Offset(0, context.ls(4)),
                          ),
                        ]
                      : done
                          ? [
                              BoxShadow(
                                color: const Color(0xFFDC5B97).withValues(alpha: 0.2),
                                blurRadius: context.ls(10),
                              ),
                            ]
                          : null,
                ),
                child: Center(
                  child: done || today
                      ? LianjiHugeIcon(
                          today ? 'sparkles' : 'check',
                          size: today ? 20 : 18,
                          color: Colors.white,
                        )
                      : null,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _settingsList(BuildContext context) {
    const items = <Map<String, dynamic>>[
      {'icon': 'shield', 'label': '隐私设置', 'color': LianjiTokens.pinkDeep, 'bg': Color(0xFFFFE8F2)},
      {'icon': 'clean', 'label': '缓存清理', 'value': '128MB', 'color': LianjiTokens.purple, 'bg': Color(0xFFF0E8FF)},
      {'icon': 'share', 'label': '分享权限', 'color': LianjiTokens.green, 'bg': LianjiTokens.greenSoft},
      {'icon': 'shirt', 'label': '主题切换', 'value': '默认主题', 'color': LianjiTokens.orange, 'bg': LianjiTokens.orangeSoft},
      {'icon': 'info', 'label': '关于链记', 'value': '版本 1.2.0', 'color': LianjiTokens.blue, 'bg': LianjiTokens.blueSoft},
    ];
    return Container(
      padding: context.lsSymmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: LianjiTokens.panel,
        borderRadius: context.lsRadius(LianjiTokens.radiusMd),
        border: Border.all(color: LianjiTokens.stroke),
        boxShadow: context.lsCardShadow(),
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final item = entry.value;
          final last = entry.key == items.length - 1;
          return LianjiPressable(
            child: Container(
              constraints: BoxConstraints(minHeight: context.ls(64)),
              padding: context.lsSymmetric(vertical: 12),
              decoration: BoxDecoration(
                border: last
                    ? null
                    : Border(
                        bottom: BorderSide(
                          color: const Color(0xFFEEE5ED),
                          width: context.ls(1),
                        ),
                      ),
              ),
              child: Row(
                children: [
                  Container(
                    width: context.ls(40),
                    height: context.ls(40),
                    decoration: BoxDecoration(
                      color: item['bg'] as Color,
                      borderRadius: context.lsRadius(12),
                    ),
                    child: Center(
                      child: LianjiHugeIcon(
                        item['icon'] as String,
                        size: 20,
                        color: item['color'] as Color,
                      ),
                    ),
                  ),
                  SizedBox(width: context.ls(14)),
                  Expanded(
                    child: Text(
                      item['label'] as String,
                      style: TextStyle(
                        fontSize: context.ls(20),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF5C5678),
                      ),
                    ),
                  ),
                  if (item['value'] != null)
                    Text(
                      item['value'] as String,
                      style: TextStyle(
                        color: LianjiTokens.mutedLight,
                        fontSize: context.ls(16),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  SizedBox(width: context.ls(8)),
                  const LianjiHugeIcon('chevron', size: 20, color: Color(0xFFC8C2D0)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _LvBadge extends StatelessWidget {
  const _LvBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: context.lsSymmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFF9EC8), Color(0xFFF56AA2)],
        ),
        borderRadius: context.lsRadius(12),
      ),
      child: Text(
        'Lv.12',
        style: TextStyle(
          fontSize: context.ls(14),
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.text, required this.icon, this.pink = false});

  final String text;
  final String icon;
  final bool pink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: context.lsSymmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: pink ? LianjiTokens.pinkSoft : LianjiTokens.purpleSoft,
        borderRadius: context.lsRadius(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LianjiHugeIcon(
            icon,
            size: 14,
            color: pink ? LianjiTokens.pinkDeep : const Color(0xFF8D6FEB),
          ),
          SizedBox(width: context.ls(6)),
          Text(
            text,
            style: TextStyle(
              fontSize: context.ls(15),
              fontWeight: FontWeight.w700,
              color: pink ? const Color(0xFFEF5E98) : const Color(0xFF8D6FEB),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniLineChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Path()
      ..moveTo(0, size.height * 0.8)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.2, size.width * 0.5, size.height * 0.45)
      ..quadraticBezierTo(size.width * 0.75, size.height * 0.7, size.width, size.height * 0.25)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = const Color(0x24F46DA5));

    final line = Path()
      ..moveTo(0, size.height * 0.8)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.2, size.width * 0.5, size.height * 0.45)
      ..quadraticBezierTo(size.width * 0.75, size.height * 0.7, size.width, size.height * 0.25);
    canvas.drawPath(
      line,
      Paint()
        ..color = const Color(0xFFF36DA5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
