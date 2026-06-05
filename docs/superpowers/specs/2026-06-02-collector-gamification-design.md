# 收藏家养成体系 — 产品设计规格

> **状态**：待审阅  
> **日期**：2026-06-02  
> **产品**：链记（LinKee）  
> **目标**：促收藏（用户更愿意从其他 App 分享保存）  
> **方案**：方案一「收藏家养成」RPG 轻量版  
> **游戏化程度**：偏游戏化（等级、XP、每日任务、连收 streak、徽章墙）

---

## 1. 背景与问题

### 1.1 现状

链记已有以下反馈机制，但均不构成「收藏养成」闭环：

| 能力 | 位置 | 局限 |
|------|------|------|
| KPI 总收藏数 | 学习 Tab `_KpiGrid` | 纯数字，无里程碑庆祝 |
| 学习连续天 | 学习 Tab KPI | 衡量学习，不促分享 |
| 每日签到 | 我的 Tab `LianjiCheckInCard` | 与收藏行为无关 |
| IP 猫形象 | 空态 / Hero | 未参与收藏正向反馈 |

**缺失**：用户从 B 站/微信等 App 分享保存后，除 toast 外无即时成就感；收藏数增长无可回顾的成就沉淀。

### 1.2 产品约束

- **核心目标（用户确认）**：优先促收藏（A），非促学习。
- **游戏化程度（用户确认）**：偏游戏化（C）— 等级、XP、任务、streak、徽章。
- **品牌**：工具型学习收藏 App，不能喧宾夺主变成 Duolingo；需可关闭重度动效。
- **技术**：Flutter 本地优先；复用 `ShareSaveController`、`MineTab`、`CheckInService` 模式。

### 1.3 不做的内容（YAGNI）

- 排行榜 / 社交对比
- 付费双倍 XP / 会员等级加速
- 与学习 Session 混合计分（二期再考虑「学习徽章」）
- 赛季运营制（方案三，首版不做）
- 模拟经营场景升级（方案二，美术成本高）

---

## 2. 方案选型记录

| 方案 | 概要 | 结论 |
|------|------|------|
| **方案一：收藏家养成** | XP → 等级 → 徽章 → 任务 → 连收 streak | ✅ **采用** |
| 方案二：知识库扩建 | 书架/仓库视觉成长 | 否决：分享瞬间反馈弱、美术重 |
| 方案三：链记赛季 | 限时主题 + 限定徽章 | 否决：运营负担重，不适合首版 |

---

## 3. 核心循环

### 3.1 用户旅程

```mermaid
flowchart LR
    A[从其他 App 分享] --> B[审核页确认保存]
    B --> C[+XP 飘字 / IP 猫庆祝]
    C --> D{里程碑?}
    D -->|升级/徽章/任务| E[半屏庆祝 可关闭]
    D -->|否| F[完成返回]
    F --> G[我的页查看等级与任务]
    G --> H[次日继续分享维持连收]
```

### 3.2 设计原则

1. **分享链路内 ≤1.5s** 完成基础反馈（飘字 + 猫文案）。
2. 升级/徽章解锁可打断，但必须**一键关闭**，不阻塞 Share Extension 返回宿主 App。
3. **三条 streak 命名分离**：签到 streak / 连学 streak / **连收 streak**，文案不得混用「连续 X 天」而无前缀。
4. **重复挂链不给 XP**，防止刷分。

---

## 4. 数值体系

### 4.1 经验值（XP）来源

仅奖励**收藏相关行为**。

| 行为 | XP | 条件 |
|------|-----|------|
| 成功保存新碎片 | +10 | `confirmSave` 且 `isNew == true` |
| 当日首次收藏 | +5 | 当天第一条新碎片 |
| 首次收藏某平台 | +15 | 该平台第一次出现在库中 |
| 完成每日任务 | +20 ~ +50 | 见 §4.4 |
| 连收 streak 加成 | ×1.1 ~ ×1.5 | 作用于当次基础 XP，上限 ×1.5 |

