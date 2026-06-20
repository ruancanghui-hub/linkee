# 链记 · App Store 提审清单

> 用于 App Store Connect 填表与提交审核前的自检。  
> 相关代码：`source/src/ios/`、`source/src/assets/legal/`、`Product-Spec.md`  
> 自动化上传：`source/src/ios/fastlane/`（`beta` → TestFlight，`release` → 上传 IPA）

**最后更新**：2026-06-19

---

## 使用方式

1. 按 **第二节 → 第十一节** 在 App Store Connect 逐项填写。
2. **可直接复制的中英文商店文案**：[`docs/APP_STORE_CONNECT_METADATA.md`](./APP_STORE_CONNECT_METADATA.md)
3. 用 **第十二节** 勾选工程与合规项，全部通过后再选构建版本并「提交审核」。
4. Bundle ID、版本号以 **当前仓库** 为准；若改过 `pubspec.yaml` 或 Xcode，先刷新本文「快速参考」表。

---

## 一、快速参考（仓库当前值）

| 项目 | 值 | 备注 |
|------|-----|------|
| 应用显示名（中文） | 链记 | `Info.plist` / `zh-Hans` |
| 应用显示名（英文） | LinKee | `en.lproj/InfoPlist.strings` |
| Bundle ID（Xcode） | `com.nightelf.linkee` | `Runner.xcodeproj` |
| Fastlane 默认 Bundle ID | `com.nightelf.linkee` | 与 Xcode 一致 |
| 版本 Marketing | `1.3.6` | `pubspec.yaml` `version:` 前半段 |
| 版本 Build | `136` | `pubspec.yaml` `version:` `+` 后数字，每次提审递增 |
| URL Scheme | `lianji://` | Share Extension 唤起主 App |
| App Group | `group.com.nightelf.365till` | Share Extension / 小组件（需 Release 启用） |
| 联系邮箱 | `ruancanghui@163.com` | 协议、注销邮件 |
| Apple ID（Fastlane） | `bfqiwbifj@163.com` | `ios/fastlane/Appfile` |
| Team ID | `JH8478GAY6` | `Appfile` |
| VIP 产品 ID（代码占位） | `com.yucheng.plugindemo.vip.lifetime` | 上架 VIP 前须在 Connect 创建并改代码 |

---

## 二、开发者账号与构建

- [ ] Apple Developer Program 已激活
- [ ] App Store Connect 中已创建 App，Bundle ID = `com.nightelf.linkee`
- [ ] 证书与描述文件（Distribution）有效
- [ ] App Store Connect API Key 已配置（`ASC_KEY_ID` / `ASC_ISSUER_ID` / `.p8`）
- [ ] `IOS_BUNDLE_ID` 与 Xcode `PRODUCT_BUNDLE_IDENTIFIER` 一致
- [ ] `flutter build ipa` 或 `bundle exec fastlane beta` 成功
- [ ] TestFlight 内测至少一轮（分享、通知、冷启动、无登录主路径）

**Fastlane 环境变量**（见 `source/src/ios/fastlane/.env.example`）：

```bash
ASC_KEY_ID=
ASC_ISSUER_ID=
ASC_KEY_FILE=AuthKey_XXXXXXXX.p8
IOS_BUNDLE_ID=com.nightelf.linkee
FASTLANE_APPLE_ID=bfqiwbifj@163.com
IOS_TEAM_ID=JH8478GAY6
# 可选：SUBMIT_FOR_REVIEW=true  AUTOMATIC_RELEASE=false
```

---

## 三、App Store Connect · App 信息

| 字段 | 建议填写 |
|------|----------|
| 名称（≤30 字） | 链记 |
| 副标题（≤30 字） | 收藏链接，串成学习路线 |
| 套装 ID | `com.nightelf.linkee` |
| SKU | 自定，如 `linkee-ios-2026`（创建后不可改） |
| 主要语言 | 简体中文 |
| 主类别 | 效率 Productivity 或 教育 Education |
| 副类别（可选） | 工具 / 参考 |
| 版权 | `© 2026 [开发者/公司名]. All rights reserved.` |
| 年龄分级 | 完成问卷，预期 **4+** |

