# 链记 · 广告变现设计（开屏 + 激励视频）

> **状态**：已确认（2026-06-12）  
> **日期**：2026-06-12  
> **范围**：v1 仅两种广告；海外 AdMob；个人开发者可维护  
> **关联**：`Product-Spec.md`、`docs/APP_STORE_REVIEW_CHECKLIST.md`、`assets/legal/privacy_*.md`

---

## 1. 决策摘要

| 项 | 决定 |
|----|------|
| 广告平台 | **Google AdMob**（Flutter `google_mobile_ads`，覆盖海外主流市场） |
| 广告形式 v1 | **开屏广告（App Open）** + **激励视频（Rewarded）** |
| 不做 v1 | Banner、插屏（Tab 切换）、学习模式内任何广告、Share Extension 内广告 |
| 变现结构 | 广告补贴免费用户；**VIP 终身版上线后：免全部广告 + 无限链路**（与现有 IAP 规划一致） |
| 地域 | **默认仅对海外 Store 用户展示**（见 §6）；中国大陆 Store 暂不投放 |

---

## 2. 产品目标与约束

### 2.1 目标

- 个人开发者低运维成本增加收入
- 不破坏「学习工具」核心体验
- App Store / Google Play 提审合规

### 2.2 硬约束（合规 + 体验）

1. **Share Extension、分享审核页、链路学习模式**：零广告  
2. **开屏广告**：仅冷启动或距上次展示 ≥ **6 小时**  
3. **激励视频**：必须用户主动点击「观看广告解锁」，看完才发放奖励  
4. **隐私政策 / App Privacy / 应用内说明**：上线前必须更新（当前文档写「无广告」）  
5. **儿童**：非儿童 App；广告 SDK 配置为非面向儿童  
6. **未配置正式 Ad Unit 或加载失败**：静默跳过，不阻塞主流程  

---

## 3. 免费用户链路配额（激励视频）

当前代码**无链路数量上限**。v1 引入配额层，VIP 绕过。

### 3.1 配额规则

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `baseChainLimit` | **5** | 免费用户无需看广告即可创建的链路数 |
| `bonusPerReward` | **+1** | 每完整观看 1 次激励视频增加的可创建链路数 |
| `maxBonusChains` | **5** | 激励累计上限（免费最多 **10** 条链路） |
| `rewardCooldown` | **0** | v1 不设冷却；若后续滥用再加（如 30 分钟/次） |

**计数方式**：按用户已创建链路总数（含默认链路）对比 `effectiveLimit = base + bonusEarned`。

### 3.2 触发点

| 场景 | 行为 |
|------|------|
| 链路列表点「+」新建 | 若 `count >= effectiveLimit` → 弹 Sheet：说明限额 +「观看广告 +1 条额度」+「升级 VIP（即将推出）」 |
| 碎片详情「新建链路」 | 同上 |
| 已达 `maxBonusChains` 且仍满额 | 仅提示「已达免费上限，请删除旧链路或等待 VIP」 |

### 3.3 奖励发放

- **仅在** `RewardedAd.onUserEarnedReward` 回调后写入 `bonusEarned`（本地 Hive/SP）  
- 广告未播完、加载失败、用户关闭 → **不发放**  
- 本地持久化：`chain_quota_bonus`（int）、`chain_quota_base`（常量 5）

### 3.4 VIP 用户

- `VipService.isVip == true` → **无配额限制**，不展示任何广告入口  
- VIP 未上架前：隐藏购买按钮，激励 Sheet 只保留「看广告解锁」

---

## 4. 开屏广告（App Open）

### 4.1 展示时机

```
冷启动 → 法律同意门（若首次）→ Splash 品牌动画（可并行加载广告）
       → 若满足展示条件 → App Open 全屏
       → 关闭/超时 → 进入 Main
```

| 条件 | 展示开屏广告 |
|------|----------------|
| VIP 用户 | 否 |
| 距上次 App Open 展示 < 6h | 否（从后台回前台不弹） |
| 首次安装未完成隐私/协议同意 | 否 |
| AdMob 未初始化 / 加载失败 | 否（直接进 Main） |
| 海外广告区域判定通过 | 是 |
| Debug / TestFlight 测试开关 | 可用测试 ID |

### 4.2 与现有 Splash 关系

