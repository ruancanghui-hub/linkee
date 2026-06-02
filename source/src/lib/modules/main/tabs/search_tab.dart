import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../../domain/models/chain.dart';
import '../../../domain/models/fragment.dart';
import '../../../shared/theme/lianji_layout.dart';
import '../../../shared/theme/lianji_tokens.dart';
import '../../../shared/theme/lianji_typography.dart';
import '../../../shared/widgets/lianji_hero.dart';
import '../../../shared/widgets/lianji_huge_icon.dart';
import '../../../shared/widgets/lianji_pressable.dart';
import '../../../shared/widgets/lianji_search_pill.dart';
import '../main_controller.dart';
import 'search_controller.dart';

class SearchTab extends StatefulWidget {
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  late final LianjiSearchController _sc;
  late final MainController _main;
  Worker? _pendingWorker;
  Worker? _focusWorker;
  Worker? _tabWorker;

  @override
  void initState() {
    super.initState();
    _sc = Get.put(LianjiSearchController(), tag: 'main_search');
    _main = Get.find<MainController>();
    _pendingWorker = ever(_main.pendingSearchQuery, (query) {
      if (query != null && query.isNotEmpty) {
        _sc.applyQuery(query);
        _main.pendingSearchQuery.value = null;
      }
    });
    _focusWorker = ever(_main.pendingSearchFocus, (_) => _tryFocusIfNeeded());
    _tabWorker = ever(_main.currentIndex, (_) => _tryFocusIfNeeded());
    final pending = _main.pendingSearchQuery.value;
    if (pending != null && pending.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sc.applyQuery(pending);
        _main.pendingSearchQuery.value = null;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryFocusIfNeeded();
    });
  }

  @override
  void dispose() {
    _pendingWorker?.dispose();
    _focusWorker?.dispose();
    _tabWorker?.dispose();
    Get.delete<LianjiSearchController>(tag: 'main_search');
    super.dispose();
  }

  void _tryFocusIfNeeded() {
    if (!mounted) return;
    if (!_main.pendingSearchFocus.value) return;
    if (_main.currentIndex.value != 2) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FocusScope.of(context).requestFocus(_sc.focusNode);
      _main.pendingSearchFocus.value = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: lianjiTabScrollPadding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LianjiHeroSection(
                  title: '搜索',
                  subtitle: '找回你的碎片与链路',
                  imageAsset: LianjiAssets.ipTabSearch,
                ),
                LianjiSearchField(
                  controller: _sc.textController,
                  focusNode: _sc.focusNode,
                  placeholder: '搜索碎片或链路…',
                  onSubmitted: _sc.search,
                  onClear: _sc.clearQuery,
                ),
                const SizedBox(height: 20),
                Obx(() {
                  if (_sc.isSearching.value) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(color: LianjiTokens.pinkDeep),
                      ),
                    );
                  }
                  if (_sc.hasSearched.value) {
                    return _SearchResults(
                      fragments: _sc.fragmentResults,
                      chains: _sc.chainResults,
                      query: _sc.textController.text.trim(),
                      minBodyHeight: constraints.maxHeight - 280,
                    );
                  }
                  return _SearchSuggestions(
                    recent: _sc.recentQueries,
                    onRecentTap: _sc.applyQuery,
                    onClearRecent: _sc.clearRecent,
                    onTagTap: _sc.applyQuery,
                    minBodyHeight: constraints.maxHeight - 280,
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SearchSuggestions extends StatelessWidget {
  const _SearchSuggestions({
    required this.recent,
    required this.onRecentTap,
    required this.onClearRecent,
    required this.onTagTap,
    required this.minBodyHeight,
  });

  final List<String> recent;
  final ValueChanged<String> onRecentTap;
  final VoidCallback onClearRecent;
  final ValueChanged<String> onTagTap;
  final double minBodyHeight;

  static const _hotTags = ['视频', '知识', '学习笔记', 'B站', '知乎', '公众号'];

  @override
  Widget build(BuildContext context) {
    if (recent.isEmpty) {
      return SizedBox(
        width: double.infinity,
        height: minBodyHeight.clamp(160, 480),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const LianjiHugeIcon('file-search', size: 48, color: LianjiTokens.muted),
            const SizedBox(height: 14),
            Text(
              '输入关键词，搜索碎片与链路',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: LianjiTokens.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '热门标签',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: LianjiTypography.subhead,
                fontWeight: FontWeight.w600,
                color: LianjiTokens.ink,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: _hotTags
                  .map((t) => _ChipButton(label: t, onTap: () => onTagTap(t)))
                  .toList(),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recent.isNotEmpty) ...[
          Row(
            children: [
              const LianjiHugeIcon('clock-fill', size: 20, color: LianjiTokens.pinkDeep),
              const SizedBox(width: 8),
              Text(
                '最近搜索',
                style: TextStyle(
                  fontSize: LianjiTypography.subhead,
                  fontWeight: FontWeight.w600,
                  color: LianjiTokens.ink,
                ),
              ),
              const Spacer(),
              LianjiPressable(
                onTap: onClearRecent,
                child: Text(
                  '清空',
                  style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: recent
                .map((q) => _ChipButton(label: q, onTap: () => onRecentTap(q)))
                .toList(),
          ),
          const SizedBox(height: 24),
        ],
        Row(
          children: [
            const LianjiHugeIcon('fire', size: 20, color: LianjiTokens.pinkDeep),
            const SizedBox(width: 8),
            Text(
              '热门标签',
              style: TextStyle(
                fontSize: LianjiTypography.subhead,
                fontWeight: FontWeight.w600,
                color: LianjiTokens.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _hotTags
              .map((t) => _ChipButton(label: t, onTap: () => onTagTap(t)))
              .toList(),
        ),
      ],
    );
  }
}

class _ChipButton extends StatelessWidget {
  const _ChipButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 20,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: LianjiTokens.pinkSoft.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: LianjiTokens.pinkDeep,
          ),
        ),
      ),
    );
  }
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.fragments,
    required this.chains,
    required this.query,
    required this.minBodyHeight,
  });

  final List<Fragment> fragments;
  final List<Chain> chains;
  final String query;
  final double minBodyHeight;

  @override
  Widget build(BuildContext context) {
    if (fragments.isEmpty && chains.isEmpty) {
      return SizedBox(
        width: double.infinity,
        height: minBodyHeight.clamp(160, 480),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const LianjiHugeIcon('file-search', size: 48, color: LianjiTokens.muted),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                '没有找到「$query」相关内容',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: LianjiTokens.muted,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (fragments.isNotEmpty) ...[
          _SectionTitle(icon: 'bookmark', title: '碎片 (${fragments.length})'),
          const SizedBox(height: 10),
          ...fragments.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _FragmentResultTile(
                fragment: f,
                onTap: () => Modular.to.pushNamed('/fragment/${f.id}'),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (chains.isNotEmpty) ...[
          _SectionTitle(icon: 'route', title: '链路 (${chains.length})'),
          const SizedBox(height: 10),
          ...chains.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ChainResultTile(
                chain: c,
                onTap: () => Modular.to.pushNamed('/chain/${c.id}'),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});
  final String icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        LianjiHugeIcon(icon, size: 18, color: LianjiTokens.pinkDeep),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: LianjiTokens.ink,
          ),
        ),
      ],
    );
  }
}

class _FragmentResultTile extends StatelessWidget {
  const _FragmentResultTile({required this.fragment, required this.onTap});
  final Fragment fragment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 16,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: LianjiTokens.stroke),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: LianjiTokens.pinkSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: LianjiHugeIcon('image', size: 22, color: LianjiTokens.pinkDeep),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fragment.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: LianjiTokens.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fragment.platform.displayName,
                    style: TextStyle(fontSize: 13, color: LianjiTokens.muted),
                  ),
                ],
              ),
            ),
            const LianjiHugeIcon('chevron-right', size: 18, color: LianjiTokens.muted),
          ],
        ),
      ),
    );
  }
}

class _ChainResultTile extends StatelessWidget {
  const _ChainResultTile({required this.chain, required this.onTap});
  final Chain chain;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 16,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: LianjiTokens.stroke),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: LianjiTokens.purpleSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: LianjiHugeIcon('route', size: 22, color: LianjiTokens.purple),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                chain.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: LianjiTokens.ink,
                ),
              ),
            ),
            const LianjiHugeIcon('chevron-right', size: 18, color: LianjiTokens.muted),
          ],
        ),
      ),
    );
  }
}
