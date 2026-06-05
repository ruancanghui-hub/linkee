# 链记 · App Store 宣传页设计提示词

> 用于 App Store 截图、预览视频、官网/社媒推广主视觉的设计与 AI 出图。  
> 与 `Product-Spec.md`、`Design-Brief.md`、`docs/APP_STORE_REVIEW_CHECKLIST.md` 对齐。  
> **最后更新**：2026-06-03

---

## 使用方式

| 场景 | 建议 |
|------|------|
| Figma / Pencil | 先复制「项目上下文」整段作为设计约束，再按截图 1–6 逐张落地 |
| AI 出图 | 主视觉用「主视觉单图」；界面截图建议 **真机截图 + 文案叠加**，少靠 AI 臆造 UI |
| App Store Connect | 中文区用中文版文案；英文区用 English 文案（界面可仍为中文或补英文文案区） |
| 合规 | 描述与画面一致：仅公开元数据解析、本地优先、不夸大未上线功能 |

**尺寸参考**（见 `docs/APP_STORE_REVIEW_CHECKLIST.md` 第五节）：

- iPhone 6.7"：1290×2796 或 1242×2688，避开刘海与 Home 指示条安全区
- 页面地图：`docs/页面/README.md`（9:16 · 1080×1920 设计稿参考）

**品牌资源路径**（工程内）：

- IP：`source/src/assets/images/lianji/`（如 `ip-main-transparent.png`、`收藏.png` 等 Tab IP）
- 场景背景：`bg-home-favorites.png`、`bg-study-review.png` 等
- 平台图标（无封面兜底）：`source/src/assets/images/platform_icons/`

---

# 中文版

## 一、项目上下文（固定前缀）

复制以下整段给设计师或 AI，作为所有宣传物料的约束：

```text
你正在为 iOS 应用「链记」（英文品牌名 LinKee）设计 App Store 宣传视觉。

产品定位：链接收藏 + 学习路线串联 + 进度追踪。核心心智：「碎片是点，链路是线。」
用户：学习党、内容爱好者、知识工作者；从 B站/微信/小红书/浏览器分享链接，整理成可学习、可复盘的路线。
Slogan：收藏链接，串成你的学习之路。
特点：本地优先、无需注册即可用核心功能；系统分享一键入库；按节点顺序学习并记录心得。

视觉必须严格遵循品牌规范：
- 气质：温暖、鼓励、轻盈；治愈可爱但不幼稚；iOS 高级感、留白充足
- 主色：品牌粉 #FFB6C1、辅助黄 #FFD700、辅助蓝 #87CEEB、成功绿 #98FB98
- 背景：#F5F5F7；卡片白 #FFFFFF；主文字 #333333；次要文字 #888888
- 装饰：彩虹链条渐变（粉→黄→蓝→绿→紫），仅作点缀，勿大面积铺色块
- 圆角：卡片 20pt、主按钮 16pt；阴影轻柔（rgba(0,0,0,0.08~0.12)）
- 字体：SF Pro / PingFang SC；标题粗体、正文清晰
- IP：使用可爱吉祥物（透明底主形象），表情温暖，不要遮挡 CTA
- 禁止：冷硬商务风、纯黑科技感、杂乱信息墙、与 App 无关的 stock 人物照片

输出规格：
- iPhone 6.7" 截图画布：1242×2688 或 1290×2796（安全区避开刘海与底部 Home 指示条）
- 每张截图上方或下方预留 15–20% 区域放中文标题 + 一句副文案（≤14 字主标题 + ≤22 字副标题）
- 设备框内展示真实 App UI 风格（圆角卡片、粉蓝配色、底部 Tab：收藏/学习/搜索/我的）
- 整体 5–6 张系列图，叙事顺序：分享保存 → 收藏管理 → 连成链路 → 按节学习 → 进度复盘
```

---

## 二、主视觉 / 封面单图（可选）