---

## 四、版本页 · 商店文案

### 4.1 推广文本（170 字，可随时改）

```
从 B站、微信、浏览器一键收藏链接，把碎片连成可学习、可复盘的路线。本地优先，无需注册也能用。
```

### 4.2 描述（简体中文）

```
链记是一款「链接收藏 + 学习路线 + 进度追踪」工具。

核心心智：碎片是点，链路是线。

【你能做什么】
• 从任意 App 分享到链记，自动解析标题与封面（仅公开元数据，不抓取正文）
• 管理收藏碎片，筛选、搜索，一键加入已有链路或新建链路
• 把多个链接排序串联成学习路线，按节点逐步学习
• 记录学习心得与掌握程度，查看学习数据与进度
• 将路线分享给他人只读查看（可选保存到自己的链记）

【产品特点】
• 本地优先：碎片、链路、学习记录默认保存在本机，无需注册即可使用核心功能
• 可选账号：登录后可同步数据（若已配置云端）
• 支持深色模式，遵循 iOS 设计规范

链记 · 收藏链接，串成你的学习之路。
```

### 4.3 描述（英文，LinKee）

```
LinKee helps you save links from any app and turn scattered bookmarks into structured learning paths.

• Share URLs to LinKee — we fetch public metadata (title, cover) only, not full page content
• Organize fragments, build chains, study node by node
• Track progress and study notes locally by default
• Optional sign-in for cloud sync when configured

LinKee · Save links, build your learning path.
```

### 4.4 关键词

- 中文（≤100 字符）：`链记,收藏,学习,笔记,链接,路线,知识管理,书签,复盘,B站`
- 英文：`bookmark,learning,links,notes,study,path,knowledge,LinKee`

### 4.5 URL（必填项需 HTTPS 可访问）

| 类型 | 要求 |
|------|------|
| 隐私政策 URL | 已部署见 [legal-site](./legal-site/) → `https://ruancanghui-hub.github.io/linkee/privacy.html` |
| 技术支持 URL | `https://ruancanghui-hub.github.io/linkee/index.html` |
| 营销 URL | 可选 |

---

## 五、截图与预览

参考：`docs/页面/README.md`（9:16 · 1080×1920）  
宣传页设计提示词（中英文）：[`docs/APP_STORE_PROMO_DESIGN_PROMPTS.md`](./APP_STORE_PROMO_DESIGN_PROMPTS.md)

| 设备 | 数量 | 建议画面 |
|------|------|----------|
| 6.7" iPhone | 3–10 张 | 收藏首页、分享保存、链路详情/学习模式 |
| 其他 iPhone 尺寸 | 按需 | 同上 |
| iPad | 若支持 iPad | 横竖版各一套 |
| App 预览视频 | 可选 | 分享 → 解析 → 入库 → 学习 |

---

## 六、App 隐私（Privacy Nutrition Label + 问卷）

依据：`source/src/assets/legal/privacy_zh.md`、`Product-Spec.md` NFR-003、`docs/superpowers/specs/2026-06-12-ad-monetization-design.md`

| 数据类型 | 收集？ | 用途 | 关联用户 | 用于追踪 |
|----------|--------|------|----------|----------|
| 邮箱 | 仅登录/反馈时 | 账号/支持 | 是（若登录） | 否 |
| 用户内容（链接、标题、心得） | 是 | App 功能 | 本机为主 | 否 |
| 精确位置 | 否 | — | — | — |
| 通讯录 | 否 | — | — | — |
| 相册 | 仅用户主动选图时 | 功能 | 否 | 否 |
| 标识符（设备 ID / 广告 ID） | **海外用户、接入 AdMob 时** | 第三方广告 | 视 SDK 披露 | **否**（非个性化，不请求 IDFA） |
| 广告数据（展示/点击等） | **海外免费用户** | 第三方广告 | 否 | 否 |
| 诊断 | 仅接入第三方 SDK 时 | 崩溃分析 | 视 SDK | 否 |

