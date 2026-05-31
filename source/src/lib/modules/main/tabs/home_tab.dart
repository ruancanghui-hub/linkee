import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';

import '../../../core/services/incoming_share_coordinator.dart';
import '../../../core/services/clipboard_link_coordinator.dart';
import '../../../domain/models/fragment.dart';
import '../../../domain/models/chain.dart';
import '../../../domain/repositories/fragment_repository.dart';
import '../../../domain/repositories/chain_repository.dart';
import '../../../shared/constants/my_constants.dart';
import '../../../shared/theme/lianji_layout.dart';
import '../../../shared/theme/lianji_tokens.dart';
import '../../../shared/utils/sp_utils.dart';
import '../../../shared/widgets/lianji_hero.dart';
import '../../../shared/widgets/lianji_fragment_cover.dart';
import '../../../shared/widgets/lianji_huge_icon.dart';
import '../../../shared/widgets/lianji_pressable.dart';
import '../../../shared/widgets/lianji_search_pill.dart';
import '../../../shared/widgets/lianji_segmented.dart';
import '../main_controller.dart';

/// 首页 Controller
class HomeController extends GetxController {
  HomeController();

  final FragmentRepository _fragmentRepo = Get.find<FragmentRepository>();
  final ChainRepository _chainRepo = Get.find<ChainRepository>();

  final fragments = <Fragment>[].obs;
  final chains = <Chain>[].obs;
  final isLoading = true.obs;
  final segmentIndex = 0.obs;
  final filterIndex = 0.obs;
  final defaultChainId = RxnString();

  @override
  void onInit() {
    super.onInit();
    loadData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ClipboardLinkCoordinator.instance.check(onHomeTab: true);
    });
  }

  Future<void> loadData() async {
    isLoading.value = true;
    try {
      defaultChainId.value =
          SpUtils.getString(MyConstants.storageDefaultChainId);
      final results = await Future.wait([
        _fragmentRepo.getAll(),
        _chainRepo.getAllChains(),
      ]);
      fragments.assignAll(results[0] as List<Fragment>);
      final chainList = results[1] as List<Chain>;
      chains.assignAll(_sortChains(chainList));
    } finally {
      isLoading.value = false;
    }
  }

  List<Chain> _sortChains(List<Chain> list) {
    final id = defaultChainId.value;
    if (id == null) return list;
    final copy = List<Chain>.from(list);
    copy.sort((a, b) {
      if (a.id == id) return -1;
      if (b.id == id) return 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return copy;
  }

  List<Fragment> get recentFragments =>
      fragments.take(5).toList();

  bool isDefaultChain(String id) => defaultChainId.value == id;

  List<Fragment> get filteredFragments {
    switch (filterIndex.value) {
      case 1:
        return fragments.where((f) => f.platform.name == 'bilibili').toList();
      case 2:
        return fragments.where((f) =>
            f.platform.name == 'zhihu' ||
            f.platform.name == 'wechat' ||
            f.platform.name == 'xiaohongshu').toList();
      default:
        return fragments.toList();
    }
  }
}

/// 首页 Tab
class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final HomeController _c;

  @override
  void initState() {
    super.initState();
    _c = Get.put(HomeController());
    IncomingShareCoordinator.instance.addRefreshListener(_c.loadData);
  }

  @override
  void dispose() {
    IncomingShareCoordinator.instance.removeRefreshListener(_c.loadData);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Obx(() {
          if (_c.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(color: LianjiTokens.pinkDeep),
            );
          }
          return RefreshIndicator(
            onRefresh: _c.loadData,
            color: LianjiTokens.pinkDeep,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LianjiHeroSection(
                    title: '链记',
                    subtitle: 'Hi~ 今天想收藏什么呀?',
                  ),
                  SizedBox(height: lianjiAppleSectionGap),
                  LianjiSearchPill(
                    placeholder: '搜索碎片或裢路…',
                    onTap: () => Get.find<MainController>().openSearch(),
                  ),
                  SizedBox(height: lianjiAppleSectionGap),
                  LianjiSegmentedControl(
                    labels: const ['碎片', '裢路'],
                    selectedIndex: _c.segmentIndex.value,
                    onChanged: (i) => _c.segmentIndex.value = i,
                  ),
                  SizedBox(height: lianjiAppleBlockGap),
                  if (_c.segmentIndex.value == 0) ...[
                    if (_c.recentFragments.isNotEmpty) ...[
                      _RecentSection(
                        fragments: _c.recentFragments,
                        onTap: (id) async {
                          await Modular.to.pushNamed('/fragment/$id');
                          _c.loadData();
                        },
                      ),
                      SizedBox(height: lianjiAppleBlockGap),
                    ],
                    LianjiChipBar(
                      labels: const ['全部', '视频', '知识'],
                      icons: const ['grid', 'play', 'book'],
                      selectedIndex: _c.filterIndex.value,
                      onChanged: (i) => _c.filterIndex.value = i,
                    ),
                    SizedBox(height: lianjiAppleBlockGap),
                  ],
                  _buildContent(),
                ],
              ),
            ),
          );
        }),
        Positioned(
          right: 20,
          bottom: 20 + MediaQuery.of(context).padding.bottom,
          child: _AddFab(),
        ),
      ],
    );
  }

  Widget _buildContent() {
    if (_c.segmentIndex.value == 0) {
      return _buildFragmentList();
    } else {
      return _buildChainList();
    }
  }

  Widget _buildFragmentList() {
    final list = _c.filteredFragments;
    if (list.isEmpty) {
      return _EmptyState(
        icon: 'bookmark',
        title: '还没有碎片',
        subtitle: '从其它 App 分享链接到链记，或点右下角 + 添加',
      );
    }
    return Column(
      children: list.map((f) => Padding(
        padding: const EdgeInsets.only(bottom: lianjiAppleBlockGap),
        child: _FragmentCard(
          fragment: f,
          onTap: () async {
            await Modular.to.pushNamed('/fragment/${f.id}');
            _c.loadData();
          },
        ),
      )).toList(),
    );
  }

  Widget _buildChainList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CreateChainEntry(
          onTap: () async {
            await Modular.to.pushNamed('/chain/edit');
            _c.loadData();
          },
        ),
        const SizedBox(height: lianjiAppleBlockGap),
        if (_c.chains.isEmpty)
          _EmptyState(
            icon: 'route',
            title: '还没有裢路',
            subtitle: '点击上方创建裢路，或分享链接后自动入库',
          )
        else
          ..._c.chains.map((c) => Padding(
                padding: const EdgeInsets.only(bottom: lianjiAppleBlockGap),
                child: _ChainCard(
                  chain: c,
                  isDefault: _c.isDefaultChain(c.id),
                  onTap: () async {
                    await Modular.to.pushNamed('/chain/${c.id}');
                    _c.loadData();
                  },
                ),
              )),
      ],
    );
  }
}

