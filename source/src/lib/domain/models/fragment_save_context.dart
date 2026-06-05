/// 收藏保存时的额外上下文（成就统计用）
class FragmentSaveContext {
  const FragmentSaveContext({
    this.chainFragmentCount = 0,
    this.hasShareImage = false,
    this.masteredFragmentCount = 0,
    this.joinDays = 1,
  });

  final int chainFragmentCount;
  final bool hasShareImage;
  final int masteredFragmentCount;
  final int joinDays;
}