**不计 XP**：

- `ParseState.alreadyExists` 仅挂链到链路
- 删除后重新导入同一 URL（`isNew == false`）
- 批量导入（若未来有）：单次事件 XP cap +50

### 4.2 等级（10 级）

| 等级 | 累计 XP | 称号 |
|------|---------|------|
| Lv.1 | 0 | 链记新手 |
| Lv.2 | 30 | 拾链学徒 |
| Lv.3 | 80 | 碎片猎人 |
| Lv.4 | 150 | 收藏能手 |
| Lv.5 | 250 | 策展学徒 |
| Lv.6 | 400 | 百链收藏家 |
| Lv.7 | 600 | 多平台达人 |
| Lv.8 | 900 | 知识库管理员 |
| Lv.9 | 1300 | 链记大师 |
| Lv.10 | 1800 | 传奇收藏家 |

等级由 `totalXp` 推导；UI 展示当前等级 + 距下一级进度条。

### 4.3 连收 Streak（收藏连续天）

| 字段 | 规则 |
|------|------|
| 触发 | 当天有 ≥1 条**新碎片**保存成功 |
| 累计 | 与昨日有连收则 +1，否则归零为 1 |
| 展示 | 我的页等级卡；保存成功时若 streak+1 显示横幅 |
| 命名 | UI 统一用 **「连收 N 天」**，区别于签到与学习 KPI |

日期比对使用本地 `yyyy-MM-dd`；若检测到日期跳跃 >1 天（改系统时间），streak 断开重计。

### 4.4 每日任务

每日 0 点（本地时区）刷新，展示 3 个槽位：**2 个固定 + 1 个随机**。

| 任务 ID | 描述 | XP | 类型 |
|---------|------|-----|------|
| `daily_save_1` | 今日收藏 1 条 | +20 | 固定 |
| `daily_save_3` | 今日收藏 3 条 | +40 | 固定 |
| `daily_new_platform` | 收藏一个新平台的内容 | +30 | 随机池 |
| `daily_streak_keep` | 保持连收不断 | +25 | 随机池 |
| `weekly_save_10` | 本周收藏满 10 条 | +80 | 周任务（占第 3 槽或独立条） |

任务入口：我的 Tab `CollectorDailyQuestCard`。完成时 toast：「任务完成 · +XX XP」。

---

## 5. 徽章体系

### 5.1 分类

**数量线**

| ID | 名称 | 条件 |
|----|------|------|
| `badge_first` | 初收藏 | 累计保存 1 条 |
| `badge_10` | 十链 | 累计 10 条 |
| `badge_50` | 五十链 | 累计 50 条 |
| `badge_100` | 百链 | 累计 100 条 |
| `badge_500` | 五百链 | 累计 500 条 |

**平台线**（Phase 2）

| ID | 名称 | 条件 |
|----|------|------|
| `badge_platform_3` | 三平台达人 | 3 个不同平台均有收藏 |
| `badge_platform_5` | 五平台通吃 | 5 个不同平台 |
| `badge_bilibili_20` | B站常客 | B 站来源 ≥20 条 |

**Streak 线**

| ID | 名称 | 条件 |
|----|------|------|
| `badge_streak_3` | 连收 3 天 | 连收 streak ≥3 |
| `badge_streak_7` | 连收 7 天 | ≥7 |
| `badge_streak_30` | 连收 30 天 | ≥30 |

**行为线**（Phase 3）

| ID | 名称 | 条件 |
|----|------|------|
| `badge_night_owl` | 夜猫子 | 22:00–06:00 保存累计 10 次 |
| `badge_early_bird` | 早起鸟 | 06:00–08:00 保存累计 10 次 |
| `badge_share_ext_50` | 分享达人 | 经 Share Extension 保存 50 次 |

### 5.2 成就页

