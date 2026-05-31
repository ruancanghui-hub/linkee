import 'package:flutter/material.dart';

import '../theme/lianji_layout.dart';
import '../theme/lianji_tokens.dart';
import 'lianji_huge_icon.dart';
import 'lianji_pressable.dart';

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

  @override
  Widget build(BuildContext context) {
    return Container(
      width: context.ls(320),
      height: context.ls(64),
      padding: context.lsSymmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: context.lsRadius(32),
        border: Border.all(color: const Color(0xFFDED2E4)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6C4F78).withValues(alpha: 0.06),
            blurRadius: context.ls(8),
            offset: Offset(0, context.ls(2)),
            spreadRadius: context.ls(-2),
          ),
        ],
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = i == selectedIndex;
          return Expanded(
            child: LianjiPressable(
              onTap: () => onChanged(i),
              borderRadius: 28,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? Colors.white : Colors.transparent,
                  borderRadius: context.lsRadius(28),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: const Color(0xFFB47697).withValues(alpha: 0.12),
                            blurRadius: context.ls(14),
                            offset: Offset(0, context.ls(4)),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: context.ls(24),
                    fontWeight: FontWeight.w700,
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

  @override
  Widget build(BuildContext context) {
    return Container(
      height: context.ls(76),
      padding: context.lsSymmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: LianjiTokens.panel,
        borderRadius: context.lsRadius(LianjiTokens.radiusLg),
        border: Border.all(color: LianjiTokens.stroke),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF744C70).withValues(alpha: 0.06),
            blurRadius: context.ls(18),
            offset: Offset(0, context.ls(6)),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: labels.length,
              separatorBuilder: (_, __) => SizedBox(width: context.ls(10)),
              itemBuilder: (context, i) {
                final active = i == selectedIndex;
                return LianjiPressable(
                  onTap: () => onChanged(i),
                  borderRadius: 26,
                  child: Container(
                    height: context.ls(52),
                    padding: context.lsSymmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: active
                          ? LianjiTokens.pinkSoft
                          : Colors.white.withValues(alpha: 0.85),
                      borderRadius: context.lsRadius(26),
                      border: Border.all(
                        color: active
                            ? const Color(0xFFFFC8DC)
                            : const Color(0xFFEEE5EF),
                      ),
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color: const Color(0xFFFF8FBC).withValues(alpha: 0.25),
                                blurRadius: 0,
                                spreadRadius: 0,
                                offset: Offset.zero,
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LianjiHugeIcon(
                          icons[i],
                          size: 20,
                          color: active
                              ? LianjiTokens.pinkDeep
                              : LianjiTokens.muted,
                        ),
                        SizedBox(width: context.ls(8)),
                        Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: context.ls(20),
                            fontWeight: FontWeight.w700,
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
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
