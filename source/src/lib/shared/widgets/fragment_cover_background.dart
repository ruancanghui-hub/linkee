import '../theme/lianji_tokens.dart';

/// 碎片默认封面背景：四张品牌场景图按 seed 稳定分配。
abstract final class FragmentCoverBackground {
  static String pick(String? seed) {
    final covers = LianjiAssets.fragmentDefaultCovers;
    if (covers.isEmpty) return LianjiAssets.bgHomeFavorites;
    if (seed == null || seed.isEmpty) {
      return covers[DateTime.now().day % covers.length];
    }
    return covers[seed.hashCode.abs() % covers.length];
  }
}