- 保留现有 3s 品牌 Splash（`splash_page.dart`）  
- App Open 在 **Splash 结束后、进 Main 前** 全屏展示（非叠加在品牌页上，避免审核认为误导点击）  
- 广告最长等待 **2s** 加载，超时则跳过  
- 广告展示最长 **5s** 可跳过（若 AdMob 提供 Skip，遵循 SDK；否则等关闭）

### 4.3 频控

- 本地记录 `last_app_open_ad_at`  
- 间隔默认 **6 小时**  
- 单日上限 **8 次**（防止异常循环冷启动刷广告）

---

## 5. 激励视频（Rewarded）

### 5.1 入口 UI（链路配额 Sheet）

```
┌─────────────────────────────────┐
│  免费版最多 N 条链路               │
│  当前已用 X / N                    │
│                                  │
│  [ 观看短视频，+1 条链路额度 ]      │  ← 主按钮
│  [ 取消 ]                         │
└─────────────────────────────────┘
```

- 文案必须说明：**观看完整视频后才增加额度**  
- 加载中：按钮 disabled + loading  
- 失败：Toast「广告暂不可用，请稍后再试」

### 5.2 预加载

- App 启动后（Main 进入后）后台 `RewardedAd.load`  
- 每次展示成功后立即预加载下一条  

---

## 6. 海外广告（地域策略）

### 6.1 平台选择

**Google AdMob** — 个人开发者海外首选：

- Flutter 官方插件 `google_mobile_ads`  
- 覆盖 App Store 非中国区、Google Play 全球（除受限地区）  
- 支持 App Open + Rewarded  
- 提供 **UMP**（User Messaging Platform）处理 GDPR 同意  

### 6.2 地域判定（v1 简单策略）

```dart
bool get shouldShowAds {
  if (kDebugMode && useTestAds) return true;
  if (isVip) return false;
  // Storefront / 系统地区非 CN
  return !isChinaMainlandStoreOrRegion;
}
```

| 来源 | 用途 |
|------|------|
| iOS `SKStorefront` / Android `billing country` | 判断是否中国区 Store |
| 系统 `locale`/ `region` 作兜底 | CN 则不请求广告 |

**中国区**：v1 **不初始化 AdMob**，不展示广告，链路配额仍生效（仅无法通过广告扩容 → 引导删链路或等 VIP）。

### 6.3 隐私与合规（海外）

| 要求 | 做法 |
|------|------|
| GDPR（EEA/UK） | AdMob **UMP** 首次启动弹同意；未同意前仅非个性化广告 |
| ATT（iOS） | v1 默认 **非个性化广告**，**不请求 IDFA**，App Privacy 选「不用于追踪」 |
| App Store Connect 隐私问卷 | 增加：广告数据、设备 ID（若 SDK 收集）、第三方广告 |
| 隐私政策 URL | 更新 `privacy_zh.md` / `privacy_en.md` 及 GitHub Pages |
| COPPA | AdMob 后台标记 App **非面向儿童** |
| Google Play | Data safety 表单对齐 AdMob 数据披露 |

### 6.4 Ad Unit 规划（占位，Connect 创建后替换）

| 类型 | 用途 | 配置位置 |
|------|------|----------|
| App Open | 冷启动 | `env` / `--dart-define=ADMOB_APP_OPEN_UNIT_ID` |
| Rewarded | 链路 +1 | `--dart-define=ADMOB_REWARDED_UNIT_ID` |
| App ID | AdMob 应用 | iOS `Info.plist` GADApplicationIdentifier；Android `AndroidManifest` |

开发阶段使用 Google **测试 Unit ID**，提审前换正式 ID。

---

## 7. 技术架构

### 7.1 模块划分

```
lib/core/ads/
  ad_config.dart           # Unit ID、开关、地域
  ad_consent_service.dart  # UMP 同意流（海外 EEA）
  ad_app_open_service.dart # 加载/展示/频控
  ad_rewarded_service.dart # 加载/展示/回调
  chain_quota_service.dart # 配额计算 + 持久化
```

### 7.2 依赖

```yaml
dependencies:
  google_mobile_ads: ^6.0.0  # 以 pub 最新兼容版为准
```

### 7.2 初始化顺序

