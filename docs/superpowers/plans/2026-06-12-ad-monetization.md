# 广告变现（开屏 + 激励视频）Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为链记接入海外 AdMob：冷启动 App Open 广告（6 小时间隔）+ 激励视频扩容链路配额（免费 5 条起，最多 10 条），VIP 免广告且无限链路。

**Architecture:** 新增 `lib/core/ads/` 模块（配置、地域、UMP 同意、App Open、Rewarded、配额服务）；`ChainQuotaService` 在新建链路前 gate；`SplashController` 在品牌 Splash 结束后尝试 App Open 再进 Main；中国区 / VIP 不初始化广告。

**Tech Stack:** Flutter 3.x, `google_mobile_ads`, GetX, flutter_modular, SharedPreferences, `in_app_purchase`（已有 VipService）

**Spec:** `docs/superpowers/specs/2026-06-12-ad-monetization-design.md`

**已确认参数：**
- `baseChainLimit = 5`
- `maxTotalChains = 10`（`maxBonusChains = 5`）
- `appOpenMinInterval = 6 hours`
- 中国区 Store：不展示广告

---

## 文件结构

| 文件 | 职责 |
|------|------|
| `lib/core/ads/ad_config.dart` | Unit ID、常量、测试 ID、shouldShowAds |
| `lib/core/ads/ad_region_service.dart` | 是否中国区 / 是否海外可投 |
| `lib/core/ads/ad_consent_service.dart` | UMP GDPR 同意 |
| `lib/core/ads/ad_app_open_service.dart` | App Open 加载、频控、展示 |
| `lib/core/ads/ad_rewarded_service.dart` | Rewarded 加载、展示、回调 |
| `lib/core/ads/chain_quota_service.dart` | 配额计算、持久化、canCreateChain |
| `lib/modules/ads/chain_quota_sheet.dart` | 配额用尽 BottomSheet |
| `test/chain_quota_service_test.dart` | 配额单元测试 |
| `test/ad_app_open_service_test.dart` | 频控逻辑测试（纯 Dart） |
| 修改：`env_config.dart` | AdMob dart-define |
| 修改：`app_bootstrap.dart` | 初始化 AdMob + 注册服务 |
| 修改：`splash_controller.dart` | Splash 后 App Open |
| 修改：`chain_list_page.dart` | 新建前 gate |
| 修改：`chain_editor_controller.dart` | 保存前 gate |
| 修改：`fragment_detail_page.dart` | 新建链路 gate |
| 修改：`pubspec.yaml` | google_mobile_ads |
| 修改：`ios/Runner/Info.plist` | GADApplicationIdentifier + SKAdNetwork |
| 修改：`android/app/src/main/AndroidManifest.xml` | AdMob App ID |
| 修改：`assets/legal/privacy_zh.md` / `privacy_en.md` | AdMob 披露 |
| 修改：`docs/APP_STORE_REVIEW_CHECKLIST.md` | 广告合规项 |

---

## Task 1: 配额服务（纯 Dart，无 SDK）

**Files:**
- Create: `source/src/lib/core/ads/chain_quota_service.dart`
- Create: `source/src/test/chain_quota_service_test.dart`
- Modify: `source/src/lib/bootstrap/app_bootstrap.dart`（注册 Get.put）

- [ ] **Step 1: 写失败测试**

```dart
// source/src/test/chain_quota_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/ads/chain_quota_service.dart';

void main() {
  test('free user base limit is 5', () {
    final svc = ChainQuotaService.inMemory();
    expect(svc.effectiveLimit(isVip: false), 5);
  });

  test('bonus increases limit up to 10', () {
    final svc = ChainQuotaService.inMemory(bonusEarned: 3);
    expect(svc.effectiveLimit(isVip: false), 8);
    svc.grantRewardBonus();
    svc.grantRewardBonus();
    expect(svc.effectiveLimit(isVip: false), 10);
    svc.grantRewardBonus(); // capped
    expect(svc.effectiveLimit(isVip: false), 10);
  });

  test('vip has unlimited', () {
    final svc = ChainQuotaService.inMemory(bonusEarned: 0);
    expect(svc.canCreateChain(currentCount: 999, isVip: true), true);
  });

  test('canCreate when under limit', () {
    final svc = ChainQuotaService.inMemory();
    expect(svc.canCreateChain(currentCount: 4, isVip: false), true);
    expect(svc.canCreateChain(currentCount: 5, isVip: false), false);
  });
}
```

- [ ] **Step 2: 运行测试确认 FAIL**