class _CreateChainEntry extends StatelessWidget {
  const _CreateChainEntry({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 20,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              LianjiTokens.pinkDeep.withValues(alpha: 0.12),
              LianjiTokens.purpleSoft.withValues(alpha: 0.35),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LianjiTokens.pinkDeep.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Center(
                child: LianjiHugeIcon('add-circle', size: 24, color: LianjiTokens.pinkDeep),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '创建裢路',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: LianjiTokens.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '把碎片串成学习路径',
                    style: TextStyle(fontSize: 13, color: LianjiTokens.muted),
                  ),
                ],
              ),
            ),
            const LianjiHugeIcon('chevron-right', size: 20, color: LianjiTokens.muted),
          ],
        ),
      ),
    );
  }
}

class _RecentSection extends StatelessWidget {
  const _RecentSection({required this.fragments, required this.onTap});
  final List<Fragment> fragments;
  final void Function(String id) onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '最近收藏',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: LianjiTokens.ink,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: fragments.length,
            separatorBuilder: (_, index) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final f = fragments[i];
              return LianjiPressable(
                onTap: () => onTap(f.id),
                borderRadius: 16,
                child: Container(
                  width: 200,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: LianjiTokens.stroke),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: LianjiTokens.ink,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        f.platform.displayName,
                        style: TextStyle(fontSize: 12, color: LianjiTokens.muted),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 悬浮添加按钮
class _AddFab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: () => Modular.to.pushNamed('/share/add'),
      borderRadius: 28,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: LianjiTokens.pinkDeep,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: LianjiTokens.pinkDeep.withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Center(
          child: LianjiHugeIcon('add', size: 28, color: Colors.white),
        ),
      ),
    );
  }
}

