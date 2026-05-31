import 'package:flutter/material.dart';

import '../theme/lianji_tokens.dart';
import '../theme/lianji_typography.dart';
import 'lianji_huge_icon.dart';
import 'lianji_pressable.dart';

class LianjiSearchPill extends StatelessWidget {
  const LianjiSearchPill({
    super.key,
    required this.placeholder,
    this.onTap,
  });

  final String placeholder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 12,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE0E0E0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            const LianjiHugeIcon('search', size: 20, color: Color(0xFF8F88AC)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.lianjiBody(color: LianjiTokens.mutedLight),
              ),
            ),
            Container(width: 1, height: 20, color: const Color(0xFFE0E0E0)),
            const SizedBox(width: 12),
            const LianjiHugeIcon('scan', size: 20, color: Color(0xFF8F88AC)),
          ],
        ),
      ),
    );
  }
}