- 路由：`/achievement`（或我的 → 成就）
- 布局：徽章网格；已解锁彩色 + 名称；未解锁灰色 + 进度（如 `37/50`）
- 顶部：当前等级、总 XP、连收 streak、下一目标提示

---

## 6. UI 与动效规格

### 6.1 触点地图

| 优先级 | 位置 | 内容 |
|--------|------|------|
| P0 | 分享审核页保存成功 | XP 飘字、IP 猫、升级/徽章半屏 |
| P0 | 我的 Tab | 等级卡 + 今日任务 + 连收 streak |
| P1 | 成就页 | 徽章墙 + 等级历程 |
| P2 | 学习 Tab KPI「总收藏」 | 可点击进成就页；可选等级角标 |
| P2 | 设置 | 「减少收藏庆祝动效」开关 |

### 6.2 保存成功庆祝（`CollectorSaveCelebration`）

**Layer 1（0–800ms，必现）**

- 成功勾选动画（弹性 scale，参考 `LianjiCheckInCard`）
- 飘字：`+{xp} XP`，右上淡出
- IP 猫 pop-in + 随机文案：
  - 「又捡到一条好链！」
  - 「收藏库 +1，猫很满意」
  - 「第 {n} 条了，继续囤！」

**Layer 2（里程碑，可关闭）**

- 升级：半屏 Bottom Sheet，「Lv.{n} {title}」
- 新徽章：图标翻转解锁
- 任务完成：toast
- 连收 +1：横幅「连收 {n} 天 🔥」

**设置：减少庆祝动效**

- 开启后：仅保留飘字，跳过猫 pop-in 与半屏庆祝

### 6.3 与现有 UI 的关系

- **签到卡**：保留，位于我的页；收藏家等级卡置于其下。
- **学习 Tab KPI**：「连续打卡」仍为学习 session streak，不改名；「总收藏」可链到成就页。
- **视觉**：沿用 `LianjiTokens` 色板；XP 飘字可用 muted-gold 系，不引入新主色。

---

## 7. 技术架构

### 7.1 新增文件

```
lib/core/services/
  collector_progress_service.dart    # XP、等级、streak、任务、持久化
  collector_badge_registry.dart      # 徽章定义与解锁判定（配置）
lib/domain/models/
  collector_profile.dart
  collector_quest.dart
  save_reward_result.dart            # 庆祝 UI 用的一次性结果
lib/modules/achievement/
  achievement_page.dart
  achievement_controller.dart
lib/shared/widgets/
  collector_level_bar.dart
  collector_save_celebration.dart
  collector_daily_quest_card.dart
```

### 7.2 存储

- **Hive box**：`collector_progress`（推荐，便于列表字段扩展）
- 与 `CheckInService`（SpUtils JSON）分离，避免 key 冲突

### 7.3 核心数据模型

```dart
class CollectorProfile {
  int totalXp;
  int collectionStreakDays;
  String? lastCollectionDate;       // yyyy-MM-dd
  int totalSavedCount;            // 历史累计新碎片数（徽章用）
  Set<String> platformFirstSaved; // 已触发「首平台」奖励的平台
  Set<String> unlockedBadgeIds;
  int shareExtensionSaveCount;
  List<QuestProgress> dailyQuests;
  String questsDateKey;           // 任务刷新日
  bool reduceCelebration;         // 用户设置
}

class SaveRewardResult {
  int xpGained;
  bool leveledUp;
  int? newLevel;
  String? newLevelTitle;
  List<String> newBadgeIds;
  List<String> completedQuestIds;
  bool streakIncreased;
  int collectionStreakDays;
  int totalSavedCount;
}
```

### 7.4 集成点