```text
设计一张 16:9 横版 App Store 推广主视觉「链记 LinKee」。

画面中心：iPhone 15 Pro 样机斜放，屏幕内显示「收藏」Tab 首页——顶部有 IP 吉祥物与标题「收藏」、下方碎片卡片列表（带 B站/快手等平台封面或 App 图标占位）、柔和粉蓝背景 #F5F5F7。

左侧文案区（中文）：
- 大标题：链记
- 副标题：收藏链接，串成你的学习之路
- 三个卖点图标行：① 一键分享收藏 ② 碎片连成学习路线 ③ 进度与心得可追踪

右侧装饰：半透明彩虹链条弧线连接若干圆点（象征「点连成线」），不要抢主 UI。

风格：Apple 级干净排版 + 治愈 IP；主色粉 #FFB6C1 点缀；无血腥、无夸张 3D、无竞品 Logo。

导出：3840×2160 PNG，留 10% 边距安全区。
```

---

## 三、截图系列（6 张）

### 截图 1 · 一键分享收藏

对应页面：`docs/页面/10-分享保存弹窗.md`

```text
App Store 截图第 1 张：功能「从任意 App 分享到链记」。

设备内 UI：分享审核页——左侧链接封面（或平台 App 图标），右侧标题/平台标签，底部主按钮「确认收藏」品牌粉 #FFB6C1；顶部文案「正在识别标题与简介…」或已成功解析状态。

图外叠加（截图下方或上方渐变条）：
主标题：一键收藏
副标题：从 B站、微信、浏览器分享到链记，自动解析标题与封面

背景：浅灰 #F5F5F7 到淡粉渐变；角落小 IP 挥手；可选 Safari 分享面板示意（弱化，勿喧宾夺主）。
```

### 截图 2 · 碎片库

对应页面：`docs/页面/01-收藏首页.md`

```text
第 2 张：功能「碎片库管理」。

设备内 UI：收藏 Tab 首页——Hero 区 IP +「收藏」标题、碎片卡片列表（标题两行、平台标签、封面缩略图）、顶部筛选 Chip。

图外文案：
主标题：碎片不乱丢
副标题：搜索、筛选，所有链接一目了然

保持中等信息密度，卡片间距 16pt，白卡片轻阴影。
```

### 截图 3 · 连成学习路线

对应页面：`docs/页面/04-创建编辑裢路.md`、`docs/页面/05-裢路详情.md`

```text
第 3 张：功能「把碎片串成链路」。

设备内 UI：链路编辑或链路详情——横向/纵向节点列表，节点间细线或彩虹链连接，显示顺序编号；链路标题醒目。

图外文案：
主标题：碎片连成线
副标题：拖拽排序，搭出你的专属学习路线

强调「点→线」隐喻：背景淡彩虹链条装饰。
```

### 截图 4 · 按节学习

对应页面：`docs/页面/06-裢路学习模式.md`

```text
第 4 张：功能「链路学习模式」。

设备内 UI：学习页——顶部进度「第 2 节 / 共 5 节」+ 线性进度条；中部封面 Hero；学习状态分段（未学/初学/复盘/已掌握）；底部「下一节」主按钮粉色。

图外文案：
主标题：按路线学完
副标题：一节一节学，打开原链、记录心得

氛围专注、不压迫；按钮清晰可点。
```

### 截图 5 · 进度与复盘

对应页面：`docs/页面/11-学习首页增强.md`

```text
第 5 张：功能「学习数据与记录」。

设备内 UI：学习 Tab——学习数据 KPI、学习记录时间轴列表（标题、状态标签、时间分行排版，避免文字挤压）。

图外文案：
主标题：进度看得见
副标题：掌握程度、学习记录，复盘不再靠记性
```

### 截图 6 · 本地优先（信任向）

对应页面：`docs/页面/` 我的 Tab / 碎片详情

