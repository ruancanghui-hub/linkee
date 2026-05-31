import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../shared/theme/lianji_tokens.dart';
import '../../shared/widgets/lianji_huge_icon.dart';
import '../../shared/widgets/lianji_pressable.dart';

/// 链路学习完成屏
class ChainLearnCompleteView extends StatelessWidget {
  const ChainLearnCompleteView({
    super.key,
    required this.chainTitle,
    required this.nodeCount,
  });

  final String chainTitle;
  final int nodeCount;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: LianjiTokens.pinkSoft,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: LianjiTokens.pinkDeep.withValues(alpha: 0.2),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Center(
                child: LianjiHugeIcon('check-circle', size: 56, color: LianjiTokens.pinkDeep),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '链路学习完成',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: LianjiTokens.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '「$chainTitle」共 $nodeCount 节已全部浏览',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: LianjiTokens.muted, height: 1.4),
            ),
            const SizedBox(height: 32),
            LianjiPressable(
              onTap: () => Modular.to.pop(),
              borderRadius: 14,
              child: Container(
                width: double.infinity,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LianjiTokens.pinkDeep,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  '返回',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
