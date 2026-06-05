import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../core/services/collector_badge_registry.dart';
import '../../core/services/collector_telemetry.dart';
import '../../domain/models/save_reward_result.dart';
import '../theme/lianji_tokens.dart';
import '../utils/my_utils.dart';
import 'collector_milestone_sheet.dart';
import 'lianji_huge_icon.dart';

/// 收藏保存成功庆祝层
class CollectorSaveCelebration extends StatefulWidget {
  const CollectorSaveCelebration({
    super.key,
    required this.reward,
    this.reduceMotion = false,
    this.onDone,
  });

  final SaveRewardResult reward;
  final bool reduceMotion;
  final VoidCallback? onDone;

  @override
  State<CollectorSaveCelebration> createState() =>
      _CollectorSaveCelebrationState();
}

class _CollectorSaveCelebrationState extends State<CollectorSaveCelebration>
    with TickerProviderStateMixin {
  static const _quotes = [
    '又捡到一条好链！',
    '收藏库 +1，猫很满意',
    '继续囤，知识库在长大',
  ];

  late final AnimationController _xpCtrl;
  late final AnimationController _catCtrl;
  late final AnimationController _checkCtrl;
  late final Animation<double> _xpOpacity;
  late final Animation<Offset> _xpSlide;
  late final Animation<double> _catScale;
  late final Animation<double> _checkScale;
  var _milestoneShown = false;

  @override
  void initState() {
    super.initState();
    _xpCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _catCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _checkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _xpOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _xpCtrl, curve: const Interval(0, 0.4)),
    );
    _xpSlide = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _xpCtrl, curve: Curves.easeOut));
    _catScale = Tween<double>(begin: 0.6, end: 1).animate(
      CurvedAnimation(parent: _catCtrl, curve: Curves.elasticOut),
    );
    _checkScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.5, end: 1.15), weight: 55),
      TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 45),
    ]).animate(CurvedAnimation(parent: _checkCtrl, curve: Curves.easeOut));

    _checkCtrl.forward();
    _xpCtrl.forward();
    if (!widget.reduceMotion) {
      _catCtrl.forward();
    }
    _xpCtrl.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _xpCtrl.reverse();
      }
    });

    CollectorTelemetry.track('save_celebration_shown', {
      'xp': widget.reward.xpGained,
      'reduceMotion': widget.reduceMotion,
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowMilestone());
  }

  Future<void> _maybeShowMilestone() async {
    if (_milestoneShown || !mounted) return;
    _milestoneShown = true;

    final r = widget.reward;

    if (r.completedQuestIds.isNotEmpty) {
      MyUtils.showToast('任务完成 · +XP');
    }
    if (r.streakIncreased && r.collectionStreakDays > 1) {
      MyUtils.showToast('连收 ${r.collectionStreakDays} 天 🔥');
    }
    for (final setId in r.completedSetIds) {
      if (setId == CollectorBadgeRegistry.platformExplorerSetId) {
        MyUtils.showToast('套装完成 · 多平台收藏家');
      }
    }

    if (widget.reduceMotion) return;

    for (var i = 0; i < r.newBadgeIds.length; i++) {
      if (!mounted) return;
      if (i > 0) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        if (!mounted) return;
      }
      final badgeId = r.newBadgeIds[i];
      CollectorTelemetry.track('badge_unlock_sheet', {'id': badgeId});
      await showCollectorBadgeUnlockSheet(context, badgeId: badgeId);
    }

    if (r.leveledUp && mounted) {
      CollectorTelemetry.track('level_up_sheet', {'level': r.newLevel});
      await showCollectorLevelUpSheet(
        context,
        level: r.newLevel,
        title: r.newLevelTitle,
      );
    }
  }

  @override
  void dispose() {
    _xpCtrl.dispose();
    _catCtrl.dispose();
    _checkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quote = _quotes[widget.reward.totalSavedCount % _quotes.length];
    final displayQuote = quote.contains('继续囤')
        ? '第 ${widget.reward.totalSavedCount} 条了，继续囤！'
        : quote;

    return Stack(
      alignment: Alignment.center,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _checkScale,
              child: const LianjiHugeIcon(
                'check',
                size: 48,
                color: LianjiTokens.pinkDeep,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '收藏成功',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            if (widget.reward.xpGained > 0) ...[
              const SizedBox(height: 8),
              Text(
                '+${widget.reward.xpGained} XP',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFC9A227),
                ),
              ),
            ],
            if (!widget.reduceMotion) ...[
              const SizedBox(height: 20),
              ScaleTransition(
                scale: _catScale,
                child: Image.asset(
                  LianjiAssets.ipHero,
                  width: 120,
                  height: 120,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                displayQuote,
                style: TextStyle(fontSize: 15, color: LianjiTokens.muted),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            if (widget.reward.newBadgeIds.isNotEmpty ||
                widget.reward.leveledUp)
              TextButton(
                onPressed: () => Modular.to.pushNamed('/achievement/'),
                child: const Text('查看成就 ›'),
              ),
            const SizedBox(height: 8),
            if (widget.onDone != null)
              TextButton(
                onPressed: widget.onDone,
                child: const Text('完成'),
              ),
          ],
        ),
        Positioned(
          top: 24,
          right: 24,
          child: FadeTransition(
            opacity: _xpOpacity,
            child: SlideTransition(
              position: _xpSlide,
              child: widget.reward.xpGained > 0
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E8),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE8D49A)),
                      ),
                      child: Text(
                        '+${widget.reward.xpGained} XP',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFB8860B),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}