```text
第 6 张：功能「本地优先、安心使用」（可选作为收尾）。

设备内 UI：「我的」Tab——简洁设置列表、学习数据概览；或碎片详情页学习状态区。

图外文案：
主标题：本地优先
副标题：核心功能无需注册，数据默认保存在本机

语气可信、温和；可加小锁/本机图标线性风格，勿暗示未实现云功能。
```

---

## 四、预览视频分镜（15–30 秒，可选）

```text
为「链记」写 6 镜 App Preview 分镜，竖屏 9:16，每镜 3–5 秒：

1. 系统分享面板选中「链记」→ 审核页解析成功
2. 碎片进入收藏列表
3. 碎片加入链路，节点连线动画
4. 进入学习模式，点「下一节」切换内容
5. 学习记录时间轴更新
6. 定版 Logo + Slogan「收藏链接，串成你的学习之路」

旁白文案（温柔女声语气文字稿，每句≤12 字）：
「看到好内容？分享给链记。」
「碎片整理成路线。」
「按顺序学完，记下心得。」
「链记，让收藏真正用起来。」

BGM：轻快、无歌词；转场用 iOS 式 ease-out 滑动。
```

---

## 五、负面约束清单

```text
不要：深蓝科技风、Notion/备忘录竞品模仿、虚假五星评价、未实现功能的「AI 全自动」表述、
英文界面出现在中文截图系列、过小字号、截图内状态栏时间不一致、
遮挡底部 Tab 或主按钮的 IP、促销贴纸「限时免费」等（除非真实活动）。
```

---

# English Version

## 1. Project context (fixed prefix)

```text
Design App Store promotional visuals for "LinKee" (Chinese app name: 链记).

Positioning: bookmark links + structured learning paths + progress tracking.
Core idea: "Fragments are dots; chains are lines."
Audience: learners and knowledge workers who save tutorials/articles from Bilibili, WeChat, Xiaohongshu, browsers.
Tagline: Save links, build your learning path.
Key traits: local-first, core features without sign-up; system share extension; study node-by-node with notes.

Brand system (mandatory):
- Tone: warm, encouraging, light; cute mascot IP but not childish; premium iOS clarity, generous whitespace
- Colors: brand pink #FFB6C1, accent yellow #FFD700, accent blue #87CEEB, success green #98FB98
- Background #F5F5F7; cards #FFFFFF; primary text #333333; secondary #888888
- Accent only: rainbow chain gradient (pink→yellow→blue→green→purple), subtle decorative use
- Radius: cards 20pt, primary buttons 16pt; soft shadows rgba(0,0,0,0.08–0.12)
- Typography: SF Pro / PingFang SC for Chinese markets; bold titles, readable body
- Mascot: friendly transparent IP character; never block CTAs
- Avoid: cold corporate blue, dark cyberpunk, cluttered feature walls, generic stock humans unrelated to the app

Deliverables:
- iPhone 6.7" screenshot artboards: 1290×2796 (respect safe areas for notch & home indicator)
- Reserve 15–20% top or bottom for EN headline + subcopy (headline ≤28 chars, subcopy ≤55 chars)
- In-device UI must match the real app: rounded cards, pink/blue palette, bottom tabs: Favorites / Study / Search / Profile
- Series of 5–6 screens telling: Share & save → Library → Build chain → Study mode → Progress review
```

---

## 2. Hero key visual (optional)

```text
Create a 16:9 landscape hero banner for App Store marketing — "LinKee".

Center: iPhone 15 Pro mockup at a slight angle showing the Favorites tab — mascot IP in header, fragment cards with link covers or platform app icons, soft #F5F5F7 background.

Left copy block (English):
- Headline: LinKee
- Subhead: Save links, build your learning path
- Three benefit bullets with simple icons: Share to save · Chain fragments · Track progress & notes

Right decoration: semi-transparent rainbow chain arc connecting dots (dot-to-line metaphor), subtle.

Style: Apple-clean layout + warm mascot; pink #FFB6C1 accents only; no competitor logos.

Export 3840×2160 PNG, 10% safe margin.
```