Run: `cd source/src && flutter test test/chain_quota_service_test.dart`  
Expected: FAIL — class not found

- [ ] **Step 3: 实现 `ChainQuotaService`**

```dart
// source/src/lib/core/ads/chain_quota_service.dart
class ChainQuotaService {
  static const baseChainLimit = 5;
  static const maxTotalChains = 10;
  static const maxBonusChains = maxTotalChains - baseChainLimit; // 5

  int _bonusEarned;
  final Future<void> Function(String key, int value)? _persistInt;
  final Future<int?> Function(String key)? _readInt;

  ChainQuotaService({required int bonusEarned, ...}) : _bonusEarned = bonusEarned;

  factory ChainQuotaService.inMemory({int bonusEarned = 0}) => ...;

  int effectiveLimit({required bool isVip}) =>
      isVip ? 1 << 30 : baseChainLimit + _bonusEarned.clamp(0, maxBonusChains);

  bool canCreateChain({required int currentCount, required bool isVip}) =>
      currentCount < effectiveLimit(isVip: isVip);

  bool get canEarnMoreBonus => _bonusEarned < maxBonusChains;

  Future<bool> grantRewardBonus() async {
    if (!canEarnMoreBonus) return false;
    _bonusEarned++;
    await _persistInt?.call('chain_quota_bonus', _bonusEarned);
    return true;
  }
}
```

持久化用 `SpUtils`（与项目一致），key: `chain_quota_bonus`。

- [ ] **Step 4: 运行测试 PASS**

Run: `cd source/src && flutter test test/chain_quota_service_test.dart`

- [ ] **Step 5: 在 `app_bootstrap.dart` 注册**

```dart
if (!Get.isRegistered<ChainQuotaService>()) {
  Get.put(await ChainQuotaService.load(), permanent: true);
}
```

---

## Task 2: Ad 配置与地域判定

**Files:**
- Create: `source/src/lib/core/ads/ad_config.dart`
- Create: `source/src/lib/core/ads/ad_region_service.dart`
- Modify: `source/src/lib/core/config/env_config.dart`

- [ ] **Step 1: 扩展 `EnvConfig`**

```dart
static const admobAppId = String.fromEnvironment('ADMOB_APP_ID', defaultValue: '');
static const admobAppOpenUnitId = String.fromEnvironment('ADMOB_APP_OPEN_UNIT_ID', defaultValue: '');
static const admobRewardedUnitId = String.fromEnvironment('ADMOB_REWARDED_UNIT_ID', defaultValue: '');

// Google 官方测试 ID（debug 默认）
static const testAppOpenAndroid = 'ca-app-pub-3940256099942544/9257395921';
static const testAppOpenIos = 'ca-app-pub-3940256099942544/5575463023';
static const testRewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';
static const testRewardedIos = 'ca-app-pub-3940256099942544/1712485313';
```

- [ ] **Step 2: `AdRegionService`**

```dart
class AdRegionService {
  Future<bool> isAdsAllowed({required bool isVip}) async {
    if (isVip) return false;
    if (_isChinaMainland()) return false;
    return true;
  }

  bool _isChinaMainland() {
    final region = PlatformDispatcher.instance.locale.countryCode?.toUpperCase();
    return region == 'CN';
  }
}
```

v1 先用 `locale.countryCode == CN`；iOS 可后续加 `SKStorefront` 插件增强。

- [ ] **Step 3: `AdConfig` 聚合**

```dart
class AdConfig {
  static String appOpenUnitId(TargetPlatform p) =>
      kDebugMode && EnvConfig.admobAppOpenUnitId.isEmpty
          ? (p == TargetPlatform.iOS ? EnvConfig.testAppOpenIos : EnvConfig.testAppOpenAndroid)
          : EnvConfig.admobAppOpenUnitId;

  static Duration appOpenMinInterval = const Duration(hours: 6);
  static const appOpenDailyCap = 8;
}
```

- [ ] **Step 4: 更新 `scripts/.env.example` 注释 AdMob dart-define（可选）**

---

## Task 3: 依赖与原生配置

**Files:**
- Modify: `source/src/pubspec.yaml`
- Modify: `source/src/ios/Runner/Info.plist`
- Modify: `source/src/android/app/src/main/AndroidManifest.xml`

- [ ] **Step 1: 添加依赖**

```yaml
dependencies:
  google_mobile_ads: ^6.0.0
```

Run: `cd source/src && flutter pub get`

- [ ] **Step 2: iOS Info.plist**

在 `Info.plist` 增加（提审前换正式 App ID）：

