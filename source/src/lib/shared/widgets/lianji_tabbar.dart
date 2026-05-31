import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/lianji_tokens.dart';
import '../theme/lianji_typography.dart';
import 'lianji_huge_icon.dart';

class LianjiTabBar extends StatelessWidget {
  const LianjiTabBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _labels = ['收藏', '学习', '搜索', '我的'];
  static const _icons = ['folder-star', 'book', 'search', 'user'];

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFE0E0E0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: List.generate(4, (index) {
              final active = currentIndex == index;
              return Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => onTap(index),
                    borderRadius: BorderRadius.circular(20),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: active
                            ? const Color(0xFFFF6FA8).withValues(alpha: 0.18)
                            : Colors.transparent,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (index == 3)
                            ClipOval(
                              child: Image.asset(
                                LianjiAssets.ipAvatar,
                                width: 24,
                                height: 24,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => LianjiHugeIcon(
                                  'user',
                                  size: 22,
                                  color: active
                                      ? LianjiTokens.pinkDeep
                                      : const Color(0xFF9B95B8),
                                ),
                              ),
                            )
                          else
                            LianjiHugeIcon(
                              _icons[index],
                              size: 22,
                              color: active
                                  ? LianjiTokens.pinkDeep
                                  : const Color(0xFF9B95B8),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            _labels[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.lianjiCaption(
                              color: active
                                  ? LianjiTokens.pinkDeep
                                  : const Color(0xFF9B95B8),
                            ).copyWith(
                              fontSize: 11,
                              height: 1.1,
                              fontWeight: FontWeight.w600,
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
        ),
      ),
    );
  }
}

class LianjiHomeIndicator extends StatelessWidget {
  const LianjiHomeIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 134,
      height: 5,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
