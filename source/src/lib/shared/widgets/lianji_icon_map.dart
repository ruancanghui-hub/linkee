import 'package:hugeicons/hugeicons.dart';

/// HTML `data-hgi` 键 → HugeIcons stroke-rounded 常量
///
/// 命名与 [hugeicons.com](https://hugeicons.com/) stroke-rounded 系列对齐。
List<List<dynamic>>? lianjiHugeIconData(String name) {
  return switch (name) {
    // 导航
    'arrow-left' => HugeIcons.strokeRoundedArrowLeft01,
    'arrow-right' ||
    'chevron' ||
    'chevron-right' =>
      HugeIcons.strokeRoundedArrowRight01,
    'close' => HugeIcons.strokeRoundedCancel01,
    'more' || 'more-horizontal' => HugeIcons.strokeRoundedMoreHorizontal,

    // 核心：碎片 / 链路 / 链接
    'link' => HugeIcons.strokeRoundedLink01,
    'link-off' => HugeIcons.strokeRoundedUnlink01,
    'route' || 'chain' => HugeIcons.strokeRoundedRoute01,
    'image' => HugeIcons.strokeRoundedImage01,
    'file-search' => HugeIcons.strokeRoundedFileSearch,

    // 操作
    'add' => HugeIcons.strokeRoundedAdd01,
    'add-circle' => HugeIcons.strokeRoundedAddCircle,
    'edit' => HugeIcons.strokeRoundedEdit02,
    'copy' => HugeIcons.strokeRoundedCopy01,
    'share' => HugeIcons.strokeRoundedShare01,
    'trash' || 'delete' => HugeIcons.strokeRoundedDelete02,
    'drag' => HugeIcons.strokeRoundedDragDropVertical,
    'check' => HugeIcons.strokeRoundedTick01,
    'check-circle' => HugeIcons.strokeRoundedCheckmarkCircle01,
    'external-link' => HugeIcons.strokeRoundedLinkForward,
    'eye' => HugeIcons.strokeRoundedEye,

    // 媒体 / 平台
    'play' || 'play-circle' => HugeIcons.strokeRoundedPlayCircle,
    'play-fill' => HugeIcons.strokeRoundedPlay,
    'book' => HugeIcons.strokeRoundedBookOpen01,
    'book-fill' => HugeIcons.strokeRoundedBookOpen02,
    'chat' => HugeIcons.strokeRoundedMessage01,

    // 文件夹
    'archive' || 'folder-star' => HugeIcons.strokeRoundedFolderArchive,
    'folder-off' => HugeIcons.strokeRoundedFolderOff,
    'folder-add' => HugeIcons.strokeRoundedFolderAdd,

    'search' => HugeIcons.strokeRoundedSearch01,
    'scan' => HugeIcons.strokeRoundedQrCodeScan,
    'grid' => HugeIcons.strokeRoundedGridView,
    'burger' => HugeIcons.strokeRoundedHamburger01,
    'sliders' => HugeIcons.strokeRoundedSlidersHorizontal,
    'clock' => HugeIcons.strokeRoundedClock01,
    'clock-fill' => HugeIcons.strokeRoundedClock02,
    'fire' => HugeIcons.strokeRoundedFire,
    'chart' => HugeIcons.strokeRoundedChartLineData01,
    'bookmark' => HugeIcons.strokeRoundedBookmark02,
    'heart' => HugeIcons.strokeRoundedFavourite,
    'refresh' => HugeIcons.strokeRoundedRefresh,
    'sparkles' => HugeIcons.strokeRoundedSparkles,
    'globe' => HugeIcons.strokeRoundedGlobe,
    'plane' => HugeIcons.strokeRoundedAirplane01,
    'laptop' => HugeIcons.strokeRoundedLaptop,
    'calendar' => HugeIcons.strokeRoundedCalendar03,
    'shield' => HugeIcons.strokeRoundedSecurityLock,
    'clean' => HugeIcons.strokeRoundedCleaningBucket,
    'shirt' => HugeIcons.strokeRoundedShirt01,
    'info' => HugeIcons.strokeRoundedInformationCircle,
    'pencil' => HugeIcons.strokeRoundedPencilEdit01,
    'pie-chart' => HugeIcons.strokeRoundedPieChart,
    'timer' => HugeIcons.strokeRoundedTimer01,
    'user' => HugeIcons.strokeRoundedUserCircle,
    'star' => HugeIcons.strokeRoundedStar,
    'award' => HugeIcons.strokeRoundedAward01,
    'trophy' => HugeIcons.strokeRoundedChampion,
    _ => null,
  };
}

/// 未知键时的默认占位图标（封面/列表缩略图）
List<List<dynamic>> lianjiHugeIconFallback() => HugeIcons.strokeRoundedImage01;