---

## 3. Screenshot series (6 frames)

### Frame 1 · Share to save

```text
App Store screenshot #1: "Share from any app to LinKee".

In-device UI: Share review screen — link preview card (cover or platform icon), title, platform tag, primary CTA "Confirm" in brand pink; parsing state or success.

Overlay copy:
Headline: Save in one tap
Subcopy: Share from Safari, WeChat, or Bilibili — we fetch public title & cover only

Background: #F5F5F7 to soft pink gradient; small mascot wave; optional faded share sheet hint.
```

### Frame 2 · Fragment library

```text
#2: "Fragment library".

In-device UI: Favorites tab — hero with mascot, fragment list cards (title, platform chip, thumbnail), filter chips.

Overlay:
Headline: Never lose a link
Subcopy: Search and filter every bookmark in one place
```

### Frame 3 · Build a learning chain

```text
#3: "Connect fragments into a chain".

In-device UI: Chain editor or detail — ordered nodes with connectors / rainbow chain accent, clear sequence numbers.

Overlay:
Headline: Dots become a path
Subcopy: Drag to reorder and build your study route
```

### Frame 4 · Study mode

```text
#4: "Study node by node".

In-device UI: Chain learn screen — progress "Section 2 of 5", hero cover, status chips (New / Learning / Review / Mastered), pink "Next" button.

Overlay:
Headline: Learn in order
Subcopy: Open the original link, take notes, move to the next section
```

### Frame 5 · Progress & review

```text
#5: "Visible progress".

In-device UI: Study tab — KPI row + learning timeline cards (title, status pill, time on separate lines, no cramped horizontal text).

Overlay:
Headline: See your progress
Subcopy: Mastery status and session history at a glance
```

### Frame 6 · Local-first trust

```text
#6: "Local-first, privacy-friendly" (closing frame).

In-device UI: Profile tab — clean settings / study stats; or fragment detail with learning status.

Overlay:
Headline: Local-first
Subcopy: Core features work without sign-up; data stays on your device by default

Trustworthy, calm; simple lock/device icon if needed; do not promise unshipped cloud features.
```

---

## 4. App Preview storyboard (optional, 15–30s)

```text
6-shot vertical App Preview storyboard for LinKee, 3–5s each:

1. iOS share sheet → LinKee → review parsed
2. Fragment appears in library
3. Add to chain, nodes connect with light animation
4. Study mode, tap Next, content changes
5. Timeline updates
6. Logo lockup + tagline "Save links, build your learning path"

VO script (gentle, ≤10 words per line):
"Found something useful? Share it to LinKee."
"Turn bookmarks into a path."
"Study in order. Capture notes."
"LinKee — make saving count."

Music: light, no vocals; transitions iOS-style ease-out slides.
```

---

## 5. Global don'ts

```text
Do NOT: dark SaaS template, clone Notion/Apple Notes, fake ratings, "AI auto-learn" claims not in the app,
Chinese UI in the English screenshot set (unless intentional), inconsistent status bar times,
mascot covering tab bar or primary buttons, aggressive sale badges unless actually running a promo.
```

---

## 相关文档

| 文档 | 说明 |
|------|------|
| [APP_STORE_REVIEW_CHECKLIST.md](./APP_STORE_REVIEW_CHECKLIST.md) | 提审清单、商店文案、截图数量 |
| [APP_STORE_VERIFICATION.md](./APP_STORE_VERIFICATION.md) | TestFlight 验证记录 |
| [Design-Brief.md](../Design-Brief.md) | 色彩、组件、IP 规范 |
| [Product-Spec.md](../Product-Spec.md) | 功能与场景 |
| [页面/README.md](./页面/README.md) | 页面地图与流程 |