**说明（审核备注可复述）**：

- 链接解析仅请求网页 **Open Graph 等公开元数据**，不上传完整浏览记录。
- 核心数据 **本地优先**（Hive 等），卸载或清数据即删除。
- **广告（2026-06-12 起）**：仅 **海外 App Store** 免费用户；使用 **Google AdMob**（开屏 + 可选激励视频）；默认 **非个性化广告**，**不请求 IDFA**；App Privacy 问卷选 **「不用于追踪」**。
- **开屏广告**：仅冷启动，距上次展示 **≥ 6 小时**；Share Extension、链路学习模式 **无广告**。
- **激励视频**：用户 **主动点击** 才加载；完整观看后才发放链路配额奖励。
- **VIP 用户**（IAP 上线后）：免全部广告。
- **中国大陆 App Store**：当前版本 **不展示广告**。
- 若生产包接入 **Supabase**、崩溃统计，问卷须勾选对应 SDK。

---

## 七、系统权限（与 Info.plist 一致）

| 权限 | 用途（审核说明） |
|------|------------------|
| 通知 | 学习提醒 |
| 日历（读/写） | 可选：导出提醒到系统日历 |
| 提醒事项 | 可选：同步到系统提醒事项 |
| 相册 | 用户选择图片加入收藏 |

弹窗文案：`ios/Runner/Info.plist` + `en.lproj` / `zh-Hans.lproj` `InfoPlist.strings`。

**提审前建议**：MVP 首版已移除未使用的系统权限声明；若后续增加学习提醒等功能，再按需加回并在 Connect 说明用途。

---

## 八、Share Extension（P0）

文档：`source/src/ios/LianjiShareExtension/README.md`、`source/src/ios/tool/add_share_extension.rb`

- [ ] Xcode 已注册 `LianjiShareExtension` Target
- [ ] Runner 与 Extension 均启用 App Group：`group.com.nightelf.365till`
- [ ] **Release** 配置 `RunnerRelease.entitlements` 含上述 App Group（非空）
- [ ] 真机：Safari 分享 → 出现「链记」→ 解析/保存 Sheet

---

## 九、App 审核信息（Notes for Review）

**联系信息**：姓名、电话、邮箱（与开发者账号一致即可）

**备注模板**（按需删改）：

```
1. 链记为本地优先的链接收藏与学习路线工具；无需登录即可使用收藏、建链、学习记录等核心功能。

2. 测试系统分享：Safari 打开 https 链接 → 分享 →「链记」→ 应出现保存/解析界面（需 Share Extension 已安装）。

3. 链接解析仅请求公开元数据（标题、封面），不抓取文章/视频正文。

4. 广告说明（海外 App Store 免费用户）：
   - 使用 Google AdMob；默认非个性化广告，不请求 IDFA（App Privacy 选「不用于追踪」）。
   - 开屏广告：仅冷启动，距上次展示 ≥ 6 小时；Share Extension 与链路学习模式无广告。
   - 激励视频：可选；用户主动点击「观看广告解锁」后才加载，完整观看后增加免费链路额度。
   - VIP 用户（IAP 上线后）免全部广告；中国大陆 App Store 当前不展示广告。

5. 若本构建含登录/VIP：测试账号 [邮箱] / 密码 [密码]；未登录时购买 VIP 会提示先登录。

6. 设置内可查看《用户协议》《隐私政策》；账号注销可通过应用内入口邮件至 ruancanghui@163.com。
   隐私政策 URL：https://ruancanghui-hub.github.io/linkee/privacy.html
```