```
appBootstrap()
  → EnvConfig / VIP 状态
  → if (shouldShowAds) MobileAds.instance.initialize()
  → if (EEA) AdConsentService.requestConsent()
  → 预加载 AppOpen + Rewarded（不阻塞 UI）
```

### 7.3 与现有代码集成点

| 文件 | 改动 |
|------|------|
| `lib/bootstrap/app_bootstrap.dart` | 初始化 AdMob |
| `lib/modules/splash/splash_controller.dart` | Splash 完成后触发 App Open |
| `lib/modules/chain/chain_list_page.dart` | 新建前检查配额 |
| `lib/modules/chain/chain_editor_controller.dart` | 保存新链路前检查配额 |
| `lib/modules/fragment/fragment_detail_page.dart` | 新建链路入口检查配额 |
| `lib/core/services/vip_service.dart` | VIP 跳过广告与配额 |
| `assets/legal/privacy_*.md` | 广告与第三方披露 |
| `ios/Runner/Info.plist` | GADApplicationIdentifier、SKAdNetworkItems |
| `android/app/src/main/AndroidManifest.xml` | APPLICATION_ID meta-data |

### 7.4 错误处理

- 所有广告 API **try/catch**，失败只打日志 + 用户无感知降级  
- **永不**因广告失败阻止收藏、学习、建链（在配额内）  

---

## 8. 上架合规清单（本版本）

### 8.1 提审前必改

- [ ] 更新隐私政策网页与 App 内文案（广告、AdMob、关闭个性化路径）  
- [ ] App Store Connect → App 隐私：广告相关数据类型  
- [ ] 「是否用于追踪」：非个性化方案选 **否**  
- [ ] 审核备注：说明开屏仅冷启动/4h 间隔、激励视频为可选、Extension 无广告  
- [ ] 测试账号说明：海外区测试步骤  
- [ ] `GADApplicationIdentifier` 与正式 Ad Unit 已配置  

### 8.2 审核备注模板（英文）

```
LinKee uses Google AdMob for overseas users only:
1. App Open ad: cold start only, max once per 6 hours, not shown in Share Extension or study mode.
2. Rewarded ad: optional; user taps to watch a video to increase free chain limit (+1 per completed view).
3. No ads for VIP users (when IAP is enabled).
4. China storefront: ads disabled.
Privacy Policy URL updated to describe ad data collection.
```

### 8.3 风险与规避

| 风险 | 规避 |
|------|------|
| 4.2 垃圾应用 | 频控 + 可选激励 + 核心路径无广告 |
| 5.1.1 隐私 | 政策与问卷一致 |
| 开屏误导点击 | 品牌 Splash 与广告分屏展示 |
| 中国区 AdMob 不可用 | 地域开关关闭广告 |
| 链路配额引发差评 | base=5 可调整；VIP 无限 |

---

## 9. 验收标准

### 9.1 开屏广告

- [ ] 海外区、非 VIP、冷启动且距上次 ≥6h：展示 App Open（或加载失败跳过）  
- [ ] 6h 内再次冷启动：不展示  
- [ ] VIP：永不展示  
- [ ] 中国区：永不展示  
- [ ] Share Extension 流程不受影响  

### 9.2 激励视频

- [ ] 免费用户第 **6** 条链路创建时弹出配额 Sheet  
- [ ] 完整观看后 `effectiveLimit` +1，可成功创建  
- [ ] 中途关闭不增加额度  
- [ ] 达到 10 条上限后提示清晰  
- [ ] VIP 无限制、无 Sheet  

### 9.3 合规

- [ ] 隐私政策含 AdMob 章节  
- [ ] EEA 用户首次见 UMP（若启用）  
- [ ] TestFlight 可用测试广告 ID 验证  

---

## 10. 后续迭代（非 v1）

- VIP 终身版上架：Connect 商品 `com.nightelf.linkee.vip.lifetime`  
- Banner（列表底）仅在数据证明开屏+激励不足时考虑  
- 激励冷却、每日次数上限（防刷）  
- 中国区单独 SDK（若要做国内 Store 广告，需另立项）  

---

## 11. 已确认参数

| 参数 | 确认值 |
|------|--------|
| 免费基础链路数 | **5** |
| 免费最多链路数 | **10**（激励最多 +5） |
| 开屏间隔 | **6 小时** |
| 中国区 | 完全关闭广告 |
