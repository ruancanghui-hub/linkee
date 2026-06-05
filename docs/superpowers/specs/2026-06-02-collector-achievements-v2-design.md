# 收藏家成就图鉴 v2 — 产品设计规格

> **状态**：待审阅  
> **日期**：2026-06-02  
> **产品**：链记（LinKee）  
> **依赖**：`2026-06-02-collector-gamification-design.md`（v1 收藏家养成，已实现）  
> **策略**：方案一「图鉴扩展包」+ 用户选择 **C（先广后深）**  
> **目标**：成就更多（14→32）、体验感更强，仍优先促收藏

---

## 1. 背景

### 1.1 v1 现状（已实现）

| 维度 | 内容 |
|------|------|
| 徽章 | 14 枚，4 组 |
| 等级 | 10 级 + XP + 连收 streak |
| 任务 | 每日 3 项 + 本周挑战 |
| 庆祝 | 保存飘字、猫、徽章翻转半屏、升级半屏 |
| 成就页 | 分组网格 + 顶部摘要 |

### 1.2 用户诉求

- **更多成就**：收藏行为有可收集、可期待的长期目标  
- **更强体验**：解锁时有记忆点，成就页有「下一步」指引  
- **节奏**：先扩徽章与页面（广），再统一打磨动效（深）

### 1.3 方案选型

| 方案 | 结论 |
|------|------|
| **方案一：图鉴扩展包** | ✅ 采用 |
| 方案二：套装相册 / 收藏馆场景 | 否决（美术重，不符合先广） |
| 方案三：周常平台挑战 | 否决（偏运营，与永久图鉴冲突） |

第二期从方案二仅借鉴：**套装集满 → 称号 toast**，不做大图鉴场景。

### 1.4 不做的内容（YAGNI）

- 排行榜 / 社交对比  
- 赛季限定徽章（仍不做）  
- 第一期不做：tier 粒子、分享 PNG、隐藏款全屏闪卡（属 Phase B）  
- 付费加速 / 双倍 XP  

---

## 2. 徽章图鉴扩展（14 → 32）

### 2.1 分组结构（6 组）

| 组 | v1 | 新增 | 合计 |
|----|-----|------|------|
| 收藏里程 | 5 | +3 | 8 |
| 连收打卡 | 3 | +2 | 5 |
| 平台探索 | 3 | +6 | 9 |
| 收藏家习惯 | 3 | +4 | 7 |
| **收藏爆发**（新） | 0 | +4 | 4 |
| **隐藏成就**（新） | 0 | +4 | 4 |
| **合计** | 14 | **+18** | **32** |

**兼容原则**：保留 v1 全部 14 个 `badge_*` ID，只增不删；老用户已解锁进度不变。

### 2.2 徽章元数据扩展

```dart
class BadgeDefinition {
  // 现有字段 ...
  final BadgeTier tier;      // bronze | silver | gold
  final bool hidden;         // 隐藏款
  final String? flavorLine; // Phase B：IP 猫台词（第一期可空）
  final String? setId;       // 套装 ID，如 platform_explorer
}

enum BadgeTier { bronze, silver, gold }
```

### 2.3 完整徽章清单

#### 收藏里程（8）

| ID | 名称 | 条件 | Tier |
|----|------|------|------|
| `badge_first` | 初收藏 | 累计 1 | 铜 |
| `badge_10` | 十链 | 累计 10 | 铜 |
| `badge_25` | 廿五链 | 累计 25 | 铜 |
| `badge_50` | 五十链 | 银 |
| `badge_100` | 百链 | 银 |
| `badge_200` | 双百链 | 累计 200 | 银 |
| `badge_500` | 五百链 | 金 |
| `badge_1000` | 千链传说 | 累计 1000 | 金 |

#### 连收打卡（5）

| ID | 名称 | 条件 |
|----|------|------|
| `badge_streak_3` | 连收 3 天 | streak ≥3 |
| `badge_streak_7` | 连收 7 天 | ≥7 |
| `badge_streak_14` | 连收 14 天 | ≥14 |
| `badge_streak_30` | 连收 30 天 | ≥30 |
| `badge_streak_60` | 连收 60 天 | ≥60 |

#### 平台探索（9）— 套装 `platform_explorer`

| ID | 名称 | 条件 |
|----|------|------|
| `badge_platform_3` | 三平台达人 | 3 平台各有收藏 |
| `badge_platform_5` | 五平台通吃 | 5 平台 |
| `badge_bilibili_20` | B站常客 | bilibili ≥20 |
| `badge_zhihu_10` | 知乎深潜 | zhihu ≥10 |
| `badge_wechat_10` | 公众号剪藏 | wechat ≥10 |
| `badge_xhs_10` | 小红书种草 | xiaohongshu ≥10 |
| `badge_weibo_10` | 微博冲浪 | weibo ≥10 |
| `badge_web_20` | 万维漫游 | web ≥20 |
| `badge_all_platform` | 全平台集邮 | 7 平台各 ≥1 |