/// 空状态
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.subtitle});
  final String icon, title, subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: LianjiTokens.pinkSoft.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Center(child: LianjiHugeIcon(icon, size: 36, color: LianjiTokens.pinkDeep)),
          ),
          const SizedBox(height: 20),
          Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: LianjiTokens.ink)),
          const SizedBox(height: 8),
          Text(subtitle, style: TextStyle(fontSize: 14, color: LianjiTokens.muted), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// 碎片卡片
class _FragmentCard extends StatelessWidget {
  const _FragmentCard({required this.fragment, required this.onTap});
  final Fragment fragment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 20,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LianjiTokens.stroke),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Container(
              width: 80, height: 80,
              child: LianjiFragmentCover(
                coverUrl: fragment.coverUrl,
                referer: fragment.url,
                platform: fragment.platform.name,
                width: 80,
                height: 80,
                borderRadius: 14,
                iconSize: 32,
                iconColor: Colors.white,
                gradient: LinearGradient(colors: _gradientFor(fragment.platform.name)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(fragment.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: LianjiTokens.ink)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: LianjiTokens.blueSoft, borderRadius: BorderRadius.circular(8)),
                      child: Text(fragment.platform.displayName, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: LianjiTokens.blue)),
                    ),
                    const SizedBox(width: 8),
                    Text(_formatTime(fragment.createdAt), style: TextStyle(fontSize: 12, color: LianjiTokens.muted)),
                  ]),
                  if (fragment.tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, children: fragment.tags.take(3).map((t) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: LianjiTokens.pinkSoft.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(10)),
                      child: Text('#$t', style: TextStyle(fontSize: 11, color: LianjiTokens.pinkDeep)),
                    )).toList()),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Color> _gradientFor(String platform) {
    switch (platform) {
      case 'bilibili': return [const Color(0xFFFF9ECD), const Color(0xFFFF6B9D)];
      case 'zhihu': return [const Color(0xFF0066FF), const Color(0xFF0052CC)];
      case 'wechat': return [const Color(0xFF07C160), const Color(0xFF06AD56)];
      case 'xiaohongshu': return [const Color(0xFFFF6B6B), const Color(0xFFFF4757)];
      default: return [LianjiTokens.pinkSoft, LianjiTokens.purpleSoft];
    }
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes}分钟前';
    if (diff.inDays < 1) return '${diff.inHours}小时前';
    if (diff.inDays < 7) return '${diff.inDays}天前';
    return '${dt.month}-${dt.day}';
  }
}

/// 裢路卡片
class _ChainCard extends StatelessWidget {
  const _ChainCard({
    required this.chain,
    required this.onTap,
    this.isDefault = false,
  });
  final Chain chain;
  final VoidCallback onTap;
  final bool isDefault;

  @override
  Widget build(BuildContext context) {
    return LianjiPressable(
      onTap: onTap,
      borderRadius: 20,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDefault ? LianjiTokens.pinkDeep.withValues(alpha: 0.35) : LianjiTokens.stroke,
          ),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Container(
              width: 88, height: 88,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_color(chain.coverColor.name).withValues(alpha: 0.3), _color(chain.coverColor.name).withValues(alpha: 0.1)],
                ),
              ),
              child: Center(child: LianjiHugeIcon('route', size: 32, color: _color(chain.coverColor.name))),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(chain.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: LianjiTokens.ink)),
                      ),
                      if (isDefault) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: LianjiTokens.pinkSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '分享自动入库',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: LianjiTokens.pinkDeep),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (chain.description != null && chain.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(chain.description!, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, color: LianjiTokens.muted)),
                  ],
                  const SizedBox(height: 10),
                  Text('点击查看详情', style: TextStyle(fontSize: 13, color: LianjiTokens.pinkDeep)),
                ],
              ),
            ),
            LianjiHugeIcon('chevron-right', size: 20, color: LianjiTokens.muted),
          ],
        ),
      ),
    );
  }

  Color _color(String name) {
    switch (name) {
      case 'pink': return LianjiTokens.pinkDeep;
      case 'purple': return LianjiTokens.purple;
      case 'blue': return LianjiTokens.blue;
      case 'green': return LianjiTokens.green;
      case 'orange': return LianjiTokens.orange;
      default: return LianjiTokens.pinkDeep;
    }
  }
}
