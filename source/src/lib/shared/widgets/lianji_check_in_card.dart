import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/services/check_in_service.dart';
import '../theme/lianji_tokens.dart';
import 'lianji_huge_icon.dart';
import 'lianji_pressable.dart';

/// 每日签到卡片（含打卡动效）
class LianjiCheckInCard extends StatefulWidget {
  const LianjiCheckInCard({
    super.key,
    required this.state,
    required this.onCheckIn,
  });

  final CheckInState state;
  final Future<bool> Function() onCheckIn;

  @override
  State<LianjiCheckInCard> createState() => _LianjiCheckInCardState();
}

class _LianjiCheckInCardState extends State<LianjiCheckInCard>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _successCtrl;
  late final Animation<double> _pulseScale;
  late final Animation<double> _successScale;
  var _checking = false;
  var _burst = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _successCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _pulseScale = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _successScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.18), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.18, end: 1.0), weight: 55),
    ]).animate(CurvedAnimation(parent: _successCtrl, curve: Curves.easeOutBack));

    if (!widget.state.checkedInToday) {
      _pulseCtrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant LianjiCheckInCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.checkedInToday && _pulseCtrl.isAnimating) {
      _pulseCtrl.stop();
    } else if (!widget.state.checkedInToday && !_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _successCtrl.dispose();
    super.dispose();
  }

  Future<void> _tapCheckIn() async {
    if (_checking || widget.state.checkedInToday) return;
    setState(() => _checking = true);
    final ok = await widget.onCheckIn();
    if (!mounted) return;
    setState(() => _checking = false);
    if (ok) {
      _pulseCtrl.stop();
      setState(() => _burst = true);
      await _successCtrl.forward(from: 0);
      if (mounted) setState(() => _burst = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checked = widget.state.checkedInToday;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '每日签到',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: LianjiTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        checked
                            ? '今日已签到 · 连续 ${widget.state.streakDays} 天'
                            : '点一下完成今日签到',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: checked ? LianjiTokens.pinkDeep : LianjiTokens.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '累计 ${widget.state.totalDays} 天',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: LianjiTokens.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  if (_burst) ..._burstParticles(),
                  ScaleTransition(
                    scale: !checked && !_checking
                        ? _pulseScale
                        : (_successCtrl.isAnimating ? _successScale : const AlwaysStoppedAnimation(1.0)),
                    child: LianjiPressable(
                      onTap: checked ? null : _tapCheckIn,
                      borderRadius: 48,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: checked
                                ? [const Color(0xFFFF9EC8), LianjiTokens.pinkDeep]
                                : [const Color(0xFFFFF0F7), const Color(0xFFFFD6EB)],
                          ),
                          border: Border.all(
                            color: checked
                                ? LianjiTokens.pinkDeep
                                : LianjiTokens.pinkDeep.withValues(alpha: 0.35),
                            width: checked ? 3 : 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: LianjiTokens.pinkDeep.withValues(
                                alpha: checked ? 0.35 : 0.18,
                              ),
                              blurRadius: checked ? 20 : 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Center(
                          child: _checking
                              ? const SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: LianjiTokens.pinkDeep,
                                  ),
                                )
                              : checked
                                  ? const LianjiHugeIcon(
                                      'check-circle',
                                      size: 44,
                                      color: Colors.white,
                                    )
                                  : const LianjiHugeIcon(
                                      'calendar',
                                      size: 40,
                                      color: LianjiTokens.pinkDeep,
                                    ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                checked ? '明天再来～' : '签到打卡',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: checked ? LianjiTokens.muted : LianjiTokens.pinkDeep,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) {
                final done = widget.state.last7Days.length > i && widget.state.last7Days[i];
                final today = i == 6;
                return _WeekDot(done: done, today: today);
              }),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _burstParticles() {
    const colors = [
      Color(0xFFFF9EC8),
      Color(0xFF9D70EE),
      Color(0xFFFFB36D),
      LianjiTokens.pinkDeep,
    ];
    return List.generate(8, (i) {
      final angle = (i / 8) * 2 * math.pi;
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          final dist = 28 + 36 * t;
          return Positioned(
            left: 48 + math.cos(angle) * dist - 4,
            top: 48 + math.sin(angle) * dist - 4,
            child: Opacity(
              opacity: 1 - t,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: colors[i % colors.length],
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        },
      );
    });
  }
}

class _WeekDot extends StatelessWidget {
  const _WeekDot({required this.done, required this.today});

  final bool done;
  final bool today;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: today ? 34 : 30,
          height: today ? 34 : 30,
          decoration: BoxDecoration(
            color: done ? LianjiTokens.pinkDeep : const Color(0xFFE8E8ED),
            shape: BoxShape.circle,
            border: today
                ? Border.all(color: const Color(0xFFFFD4E6), width: 2)
                : null,
          ),
          child: Center(
            child: done
                ? const LianjiHugeIcon('check', size: 14, color: Colors.white)
                : today
                    ? const LianjiHugeIcon('sparkles', size: 12, color: LianjiTokens.muted)
                    : null,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _weekLabel(today),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: today ? LianjiTokens.pinkDeep : LianjiTokens.mutedLight,
          ),
        ),
      ],
    );
  }

  String _weekLabel(bool today) {
    if (today) return '今';
    return '';
  }
}