#### 收藏家习惯（7）

| ID | 名称 | 条件 |
|----|------|------|
| `badge_night_owl` | 夜猫子 | 22:00–06:00 保存累计 10 |
| `badge_early_bird` | 早起鸟 | 06:00–08:00 保存累计 10 |
| `badge_share_ext_10` | 分享新手 | Share Extension 保存 10 |
| `badge_share_ext_50` | 分享达人 | 扩展保存 50 |
| `badge_image_20` | 图链收藏家 | 带本地/分享图保存 20 |
| `badge_tag_10` | 标签达人 | 累计 10 个不同标签 |
| `badge_chain_10` | 链路策展人 | 单链路碎片数 ≥10 |

#### 收藏爆发（4）— 新组

| ID | 名称 | 条件 |
|----|------|------|
| `badge_day_3` | 今日三连 | 当日新收藏 3 |
| `badge_day_5` | 今日五连 | 当日 5 |
| `badge_day_10` | 囤链狂魔 | 当日 10 |
| `badge_weekend_6` | 周末收藏家 | 当周周六日合计新收藏 ≥6 |

#### 隐藏成就（4）— `hidden: true`

| ID | 名称 | 条件 | 解锁后猫文案（Phase B 用） |
|----|------|------|---------------------------|
| `badge_hidden_midnight` | 午夜拾链 | 00:00–04:00 首次新收藏 | 「猫也没睡，陪你捡链」 |
| `badge_hidden_hoarder` | 只囤不学 | 累计收藏 ≥50 且 mastered=0 | 「先囤再说，猫懂你」 |
| `badge_hidden_speed_hour` | 一小时三连 | 1 小时内新收藏 3 条 | 「手速比猫快」 |
| `badge_hidden_veteran` | 链记元老 | 注册 ≥30 天且收藏 ≥30 | 「老朋友的收藏馆」 |

隐藏款在成就页未解锁时：**不显示进度数字**，标题 `???`，描述「解锁条件保密」。

---

## 3. 数据模型扩展

### 3.1 CollectorProfile 新增字段

| 字段 | 类型 | 用途 |
|------|------|------|
| `imageSaveCount` | int | 图链收藏家 |
| `usedTagKeys` | Set\<String\> | 标签达人 |
| `maxChainFragmentCount` | int | 链路策展人（保存时对比目标链路节点数） |
| `maxDaySaveCount` | int | 单日最高收藏（爆发徽章） |
| `weekendSaveCount` | int | 当周周末收藏数 |
| `weekendQuestWeekKey` | String | 与现有周任务周键复用或同逻辑 |
| `recentSaveTimestampsMs` | List\<int\> | 最近 N 次保存时间（最多 10），用于一小时三连 |
| `unlockedBadgeDates` | Map\<String, String\> | 徽章 ID → 解锁日期 yyyy-MM-dd |
| `completedSetIds` | Set\<String\> | 已领取套装奖励 |
| `displayTitleOverride` | String? | 套装称号，如「多平台收藏家」 |

已有字段继续复用：`platformSaveCounts`、`shareExtensionSaveCount`、`nightSaveCount`、`earlySaveCount`、`todaySaveCount`。

### 3.2 保存时统计更新（`onFragmentSaved`）

1. `imageSaveCount++` 若 `fragment.localCoverPath != null` 或分享带 `sourceImagePath`  
2. 合并 `fragment.tags` 入 `usedTagKeys`  
3. 查询目标 `chainId` 节点数 → 更新 `maxChainFragmentCount`  
4. `todaySaveCount` 更新后 → `maxDaySaveCount = max(max, today)`  
5. 若周六日 → `weekendSaveCount++`（周键变化时归零）  
6. `recentSaveTimestampsMs` 追加当前 ms，保留最近 10 条  
7. `masteredCount`：`FragmentRepository` 查询 `learnStatus == mastered` 数量（隐藏款）  
8. `joinDays`：`LocalProfileService.joinDays`（链记元老）  

### 3.3 套装完成

- **套装 ID**：`platform_explorer`  
- **条件**：平台探索组 9 枚全部 `isUnlocked`  
- **奖励**：toast「套装完成 · 多平台收藏家」；`displayTitleOverride = '多平台收藏家'`（永久，直至用户改昵称逻辑覆盖或单独清除）  
- **防重复**：`completedSetIds` 记录  

---

## 4. 成就页 UI（Phase A）

### 4.1 布局

```text
成就页
├── 顶部摘要卡（Lv / XP / 连收 / 已解锁 n/32 / 进度条）
├── 「即将解锁」横滑（最多 3 张）
├── 套装进度（平台探索 x/9 + 线性进度）
└── 6 组徽章 Accordion（默认全展开，可折叠）
    └── 隐藏组成组内 ??? 卡片
```