```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-3940256099942544~1458002511</string>
<key>SKAdNetworkItems</key>
<array>
  <dict><key>SKAdNetworkIdentifier</key><string>cstr6suwn9.skadnetwork</string></dict>
  <!-- 从 AdMob 文档复制完整 SKAdNetwork 列表 -->
</array>
```

- [ ] **Step 3: Android AndroidManifest.xml**

```xml
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-3940256099942544~3347511713"/>
```

- [ ] **Step 4: 编译验证**

Run: `cd source/src && flutter build ios --no-codesign` 或 `flutter analyze`

---

## Task 4: UMP 同意（海外 GDPR）

**Files:**
- Create: `source/src/lib/core/ads/ad_consent_service.dart`
- Modify: `source/src/lib/bootstrap/app_bootstrap.dart`

- [ ] **Step 1: 实现 `AdConsentService.requestIfNeeded()`**

使用 `ConsentInformation.instance.requestConsentInfoUpdate` + `ConsentForm.loadAndShowConsentFormIfRequired`（google_mobile_ads 内置 UMP）。

- [ ] **Step 2: 在 AdMob initialize 前调用**

```dart
if (await adRegion.isAdsAllowed(isVip: vip.isVip)) {
  await adConsent.requestIfNeeded();
  await MobileAds.instance.initialize();
}
```

- [ ] **Step 3: 请求非个性化广告**

```dart
final adRequest = AdRequest(nonPersonalizedAds: true);
```

v1 全程 `nonPersonalizedAds: true`，不请求 ATT。

---

## Task 5: App Open 开屏广告

**Files:**
- Create: `source/src/lib/core/ads/ad_app_open_service.dart`
- Create: `source/src/test/ad_app_open_service_test.dart`
- Modify: `source/src/lib/modules/splash/splash_controller.dart`

- [ ] **Step 1: 频控测试（纯 Dart）**

```dart
test('shouldShow respects 6h interval', () {
  final policy = AppOpenFrequencyPolicy(minInterval: Duration(hours: 6));
  final last = DateTime.now().subtract(Duration(hours: 5));
  expect(policy.canShow(now: DateTime.now(), lastShownAt: last), false);
});
```

- [ ] **Step 2: 实现 `AdAppOpenService`**

- `load()` — `AppOpenAd.load`
- `canShow()` — 检查 6h 间隔 + 日 cap 8 次 + VIP + region
- `showIfAvailable()` — 展示后写 `last_app_open_ad_at` 到 SpUtils
- 加载超时 2s → return false

- [ ] **Step 3: 接入 Splash**

修改 `splash_controller.dart` 的 `onSplashSequenceComplete`：

```dart
Future<void> onSplashSequenceComplete() async {
  if (_navigated) return;
  _navigated = true;
  await SpUtils.putBool(MyConstants.storageSplashPageShowed, true);
  final appOpen = Get.find<AdAppOpenService>();
  await appOpen.showIfAvailable(); // 失败静默
  Modular.to.navigate(AppRoutes.main);
}
```

- [ ] **Step 4: 手动验证**

Run app（海外 locale 模拟器）→ 冷启动 → 品牌 Splash 后应出现测试 App Open（或跳过）。

---

## Task 6: Rewarded 激励视频

**Files:**
- Create: `source/src/lib/core/ads/ad_rewarded_service.dart`
- Create: `source/src/lib/modules/ads/chain_quota_sheet.dart`

- [ ] **Step 1: `AdRewardedService`**

```dart
class AdRewardedService {
  RewardedAd? _ad;
  Future<void> preload();
  Future<bool> showAndGrant(ChainQuotaService quota) async {
    // onUserEarnedReward -> quota.grantRewardBonus()
    // 未看完 return false
  }
}
```

Main 进入后 `preload()`；展示成功后立即再 `preload()`。

- [ ] **Step 2: `ChainQuotaSheet` UI**

BottomSheet 展示：
- 标题：「免费版最多 N 条链路」
- 副文案：「当前已用 X / N」
- 主按钮：「观看短视频，+1 条额度」（`canEarnMoreBonus` 为 false 时 disabled + 说明已达 10 条上限）
- 次按钮：取消

- [ ] **Step 3: 封装 gate  helper**

```dart
// lib/core/ads/chain_quota_gate.dart
Future<bool> ensureCanCreateChain(BuildContext context, int currentCount) async {
  final vip = Get.find<VipService>();
  final quota = Get.find<ChainQuotaService>();
  if (quota.canCreateChain(currentCount: currentCount, isVip: vip.isVip)) {
    return true;
  }
  if (!await AdRegionService().isAdsAllowed(isVip: vip.isVip)) {
    // 中国区：仅提示删链路
    return false;
  }
  return ChainQuotaSheet.show(context); // 看完广告返回 true
}
```

