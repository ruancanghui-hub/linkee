import 'package:flutter/material.dart';

import '../theme/lianji_tokens.dart';
import '../theme/lianji_typography.dart';
import 'lianji_huge_icon.dart';
import 'lianji_pressable.dart';

/// 碎片 / 链路切换（Apple 风固定 pt，不随 853 设计稿缩放）
class LianjiSegmentedControl extends StatelessWidget {
  const LianjiSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  static const _height = 52.0;
  static const _fontSize = LianjiTypography.title2;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: _height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDED2E4)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6C4F78).withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = i == selectedIndex;
          return Expanded(
            child: LianjiPressable(
              onTap: () => onChanged(i),
              borderRadius: 11,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: const Color(0xFFB47697).withValues(alpha: 0.14),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: _fontSize,
                    height: 28 / _fontSize,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: active ? LianjiTokens.pinkDeep : const Color(0xFF625B83),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// 分类筛选 Chip 栏（Apple 风固定 pt）
class LianjiChipBar extends StatelessWidget {
  const LianjiChipBar({
    super.key,
    required this.labels,
    required this.icons,
    required this.selectedIndex,
    required this.onChanged,
    this.trailing,
  });

  final List<String> labels;
  final List<String> icons;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final Widget? trailing;

  static const _chipFontSize = LianjiTypography.body;
  static const _iconSize = 18.0;
  static const _chipHeight = 44.0;
  static const _barHeight = _chipHeight + 20; // vertical padding 10 + 10

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _barHeight,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: LianjiTokens.panel,
        borderRadius: BorderRadius.circular(LianjiTokens.radiusLg),
        border: Border.all(color: LianjiTokens.stroke),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF744C70).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: _chipHeight,
              child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: labels.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final active = i == selectedIndex;
                return LianjiPressable(
                  onTap: () => onChanged(i),
                  borderRadius: 22,
                  child: Container(
                    height: _chipHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: active
                          ? LianjiTokens.pinkSoft
                          : Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: active
                            ? const Color(0xFFFFC8DC)
                            : const Color(0xFFEEE5EF),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LianjiHugeIcon(
                          icons[i],
                          size: _iconSize,
                          color: active
                              ? LianjiTokens.pinkDeep
                              : LianjiTokens.muted,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: _chipFontSize,
                            height: 22 / _chipFontSize,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.1,
                            color: active
                                ? LianjiTokens.pinkDeep
                                : LianjiTokens.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