| 现有模块 | 改动 |
|----------|------|
| `ShareSaveController.confirmSave()` | 新碎片保存成功后调用 `CollectorProgressService.onFragmentSaved(fragment, {isNew, fromShareExtension})`，返回 `SaveRewardResult` |
| `share_module.dart` / 审核页 | `ParseState.saved` 时渲染 `CollectorSaveCelebration` |
| `MineController` / `MineTab` | 加载 `CollectorProfile`，展示等级卡与任务卡 |
| `IncomingShareCoordinator` | 已有 refresh 监听，成就数据随分享刷新 |
| 路由 / `main_module` | 注册 `/achievement` |

### 7.5 服务 API（草案）

```dart
class CollectorProgressService {
  Future<CollectorProfile> load();
  Future<SaveRewardResult> onFragmentSaved(Fragment f, {
    required bool isNew,
    bool fromShareExtension = false,
  });
  int levelFromXp(int totalXp);
  String titleForLevel(int level);
  List<BadgeDefinition> allBadges();
  List<BadgeDefinition> newlyUnlockable(CollectorProfile p);
}
```

---

## 8. 边界与防刷

| 场景 | 处理 |
|------|------|
| 重复挂链同碎片 | `isNew: false`，无 XP |
| 删碎片再存同 URL | 若 fragment id 新建但 URL 已存在，按产品规则：不计 `totalSavedCount` 增量（需在 service 内用 URL 去重表或查库） |
| 批量导入 | 单次 `onFragmentSaved` 批处理，XP cap +50/次 |
| 改系统时间 | streak 日期差 >1 天则断 streak |
| 离线 | 本地计分与庆祝正常 |

**URL 去重建议**：`CollectorProfile` 或独立 Set 记录已计数的 `canonicalUrl` 哈希，防止删了再存刷徽章。

---

## 9. 分期交付

### Phase 1（1–1.5 周）— MVP

- [ ] `CollectorProgressService` + Hive 持久化
- [ ] XP、10 级、连收 streak
- [ ] `ShareSaveController` 挂钩 + 保存成功飘字/基础庆祝
- [ ] 数量线徽章 5 个 + 成就页只读
- [ ] 我的页等级条

**Phase 1 验收标准**

1. 新收藏 1 条 → +XP 飘字，`totalSavedCount` +1
2. 连收 2 天 → 显示「连收 2 天」；断一天归零
3. 达 Lv.2 → 升级反馈出现
4. 满 10 条 → 「十链」徽章解锁并在成就页可见
5. 重复挂链 → 无 XP
6. 签到 / 连学 / 连收 文案不混淆

### Phase 2（~1 周）

- [ ] 每日 3 任务 + 周任务
- [ ] 平台线徽章 + 首平台 XP +15
- [ ] 学习 Tab 总收藏格跳转成就页

### Phase 3（~0.5 周）

- [ ] 升级/徽章半屏动效打磨
- [ ] 行为线徽章（夜猫子、分享达人等）
- [ ] 设置项「减少收藏庆祝动效」
- [ ] 埋点：保存庆祝曝光、任务完成率、成就页 PV

---

## 10. 测试要点

| 类型 | 用例 |
|------|------|
| 单元 | `levelFromXp` 边界；streak 跨日/断日；任务刷新；徽章解锁条件 |
| 集成 | `confirmSave` → `SaveRewardResult` → UI 庆祝 |
| 手动 | Share Extension 保存后返回微信；快速连存 3 条触发任务；改日期测 streak |
| 回归 | 签到、学习 KPI、分享去重逻辑不受影响 |

---

## 11. 开放问题（实现前确认）

1. **删了再存同 URL 是否算新收藏？** 当前 spec 倾向 **不算**（防刷）；若产品希望算，需改 URL 去重策略。
2. **徽章图标**：首版用 HugeIcon / emoji 占位，还是出 15 枚定制小图标？
3. **周任务** 是独立卡片还是挤入每日 3 槽之一？

---

## 12. 变更记录

| 日期 | 说明 |
|------|------|
| 2026-06-02 | 初稿：方案一收藏家养成，用户确认目标 A + 游戏化 C |