---

## Task 7: 集成新建链路入口

**Files:**
- Modify: `source/src/lib/modules/chain/chain_list_page.dart`
- Modify: `source/src/lib/modules/chain/chain_editor_controller.dart`
- Modify: `source/src/lib/modules/fragment/fragment_detail_page.dart`
- Modify: `source/src/lib/modules/chain/chain_list_controller.dart`（暴露 chain count）

- [ ] **Step 1: `chain_list_page.dart`**

`_navigateToEditor` 前：

```dart
final count = c.chains.length;
if (!await ensureCanCreateChain(context, count)) return;
```

- [ ] **Step 2: `chain_editor_controller.dart`**

新建模式 `save()` 前再次校验（防并发）。

- [ ] **Step 3: `fragment_detail_page.dart`**

「新建链路」按钮同样 gate。

- [ ] **Step 4: 中国区**

配额仍生效；Sheet 无广告按钮，文案：「已达免费上限（10 条），请删除旧链路或等待 VIP」。

---

## Task 8: VIP  bypass

**Files:**
- Modify: `source/src/lib/core/ads/ad_app_open_service.dart`
- Modify: `source/src/lib/core/ads/ad_rewarded_service.dart`
- Modify: `source/src/lib/core/ads/chain_quota_service.dart`

- [ ] **Step 1:** 所有 `canShow` / gate 路径读取 `VipService.isVip`

- [ ] **Step 2:** VIP 用户永不加载/展示广告（`isAdsAllowed` 已含 isVip check）

- [ ] **Step 3:** VIP 未上架时 Sheet 不显示购买按钮（spec §3.4）

---

## Task 9: 隐私与提审文档

**Files:**
- Modify: `source/src/assets/legal/privacy_zh.md`
- Modify: `source/src/assets/legal/privacy_en.md`
- Modify: `docs/APP_STORE_REVIEW_CHECKLIST.md`
- Modify: `docs/APP_STORE_CONNECT_METADATA.md`（App 隐私、追踪=否 → 更新为含广告说明）

- [ ] **Step 1: 隐私政策新增「广告与第三方」章节**

说明：Google AdMob、收集设备标识用于广告投放、非个性化默认、用户可在 iOS 设置限制广告跟踪。

- [ ] **Step 2: 同步 GitHub Pages**（`ruancanghui-hub.github.io/linkee/privacy.html` — 提审前人工更新）

- [ ] **Step 3: 更新 `APP_STORE_REVIEW_CHECKLIST.md`**

- 广告标识符：是（SDK 可能收集，但不用于跨 App 追踪）
- 审核备注模板（6h 间隔、第 6 条链路触发激励）
- Connect App Privacy 数据类型清单

---

## Task 10: 整体验收

- [ ] **单元测试全绿**

Run: `cd source/src && flutter test test/chain_quota_service_test.dart test/ad_app_open_service_test.dart`

- [ ] **analyze 无 error**

Run: `cd source/src && dart analyze lib/core/ads`

- [ ] **手动 QA 清单**

| 场景 | 预期 |
|------|------|
| 海外、非 VIP、冷启动、距上次 ≥6h | App Open 或跳过 |
| 6h 内再冷启动 | 无 App Open |
| 已有 5 条链路点新建 | 出 Sheet |
| 看完激励 | 可建第 6 条 |
| 共 10 条后再新建 | 提示上限 |
| locale=CN | 无广告，配额仍限 10 |
| VIP | 无广告、无限制 |
| Share Extension | 无广告 |

---

## Spec 覆盖自检

| Spec 章节 | Task |
|-----------|------|
| §3 配额 5/10 | Task 1, 6, 7 |
| §4 App Open 6h | Task 5 |
| §5 Rewarded | Task 6 |
| §6 海外/中国区 | Task 2, 4 |
| §7 架构 | Task 1–6 |
| §8 合规 | Task 9 |
| §9 验收 | Task 10 |

---

**Plan complete and saved to `docs/superpowers/plans/2026-06-12-ad-monetization.md`.**

**Two execution options:**

1. **Subagent-Driven（推荐）** — 每个 Task 派独立 subagent，Task 间做 review  
2. **Inline Execution** — 本会话按 Task 顺序直接实现，每 2–3 个 Task 暂停给你看进度  

**Which approach?**
