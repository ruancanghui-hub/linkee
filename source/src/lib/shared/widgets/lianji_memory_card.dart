import 'package:flutter/material.dart';

import '../theme/lianji_tokens.dart';
import '../theme/lianji_typography.dart';
import 'lianji_huge_icon.dart';
import 'lianji_pressable.dart';

enum LianjiMemoryCardKind { video, knowledge, food }

class LianjiMemoryCard extends StatelessWidget {
  const LianjiMemoryCard({
    super.key,
    required this.kind,
    required this.typeIcon,
    required this.typeLabel,
    required this.typeColor,
    required this.coverGradient,
    required this.title,
    required this.source,
    required this.time,
    required this.tags,
    required this.isFav,
    required this.onFavToggle,
    this.duration,
    this.onTap,
  });

  final LianjiMemoryCardKind kind;
  final String typeIcon;
  final String typeLabel;
  final Color typeColor;
  final List<Color> coverGradient;
  final String title;
  final String source;
  final String time;
  final List<String> tags;
  final bool isFav;
  final VoidCallback onFavToggle;
  final String? duration;
  final VoidCallback? onTap;

  (Color bg, Color fg) _tagColors() {
    return switch (kind) {
      LianjiMemoryCardKind.video => (const Color(0x1F9D70EE), const Color(0xFF8F55E9)),
      LianjiMemoryCardKind.knowledge => (const Color(0x2471C76D), const Color(0xFF34A143)),
      LianjiMemoryCardKind.food => (const Color(0x24FF9745), const Color(0xFFF17616)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tagStyle = _tagColors();
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 20,
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 52, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE0E0E0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: coverGradient),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      LianjiHugeIcon(typeIcon, size: 32, color: Colors.white.withValues(alpha: 0.92)),
                      if (duration != null)
                        Positioned(
                          right: 6,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xA62D2736),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              duration!,
                              style: context.lianjiCaption(color: Colors.white)
                                  .copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            height: 28,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: _labelBg(),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                LianjiHugeIcon(typeIcon, size: 14, color: typeColor),
                                const SizedBox(width: 4),
                                Text(
                                  typeLabel,
                                  style: context.lianjiCaption(color: typeColor)
                                      .copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          const LianjiHugeIcon('more', size: 18, color: LianjiTokens.muted),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.lianjiTitle2(color: LianjiTokens.ink),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '来源：$source · $time',
                        style: context.lianjiSubhead(color: LianjiTokens.muted),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: tags.map((t) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: tagStyle.$1,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              t,
                              style: context.lianjiCaption(color: tagStyle.$2)
                                  .copyWith(fontWeight: FontWeight.w600),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 12,
            bottom: 14,
            child: LianjiPressable(
              onTap: onFavToggle,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: LianjiHugeIcon(
                    'star',
                    size: 22,
                    color: isFav ? LianjiTokens.pinkDeep : const Color(0xFFD5CFE0),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _labelBg() {
    return switch (kind) {
      LianjiMemoryCardKind.video => const Color(0xFFEADCFF),
      LianjiMemoryCardKind.knowledge => const Color(0xFFDFF3DF),
      LianjiMemoryCardKind.food => const Color(0xFFFFEAD8),
    };
  }
}
