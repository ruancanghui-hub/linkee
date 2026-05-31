import 'package:get/get.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/modules/days_matter/days_matter_controller.dart';

/// 里程碑分组配置：每个 bucket 的天数上限（含）。
///
/// 注意：bucket[0]（today, d=0）被排除是设计决策——今日事件已在 Dashboard Tab 展示，
/// 里程碑页面聚焦于「即将到来」的事件（d >= 1）。
///
/// [bucketIndex] 用于在 [MilestoneController.bucketedEvents] 中定位对应 bucket。
class MilestoneBucket {
  /// 用于 [bucketedEvents] 数组索引的命名常量
  static const int idxToday = 0;      // d = 0（今日）—— 保留但不在里程碑页展示
  static const int idxThisWeek = 1;   // 0 < d ≤ 7
  static const int idxThisMonth = 2;  // 7 < d ≤ 30
  static const int idxThisYear = 3;   // 30 < d ≤ 365
  static const int idxLater = 4;      // d > 365
  /// 包含的最大天数距离（含）。
  /// bucket[0]=0（今日），bucket[1]=7（7天内），bucket[2]=30（30天内），以此类推。
  final int maxDistInclusive;

  const MilestoneBucket(this.maxDistInclusive);
}

/// 里程碑控制器：管理分组配置，将事件列表按「与今天的天数距离」分配到各 bucket。
class MilestoneController extends GetxController {
  MilestoneController(this._daysCtrl);

  final DaysMatterController _daysCtrl;

  /// 分组定义（按 maxDistInclusive 升序）
  ///
  /// bucketedEvents 返回的数组索引对应：
  /// - [0]: today (d = 0) — 保留位置但不使用（今日事件归 Dashboard）
  /// - [1]: thisWeek (0 < d ≤ 7)
  /// - [2]: thisMonth (7 < d ≤ 30)
  /// - [3]: thisYear (30 < d ≤ 365)
  /// - [4]: later (d > 365)
  static const buckets = [
    MilestoneBucket(0),    // today — 保留但不在里程碑页展示
    MilestoneBucket(7),   // thisWeek: 0 < d ≤ 7
    MilestoneBucket(30),  // thisMonth: 7 < d ≤ 30
    MilestoneBucket(365), // thisYear: 30 < d ≤ 365
    MilestoneBucket(99999), // later: d > 365
  ];

  /// 返回所有 bucket 的事件列表（每个 bucket 内按距离升序）。
  /// bucket[0]（今日）始终为空数组——设计决策。
  List<List<DayEvent>> get bucketedEvents {
    final sorted = _daysCtrl.sortedEvents;
    final result = <List<DayEvent>>[];
    int prevMax = -1;
    for (final bucket in buckets) {
      result.add(_inRange(sorted, prevMax, bucket.maxDistInclusive));
      prevMax = bucket.maxDistInclusive;
    }
    return result;
  }

  List<DayEvent> _inRange(List<DayEvent> sorted, int minExcl, int maxIncl) {
    return sorted.where((e) {
      final d = daysDistanceFromToday(e.date);
      return d > minExcl && d <= maxIncl;
    }).toList();
  }

  DaysMatterController get daysCtrl => _daysCtrl;
}