- [ ] 若含账号体系：已提供 **演示账号** 或说明无需登录即可完成审核
- [ ] 若含 **Sign in with Apple** 要求场景：已按 Apple 规则配置

---

## 十、出口合规与其他

| 项目 | 建议 |
|------|------|
| 出口合规（加密） | 仅标准加密 → 通常选豁免 |
| 广告标识符 / 追踪 | **有广告（海外 AdMob）**；默认非个性化、**不请求 IDFA** → 选「**否**」用于追踪 |
| 儿童类别 | 非儿童 App |
| 中国区 | App Store 一般不要求 ICP；有官网/服务需自行合规；**中国区 Store 当前不展示广告** |

---

## 十一、App 内购买（若本版本含 VIP）

代码：`lib/core/services/iap_service.dart`

- [ ] Connect 已创建 **非消耗型** 商品，产品 ID 与代码 **完全一致**
- [ ] 建议 ID：`com.nightelf.linkee.vip.lifetime`（替换占位 `com.yucheng.plugindemo.vip.lifetime`）
- [ ] 显示名称、描述、价格、审核截图（购买 + 恢复购买）
- [ ] Supabase `verify_ios_purchase` 已部署（若服务端验单）
- [ ] **未上架 VIP 时**：提审包应隐藏购买入口，避免「商品未找到」

---

## 十二、合规文档（应用内 + 商店）

| 文档 | 路径 | 状态 |
|------|------|------|
| 隐私政策 | `assets/legal/privacy_zh.md` / `privacy_en.md` | ✅ 链记 |
| 用户协议 | `assets/legal/terms_zh.md` / `terms_en.md` | ✅ 链记 |
| 首次同意 | `lib/modules/legal/legal_consent_gate.dart` | 依赖协议正文 |
| 设置入口 | `lib/modules/legal/legal_documents_pages.dart` | 隐私 / 协议 / 反馈 |

- [ ] 用户协议、隐私政策与商店名称、功能描述一致
- [ ] 隐私政策 **公开 URL** 已在 Connect 填写
- [ ] 意见反馈/支持邮箱为正式地址

---

## 十三、工程自检（提交构建前）

- [ ] Bundle ID、Team、签名（Release）正确
- [ ] `pubspec.yaml` 版本号已递增 Build
- [ ] Share Extension + App Group（Release）已启用
- [ ] `InfoPlist.strings` 中英文与产品一致
- [ ] Archive → Privacy Report：各依赖 Privacy Manifest 无缺失项
- [ ] `objective_c` ≥ 9.4.1（`pubspec.yaml` dependency_overrides），避免 Archive 报缺少 `objective_c.framework` dSYM
- [ ] 真机：本地通知、点击通知进详情、通知总开关关闭后不再响铃
- [ ] 未将 `service_role` 等密钥打入客户端
- [ ] Fastlane `IOS_BUNDLE_ID` = `com.nightelf.linkee`

---

## 十四、Connect 提交顺序

1. 创建 App → 名称、Bundle ID、SKU、类别  
2. App 隐私 → 问卷 + 隐私政策 URL  
3. 定价与销售范围  
4. 上传构建（TestFlight / `fastlane release`）→ 版本页选择构建  
5. 截图、描述、关键词、推广文本、支持 URL  
6. 年龄分级  
7. App 审核信息 + 备注 + 演示账号  
8. 出口合规  
9.（可选）App 内购买  
10. **提交审核**

---

## 十五、产品锚点（审核「此 App 做什么」）

来自 `Product-Spec.md`：

> **链记**是「链接收藏 + 学习路线串联 + 进度追踪」工具。  
> 核心心智：**碎片是点，链路是线**。

目标用户：学习党、内容爱好者、知识工作者。  
非功能：不爬正文；本地优先；不强制登录（`NFR-003`）。

---

## 十六、相关文档