### 4.2 「即将解锁」

- 候选：未解锁 && !hidden 的徽章  
- 排序：`progress / target` 降序，取 Top 3  
- 卡片：名称、进度条、`current/target`  
- 点击：滚动至对应徽章 + 0.8s 粉色描边脉冲  

### 4.3 隐藏款 UI

| 状态 | 展示 |
|------|------|
| 未解锁 | 锁图标、`???`、无进度 |
| 已解锁 | 正常 + 「隐藏」角标 + 解锁日期 |

### 4.4 入口增强

- 保存成功页底部：文字链「查看成就 ›」→ `/achievement/`  
- 现有：我的等级卡、学习 Tab 总收藏角标  

---

## 5. 保存瞬间体验（Phase A 改动）

### 5.1 多徽章解锁队列

- 同一次保存解锁多枚徽章时：**队列依次**弹出翻转半屏，间隔 **400ms**  
- 升级半屏排在**所有新徽章之后**  
- 「减少庆祝动效」开启：跳过队列与半屏，仅飘字 + 任务 toast  

### 5.2 Phase B（深体验，本 spec 不实现）

| 能力 | 说明 |
|------|------|
| Tier 动效 | 铜/银/金不同粒子色 |
| IP 猫台词 | `flavorLine` 展示在半屏底部 |
| 隐藏闪卡 | 隐藏款专属 1.2s 全屏 |
| 分享图 | 单枚徽章 PNG 导出 |

---

## 6. 技术落点

### 6.1 主要修改文件

| 文件 | 改动 |
|------|------|
| `collector_badge_registry.dart` | 32 枚定义、tier/hidden/setId、6 组、套装判定 |
| `collector_profile.dart` | 新字段 JSON 序列化 |
| `collector_progress_service.dart` | 统计更新、套装奖励、即将解锁计算 API |
| `achievement_page.dart` | 即将解锁条、套装条、隐藏款样式、折叠组 |
| `achievement_controller.dart` | `nearUnlockBadges`、`setProgress` |
| `collector_save_celebration.dart` | 徽章队列、查看成就链接 |
| `collector_milestone_sheet.dart` | 支持 tier 色边（Phase A 仅预留） |
| `share_save_controller.dart` | 传 chainId / image / tags 给 service |

### 6.2 新增 API（草案）

```dart
List<BadgeDefinition> nearUnlockBadges(CollectorProfile p, {int limit = 3});
BadgeSetProgress? platformExplorerProgress(CollectorProfile p);
```

### 6.3 测试要点

| 用例 | 预期 |
|------|------|
| 当日第 3 条新收藏 | `badge_day_3` 解锁 |
| 7 平台各 1 条 | `badge_all_platform` 解锁 |
| 隐藏款未解锁 | 成就页无进度数字 |
| 平台组 9/9 | 套装 toast + `displayTitleOverride` |
| 一次保存解锁 2 徽章 | 半屏队列 2 次，间隔 ≥400ms |
| v1 用户升级 | 旧 14 枚解锁状态保留 |

---

## 7. 分期交付

### Phase A — 图鉴扩展（1–1.5 周）

- [ ] 32 徽章 + 6 组 + hidden/tier 元数据  
- [ ] Profile 字段 + `onFragmentSaved` 统计  
- [ ] 成就页：即将解锁、套装条、隐藏 UI  
- [ ] 多徽章解锁队列  
- [ ] 保存成功「查看成就」链接  

**验收标准**

1. 成就页显示 32 枚（隐藏未解锁为 ???）  
2. 即将解锁条最多 3 项且可点击定位  
3. 平台 9 枚集满触发套装 toast  
4. 单元测试覆盖 `badge_day_3`、`badge_all_platform`、隐藏款判定  
5. v1 徽章 ID 与进度无回归  

### Phase B — 深体验（0.5–1 周）

- [ ] Tier 粒子 / 边框色  
- [ ] `flavorLine` 猫台词  
- [ ] 隐藏款全屏闪卡  
- [ ] （可选）徽章分享图  

---

## 8. 开放问题

1. **「只囤不学」** 是否保留？当前保留为梗向隐藏款；若产品介意负面暗示可改为「收藏满 50」普通银章。  
2. **套装称号** 永久展示在等级卡旁，还是仅成就页展示？当前 spec：**等级卡副标题可显示 `displayTitleOverride`**。  
3. **徽章图标** Phase A 继续 HugeIcon，是否后续换 32 枚定制小图？  

---

## 9. 变更记录

| 日期 | 说明 |
|------|------|
| 2026-06-02 | 初稿：方案一图鉴扩展包，先广后深，用户确认 C + 方案一 + OK |
