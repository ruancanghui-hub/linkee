# 链记 · App Store Connect 填写文案（中英文）

> 复制到 [App Store Connect](https://appstoreconnect.apple.com) 对应字段。  
> 与 `docs/APP_STORE_REVIEW_CHECKLIST.md` 配套使用；提审前请核对版本号、URL 可访问性。  
> **最后更新**：2026-06-19（版本 1.3.6）

---

## 0. 技术标识（创建 App 时填写，不可随意改）

| 字段 | 值 |
|------|-----|
| Bundle ID | `com.nightelf.linkee` |
| SKU（示例，创建后不可改） | `linkee-ios-2026` |
| 主要语言 | 简体中文 |
| 版本号 Marketing Version | `1.3.6` |
| 构建号 Build | `136`（每次提审 +1） |
| Team ID | `JH8478GAY6` |

**URL（须 HTTPS 可访问）**

| 类型 | URL |
|------|-----|
| 隐私政策 | https://ruancanghui-hub.github.io/linkee/privacy.html |
| 技术支持 / 营销 | https://ruancanghui-hub.github.io/linkee/index.html |
| 用户协议（应用内，可选填支持页同域） | https://ruancanghui-hub.github.io/linkee/terms.html |

**联系**

| 类型 | 值 |
|------|-----|
| 支持邮箱 | ruancanghui@163.com |
| 版权行 | © 2026 Ruan Canghui. All rights reserved. |

**类别建议**

| 语言 | 主类别 | 副类别（可选） |
|------|--------|----------------|
| 中文商店 | 效率 | 教育 |
| 英文商店 | Productivity | Education |

**年龄分级**：完成问卷，预期 **4+**（无受限内容、无赌博、无未过滤 UGC 社交）。

---

# 一、简体中文（zh-Hans）

## 1. App 信息

| 字段 | 限制 | 填写内容 |
|------|------|----------|
| 名称 | ≤30 字 | 链记 |
| 副标题 | ≤30 字 | 收藏链接，串成学习路线 |

## 2. 推广文本（Promotional Text，≤170 字，可随时更新）

```
从 B站、微信、浏览器一键收藏链接，把碎片连成可学习、可复盘的路线。本地优先，无需注册也能用。
```

## 3. 描述（Description，≤4000 字）

```
链记是一款「链接收藏 + 学习路线 + 进度追踪」工具，帮助你把散落的链接整理成一条条可学习、可复盘、可分享的完整路线。

核心心智：碎片是点，链路是线。

【适合谁】
• 在 B站、公众号、小红书收藏教程却常常忘记回看的学习党
• 想把资讯与文章按主题串起来系统阅读的内容爱好者
• 需要可追溯学习路径的知识工作者

【你能做什么】
• 从任意 App 通过系统分享保存到链记，自动解析标题与封面（仅请求网页公开元数据，不抓取文章或视频正文）
• 在收藏库中管理碎片：搜索、筛选、查看详情
• 将多个链接排序串联成「学习链路」，拖拽调整顺序
• 进入链路学习模式，按节点逐节学习，标记未学 / 初学 / 复盘 / 已掌握
• 记录学习心得，在学习 Tab 查看学习数据与时间线
• 将链路分享给他人只读查看（对方可选保存到自己的链记）

【产品特点】
• 本地优先：碎片、链路、学习记录默认保存在本机，无需注册即可使用核心功能
• 系统分享扩展：在 Safari、微信等 App 的分享菜单中直接保存到链记
• 无封面时展示来源平台图标，界面清晰、操作步骤少
• 遵循 iOS 设计规范，支持系统外观与舒适阅读体验
• 应用内提供《用户协议》与《隐私政策》，支持意见反馈

【隐私说明】
我们仅在您添加链接时请求该页面的公开信息（如 Open Graph 标题、封面图），用于展示卡片，不会上传您的完整浏览记录。核心数据保存在您的设备上；卸载应用或清除数据后，本地内容将删除。

【广告说明（海外免费用户）】
非中国大陆 App Store 的免费用户可能看到 Google AdMob 提供的开屏广告（冷启动、距上次展示 ≥ 6 小时）与可选激励视频（主动点击观看）。默认非个性化广告，不请求 IDFA。VIP 用户免广告。详见应用内《隐私政策》。

链记 · 收藏链接，串成你的学习之路。

技术支持：ruancanghui@163.com
```

## 4. 关键词（Keywords，≤100 字符，逗号分隔，勿重复 App 名称）

```
链记,收藏,学习,笔记,链接,路线,知识管理,书签,复盘,B站,教程,阅读清单,学习路线
```

## 5. 此版本的新功能（What's New，版本 1.3.6）

```
• 海外免费用户：接入 Google AdMob 开屏广告（冷启动、≥6 小时间隔）与可选激励视频（主动观看可扩容学习链路）
• 免费用户默认 5 条学习链路，观看激励视频最多可扩至 10 条；中国大陆商店不展示广告
• 优化分享收藏：改进多平台链接解析、封面与元数据展示
• 链路创建与选择体验优化
• 性能与稳定性改进
```

> 版本 1.3.5 示例（历史）：

```
• 优化分享收藏：支持更多平台链接解析与封面展示
• 链路学习「下一节」切换与界面体验改进
• 学习记录时间轴排版优化，状态切换更稳定
• 无链接封面时显示来源平台 App 图标
• 修复碎片详情学习状态无法保存等问题
• 性能与稳定性改进
```

> 每次发版请按实际 changelog 修改；首版上架可改为：

```
欢迎使用链记！

• 从任意 App 分享链接，一键收藏并解析标题与封面
• 把碎片连成学习路线，按顺序逐节学习
• 记录心得与掌握程度，本地优先、无需注册即可使用核心功能

收藏链接，串成你的学习之路。
```

## 6. App 审核备注（Notes for Review，粘贴到「App 审核信息」）

```
1. 链记（LinKee）是本地优先的链接收藏与学习路线工具。无需登录即可使用收藏、建链、学习记录等核心功能。

2. 测试系统分享（重要）：
   - 在 Safari 打开任意 https 链接（例如 B站或新闻页）
   - 点击分享 → 选择「链记」
   - 应出现保存/审核界面，解析标题与封面后可确认收藏

3. 链接解析说明：仅请求目标网页的公开元数据（Open Graph 标题、描述、封面图），不抓取文章或视频正文。

4. 广告说明（海外 App Store 免费用户）：
   - 使用 Google AdMob；默认非个性化广告，不请求 IDFA（App Privacy 选「不用于追踪」）。
   - 开屏广告：仅冷启动，距上次展示 ≥ 6 小时；Share Extension 与链路学习模式无广告。
   - 激励视频：可选；用户主动点击「观看广告解锁」后才加载，完整观看后增加免费链路额度。
   - VIP 用户（IAP 上线后）免全部广告；中国大陆 App Store 当前不展示广告。

5. 本版本未提供需登录才能完成的审核路径；核心功能不依赖账号。若界面存在登录入口，可忽略，不影响审核主流程。

6. 应用内「设置 / 我的」可查看《用户协议》《隐私政策》。账号注销或数据相关问题可邮件联系：ruancanghui@163.com

7. 隐私政策 URL：https://ruancanghui-hub.github.io/linkee/privacy.html
```

## 7. 出口合规 / 内容权利（问卷参考）

| 问题 | 建议答案 |
|------|----------|
| 使用加密 | 是（HTTPS 等标准加密） |
| 符合豁免 | 是（仅标准加密，选 5.x 豁免类） |
| 第三方内容 | 用户自行添加的链接与元数据 |
| 广告 / IDFA 追踪 | **有广告（海外 AdMob）**；默认非个性化、不请求 IDFA → **不用于追踪** |
| 儿童类别 | 非专为儿童设计 |

---

# 二、English（en-US / 英国英语均可）

## 1. App Information

| Field | Limit | Content |
|-------|-------|---------|
| Name | ≤30 chars | LinKee |
| Subtitle | ≤30 chars | Save links, learning paths |

> 若英文区显示名需与中文区一致，可在「App 信息」中为英文本地化单独设 **LinKee**；设备主屏幕中文仍为「链记」（见 InfoPlist.strings）。

## 2. Promotional Text（≤170 characters）

```
Save links from any app into learning paths. Study node by node, track notes and progress. Local-first—core features work without sign-up.
```

## 3. Description（≤4000 characters）

```
LinKee helps you save links from any app and turn scattered bookmarks into structured learning paths you can study, review, and share.

Core idea: Fragments are dots; chains are lines.

【Who it’s for】
• Learners who save tutorials on Bilibili, WeChat, or the web but rarely finish them
• Readers who want topics organized into a clear sequence
• Knowledge workers who need a traceable study trail

【What you can do】
• Share URLs to LinKee from the system share sheet—we fetch public page metadata (title, cover) only, not full article or video content
• Manage your fragment library with search and filters
• Chain links in order, drag to reorder, and build a study route
• Study node by node: mark status as New, Learning, Review, or Mastered
• Capture study notes and view progress on the Study tab
• Share a read-only chain with others (they can save a copy to their LinKee)

【Highlights】
• Local-first: fragments, chains, and study records stay on your device by default
• Share Extension: save from Safari, messaging apps, and more
• Platform app icons when a cover image is unavailable
• Clean iOS-native UI and straightforward flows
• In-app Terms of Service and Privacy Policy, plus feedback contact

【Privacy】
We only request public metadata from pages you save (e.g. Open Graph title and image) to display cards. We do not upload your full browsing history. Core data remains on your device until you delete the app or clear data.

【Ads (overseas free users)】
Free users on non–mainland China App Store may see Google AdMob app open ads (cold start, ≥ 6 hours since last show) and optional rewarded video (user-initiated). Non-personalized by default; no IDFA request. VIP users see no ads. See in-app Privacy Policy.

LinKee · Save links, build your learning path.

Support: ruancanghui@163.com
```

## 4. Keywords（≤100 characters, comma-separated, no spaces after commas）

```
bookmark,learning,links,notes,study,path,knowledge,LinKee,read later,tutorial,Bilibili
```

## 5. What's New（version 1.3.6）

```
• Overseas free users: Google AdMob app open ads (cold start, ≥6h interval) and optional rewarded video to expand learning chain quota
• Free users: 5 chains by default, up to 10 after watching rewarded ads; no ads on mainland China App Store
• Improved share & save: better link metadata and cover handling across platforms
• Chain creation and selector UX improvements
• Bug fixes and performance improvements
```

**Version 1.3.5 example (historical):**

```
• Improved share & save: better link metadata and cover handling
• Chain study: smoother “Next section” navigation and UI polish
• Study timeline layout and learning status reliability fixes
• Platform app icons when link covers are unavailable
• Bug fixes and performance improvements
```

**First release alternative:**

```
Welcome to LinKee!

• Share links from any app and save with title & cover preview
• Connect bookmarks into ordered learning chains
• Study step by step, take notes, track mastery—local-first, no sign-up required for core features

Save links, build your learning path.
```

## 6. Notes for Review

```
1. LinKee (链记) is a local-first bookmark and structured learning-path app. Core features (save, chains, study notes) work without sign-in.

2. Testing Share Extension (important):
   - Open any https URL in Safari
   - Tap Share → choose “LinKee” / “链记”
   - A review/save sheet should appear with parsed title and cover

3. Link parsing: we only fetch public metadata (Open Graph title, description, cover image), not full page or video content.

4. Ads (overseas App Store free users):
   - Google AdMob; non-personalized by default, no IDFA request (App Privacy: “Not used for tracking”).
   - App open ad: cold start only, ≥ 6 hours since last show; no ads in Share Extension or chain study mode.
   - Rewarded video: optional; user must tap “Watch ad to unlock”; reward granted only after full view.
   - VIP users (when IAP is live): no ads. Mainland China App Store: ads disabled.

5. No demo account is required for review. Optional sign-in, if visible, is not needed to complete the main flow.

6. Terms and Privacy are available in Settings / Profile. Contact: ruancanghui@163.com

7. Privacy Policy URL: https://ruancanghui-hub.github.io/linkee/privacy.html
```

## 7. Export compliance / content

| Question | Suggested answer |
|----------|------------------|
| Encryption | Yes (standard HTTPS/TLS) |
| Exempt | Yes (standard encryption only) |
| Third-party content | User-provided URLs and public metadata |
| Ads / tracking | **Ads yes (overseas AdMob)**; non-personalized, no IDFA → **No tracking** |
| Kids category | Not designed for kids |

---

# 三、App 隐私（Privacy Nutrition Label）填写指引

在 App Store Connect → **App 隐私** 中按隐私政策如实勾选。含海外 AdMob 广告时建议：

| 数据类型 | 是否收集 | 用途 | 是否关联用户 | 是否用于追踪 |
|----------|----------|------|--------------|--------------|
| 联系信息 · 电子邮件 | 仅用户登录/反馈时 | App 功能 / 客户支持 | 是（若登录） | 否 |
| 用户内容（其他用户内容） | 是 | App 功能 | 数据主要存本机 | 否 |
| 标识符 · 设备 ID | **海外用户、AdMob 接入时** | 第三方广告 | 按 SDK 披露勾选 | **否** |
| 使用数据 · 广告数据 | **海外免费用户** | 第三方广告 | 否 | 否 |
| 标识符 | 若接入崩溃/分析 SDK 再勾 | 分析 | 视 SDK | 否 |
| 照片或视频 | 仅用户通过分享/选图主动提供 | App 功能 | 否 | 否 |
| 位置、通讯录、浏览记录 | 否 | — | — | — |

**隐私政策 URL**：`https://ruancanghui-hub.github.io/linkee/privacy.html`

**数据是否用于追踪**：**否**（默认非个性化广告，不请求 IDFA，无跨 App 追踪）

**广告相关说明（Connect 问卷备注）**：

- 广告仅面向 **非中国大陆 App Store** 的 **免费用户**（Google AdMob：开屏 + 可选激励视频）
- **开屏**：冷启动且距上次展示 ≥ **6 小时**；Share Extension、学习模式无广告
- **激励视频**：用户主动触发，完整观看后才发放奖励
- **VIP**（IAP 上线后）：免全部广告
- 与 `source/src/assets/legal/privacy_zh.md` 保持一致；上线前同步部署 [legal-site](./legal-site/)

**数据是否关联用户身份**：核心学习数据以设备本地为主；广告数据按 AdMob 披露为设备级、默认不关联账号；若未强制登录，在问卷说明中如实填写。

---

# 四、定价与销售范围

| 项目 | 建议 |
|------|------|
| 价格 | 免费 |
| 销售范围 | 按需选择（建议含中国大陆、美国、港澳台等目标市场） |
| 预购 / 订阅 | 首版无则留空 |

---

# 五、App 内购买（本版本若无 VIP 上架）

- 首版 **不要** 在 Connect 创建未在 App 内展示的 IAP，避免审核 3.1.1。
- 若后续上架终身 VIP，建议产品 ID：`com.nightelf.linkee.vip.lifetime`（须与代码 `iap_service.dart` 一致）。

**显示名称（中文，示例）**：链记 VIP 终身版  
**描述（中文，示例）**：解锁全部高级功能，一次购买永久使用。

---

# 六、截图与预览文案（叠加在截图上的短文案，可选）

与 `docs/APP_STORE_PROMO_DESIGN_PROMPTS.md` 一致：

| # | 中文主标题 | 中文副标题 | EN Headline | EN Subcopy |
|---|------------|------------|-------------|------------|
| 1 | 一键收藏 | 从 B站、微信、浏览器分享到链记 | Save in one tap | Share links from any app |
| 2 | 碎片不乱丢 | 搜索筛选，一目了然 | Never lose a link | Search and filter bookmarks |
| 3 | 碎片连成线 | 拖拽排序，搭学习路线 | Dots become a path | Build your study route |
| 4 | 按路线学完 | 逐节学习，记录心得 | Learn in order | Study node by node |
| 5 | 进度看得见 | 掌握程度与时间线 | See your progress | Notes and mastery status |
| 6 | 本地优先 | 无需注册，数据在本机 | Local-first | Core features on device |

---

# 七、提交前核对清单（简版）

- [ ] Build 号已递增，`1.3.6 (136)` 与上传 IPA 一致
- [ ] **隐私政策、支持 URL 在浏览器可打开**（提审前必跑 `deploy-gh-pages.sh`）
- [ ] 中英文描述、截图、审核备注一致
- [ ] Share Extension 真机通过
- [ ] 无未配置 IAP 的购买按钮
- [ ] 选择构建版本 → 填写「此版本的新功能」→ 提交审核

---

## 相关文档

| 文档 | 说明 |
|------|------|
| [APP_STORE_REVIEW_CHECKLIST.md](./APP_STORE_REVIEW_CHECKLIST.md) | 完整提审自检 |
| [APP_STORE_PROMO_DESIGN_PROMPTS.md](./APP_STORE_PROMO_DESIGN_PROMPTS.md) | 截图/主视觉设计提示词 |
| [APP_STORE_VERIFICATION.md](./APP_STORE_VERIFICATION.md) | 构建验证 |
| [legal-site/README.md](./legal-site/README.md) | 合规页部署 |

## 变更记录

| 日期 | 说明 |
|------|------|
| 2026-06-03 | 初版：App Store Connect 中英文填表文案汇总 |
| 2026-06-19 | 1.3.6：AdMob 上线、What's New、构建号 136 |
| 2026-06-12 | AdMob 海外广告：隐私问卷、审核备注、商店描述广告说明、不追踪 |
