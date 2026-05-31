import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/services/study_stats_service.dart';
import '../../../domain/models/learn_status.dart';
import '../../../shared/theme/lianji_tokens.dart';
import '../../../shared/utils/my_utils.dart';
import '../../../shared/widgets/lianji_huge_icon.dart';
import '../../../shared/widgets/lianji_pressable.dart';
import '../../legal/legal_documents_pages.dart';
import '../../profile/feedback_submit_page.dart';
import '../../profile/lianji_profile_edit_page.dart';
import 'mine_controller.dart';

/// 我的 Tab — Apple 风大号排版，设置内嵌
class MineTab extends StatefulWidget {
  const MineTab({super.key});

  @override
  State<MineTab> createState() => _MineTabState();
}

class _MineTabState extends State<MineTab> {
  late final MineController _c;
  String _version = '…';
  String _cacheLabel = '—';

  static const _pageBg = Color(0xFFF2F2F7);

  @override
  void initState() {
    super.initState();
    _c = Get.put(MineController());
    _loadMeta();
  }

  Future<void> _loadMeta() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (_) {
      if (mounted) setState(() => _version = '1.0.0');
    }
    _estimateCache();
  }

  Future<void> _estimateCache() async {
    final mb = (ImageCache().currentSizeBytes / (1024 * 1024)).toStringAsFixed(1);
    if (mounted) setState(() => _cacheLabel = '${mb}MB');
  }

  Future<void> _clearCache() async {
    final cache = PaintingBinding.instance.imageCache;
    cache.clear();
    cache.clearLiveImages();
    await _estimateCache();
    MyUtils.showToast('缓存已清理');
  }

  Future<void> _openProfileEdit() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LianjiProfileEditPage()),
    );
    if (ok == true) {
      await _c.reloadProfile();
      await _c.loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (_c.isLoading.value && _c.dashboard.value == null) {
        return const ColoredBox(
          color: _pageBg,
          child: Center(
            child: CircularProgressIndicator(color: LianjiTokens.pinkDeep),
          ),
        );
      }
      final stats = _c.dashboard.value;
      return LayoutBuilder(
        builder: (context, constraints) {
          return ColoredBox(
            color: _pageBg,
            child: RefreshIndicator(
              onRefresh: () async {
                await _c.loadData();
                await _loadMeta();
              },
              color: LianjiTokens.pinkDeep,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      const Text(
                        '我的',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: LianjiTokens.ink,
                          letterSpacing: -0.5,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _profileTile(),
                      if (stats != null) ...[
                        const SizedBox(height: 28),
                        _sectionLabel('学习数据'),
                        const SizedBox(height: 10),
                        _statsGrid(stats),
                        const SizedBox(height: 12),
                        _weekSummary(stats),
                        const SizedBox(height: 12),
                        _checkinCard(stats),
                      ],
                      const SizedBox(height: 28),
                      _sectionLabel('设置'),
                      const SizedBox(height: 10),
                      _settingsGroup(context),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    });
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: LianjiTokens.muted,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _profileTile() {
    final stats = _c.dashboard.value;
    return _AppleGroup(
      children: [
        LianjiPressable(
          onTap: _openProfileEdit,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: LianjiTokens.pinkSoft,
                  ),
                  child: const Center(
                    child: LianjiHugeIcon('user', size: 32, color: LianjiTokens.pinkDeep),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _c.nickname.value,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: LianjiTokens.ink,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _c.bio.value,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          color: LianjiTokens.muted,
                          height: 1.35,
                        ),
                      ),
                      if (stats != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          '加入 ${_c.joinDays.value} 天 · 已收藏 ${stats.totalFragments} 条',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: LianjiTokens.purple,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const LianjiHugeIcon('chevron', size: 18, color: LianjiTokens.mutedLight),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _statsGrid(StudyDashboardStats stats) {
    final masteryPct = (stats.masteryRate * 100).round();
    final items = [
      ('总收藏', '${stats.totalFragments}', '条'),
      ('学习次数', '${stats.sessionCount}', '次'),
      ('连续打卡', '${stats.streakDays}', '天'),
      ('掌握率', '$masteryPct', '%'),
    ];
    return _AppleGroup(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (var row = 0; row < 2; row++) ...[
              if (row > 0) const SizedBox(height: 16),
              Row(
                children: [
                  for (var col = 0; col < 2; col++) ...[
                    if (col > 0) const SizedBox(width: 12),
                    Expanded(
                      child: _StatCell(
                        label: items[row * 2 + col].$1,
                        value: items[row * 2 + col].$2,
                        unit: items[row * 2 + col].$3,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _weekSummary(StudyDashboardStats stats) {
    final weekTotal = stats.last7DaySessionCounts.fold<int>(0, (a, b) => a + b);
    final mastered = stats.statusDistribution[LearnStatus.mastered] ?? 0;
    return _AppleGroup(
      children: [
        _ListRow(
          label: '近 7 天学习',
          value: '$weekTotal 次',
          showChevron: false,
        ),
        _divider(),
        _ListRow(
          label: '累计学习时长',
          value: '${stats.totalStudyMinutes} 分钟',
          showChevron: false,
        ),
        _divider(),
        _ListRow(
          label: '已掌握碎片',
          value: '$mastered 条',
          showChevron: false,
        ),
      ],
    );
  }

  Widget _checkinCard(StudyDashboardStats stats) {
    final flags = stats.last7DayHasSession;
    return _AppleGroup(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '本周打卡',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: LianjiTokens.ink,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) {
                final done = flags.length > i && flags[i];
                final today = i == 6;
                return Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: done || today
                        ? LianjiTokens.pinkDeep
                        : const Color(0xFFE8E8ED),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: done
                        ? const LianjiHugeIcon('check', size: 16, color: Colors.white)
                        : today
                            ? const LianjiHugeIcon('sparkles', size: 14, color: Colors.white)
                            : null,
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _settingsGroup(BuildContext context) {
    return Column(
      children: [
        _AppleGroup(
          children: [
            _ListRow(label: '编辑资料', onTap: _openProfileEdit),
            _divider(),
            _ListRow(
              label: '意见反馈',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FeedbackSubmitPage()),
              ),
            ),
            _divider(),
            _ListRow(
              label: '隐私政策',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _AppleGroup(
          children: [
            _ListRow(
              label: '清理缓存',
              value: _cacheLabel,
              onTap: _clearCache,
            ),
            _divider(),
            _ListRow(
              label: '关于链记',
              value: 'v$_version',
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: '链记',
                  applicationVersion: _version,
                  applicationLegalese: '© 链记 · 本地优先的学习收藏工具',
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _divider() => const Divider(
        height: 1,
        thickness: 0.5,
        indent: 16,
        endIndent: 16,
        color: Color(0xFFE5E5EA),
      );
}

class _AppleGroup extends StatelessWidget {
  const _AppleGroup({this.child, this.children});

  final Widget? child;
  final List<Widget>? children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: child ?? Column(children: children!),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F9FB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: LianjiTokens.muted,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: LianjiTokens.ink,
                  height: 1,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: LianjiTokens.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ListRow extends StatelessWidget {
  const _ListRow({
    required this.label,
    this.value,
    this.onTap,
    this.showChevron = true,
  });

  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                  color: LianjiTokens.ink,
                ),
              ),
            ),
            if (value != null)
              Text(
                value!,
                style: TextStyle(
                  fontSize: 17,
                  color: LianjiTokens.muted,
                ),
              ),
            if (showChevron && onTap != null) ...[
              const SizedBox(width: 6),
              const LianjiHugeIcon('chevron', size: 16, color: LianjiTokens.mutedLight),
            ],
          ],
        ),
      ),
    );
  }
}
