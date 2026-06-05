import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lianji/core/services/collector_badge_registry.dart';

import '../theme/lianji_tokens.dart';
import 'lianji_huge_icon.dart';

/// 升级庆祝半屏
Future<void> showCollectorLevelUpSheet(
  BuildContext context, {
  required int level,
  required String title,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.85, end: 1),
            duration: const Duration(milliseconds: 520),
            curve: Curves.elasticOut,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: const LianjiHugeIcon(
              'award',
              size: 56,
              color: LianjiTokens.pinkDeep,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '升级啦！',
            style: TextStyle(
              fontSize: 14,
              color: LianjiTokens.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Lv.$level $title',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: LianjiTokens.ink,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: LianjiTokens.pinkDeep,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('知道了'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 徽章解锁半屏（翻转动效）
Future<void> showCollectorBadgeUnlockSheet(
  BuildContext context, {
  required String badgeId,
}) {
  final def = CollectorBadgeRegistry.definitionForId(badgeId);
  if (def == null) return Future.value();

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _BadgeFlipBody(definition: def),
  );
}

class _BadgeFlipBody extends StatefulWidget {
  const _BadgeFlipBody({required this.definition});

  final BadgeDefinition definition;

  @override
  State<_BadgeFlipBody> createState() => _BadgeFlipBodyState();
}

class _BadgeFlipBodyState extends State<_BadgeFlipBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _turns;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _turns = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final def = widget.definition;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _turns,
            builder: (_, child) {
              final angle = _turns.value * math.pi;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(angle),
                child: child,
              );
            },
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: LianjiTokens.pinkSoft,
                shape: BoxShape.circle,
                border: Border.all(
                  color: LianjiTokens.pinkDeep.withValues(alpha: 0.35),
                ),
              ),
              child: Center(
                child: LianjiHugeIcon(
                  def.icon,
                  size: 40,
                  color: LianjiTokens.pinkDeep,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '新徽章解锁',
            style: TextStyle(
              fontSize: 14,
              color: LianjiTokens.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            def.name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: LianjiTokens.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            def.description,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: LianjiTokens.pinkDeep,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('太棒了'),
            ),
          ),
        ],
      ),
    );
  }
}