| 文档 | 说明 |
|------|------|
| [APP_STORE_CONNECT_METADATA.md](./APP_STORE_CONNECT_METADATA.md) | **Connect 填表文案（中英文，可复制）** |
| [Product-Spec.md](../Product-Spec.md) | 功能与验收标准 |
| [PRODUCT-MODEL.md](../PRODUCT-MODEL.md) | 产品模型 |
| [docs/页面/README.md](./页面/README.md) | 页面 IA 与截图参考 |
| [docs/分享收藏+学习追踪类APP-产品规划.md](./分享收藏+学习追踪类APP-产品规划.md) | 上架资料概要 |
| [source/src/README.md](../source/src/README.md) | Flutter 构建与 Fastlane |
| [source/src/ios/LianjiShareExtension/README.md](../source/src/ios/LianjiShareExtension/README.md) | Share Extension 注册 |
| [source/src/ios/tool/add_share_extension.rb](../source/src/ios/tool/add_share_extension.rb) | Share Extension 一键注册 Xcode |
| [docs/legal-site/README.md](./legal-site/README.md) | 隐私/支持页 HTTPS 部署 |
| [docs/APP_STORE_VERIFICATION.md](./APP_STORE_VERIFICATION.md) | 编译验证记录 + TestFlight 命令 |

---

## 十七、合规门禁（过审必过）

提审前 **全部勾选** 后方可提交审核。

### A. 应用内合规

- [ ] 首次启动协议门（同意 / 不同意退出）— `LegalConsentWrapper` + `LegalConsentGate`
- [ ] 「我的 / 设置」同时有 **隐私政策** 与 **用户协议**
- [ ] 协议 / 隐私正文产品名 = **链记**，无 365 Till 残留
- [ ] 隐私政策含 **数据删除路径** + 联系邮箱 `ruancanghui@163.com`

### B. iOS 权限与 Extension

- [ ] `Info.plist` **仅声明实际使用的权限**（MVP 无日历/提醒/相册/通知）
- [ ] `ITSAppUsesNonExemptEncryption` = `false`
- [ ] Share Extension 已 Embed（`LianjiShareExtension`）+ App Group Release 非空
- [ ] 真机：Safari → 分享 →「链记」→ 保存 Sheet

### C. 商店与元数据

- [ ] 描述 / 截图 / 审核备注与真实功能一致（分享、本地存储）
- [ ] [legal-site](./legal-site/) 已部署 HTTPS，Connect 已填隐私政策 URL + 支持 URL
- [ ] App 隐私问卷与隐私政策一致（本地用户内容、**海外 AdMob 广告数据、不追踪**）
- [ ] 无未配置 IAP 的购买入口（首版 MVP）

### D. 构建与标识

- [ ] Bundle ID 全链路 = `com.nightelf.linkee`
- [ ] Build 号已递增
- [ ] Archive → Privacy Report 无缺失 Manifest

### E. 真机验收脚本（提审前约 30 分钟）

1. 删 App 重装 → 协议门 → 同意进入
2. Safari 分享链接 → 链记 → 保存成功
3. 我的 → 隐私 / 协议可读
4. 卸载重装 → 数据清空
5. TestFlight 包与本地 Archive 行为一致

### F. 常见拒审对照

| 拒因 | 预防 |
|------|------|
| 2.1 功能不完整 | Share Extension 真机通过 |
| 5.1.1 隐私 / 权限 | 权限最小化 + 协议门 + 公开 URL |
| 3.1.1 IAP | 首版隐藏 VIP |
| 4.0 元数据不符 | 文案 / 截图 / 协议统一链记 |

---

## 变更记录

| 日期 | 说明 |
|------|------|
| 2026-06-01 | 初版：汇总 Connect 填表项、隐私、权限、Extension、合规与工程自检 |
| 2026-06-01 | 合规过审：协议链记化、权限瘦身、Extension 注册、第十七节门禁、legal-site |
| 2026-06-12 | 广告变现：AdMob 海外开屏/激励视频、非个性化/不追踪、6h 开屏间隔、审核备注与 App Privacy 更新 |
