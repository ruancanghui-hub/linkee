# 开发计划

状态：进行中
负责人：dev-builder
最后更新：2026-08-15

## 0. 文档权威说明

| 文档 | 用途 |
|---|---|
| `Product-Spec.md` | 功能需求的唯一权威来源 |
| `Design-Brief.md` | UI/交互规范的唯一权威来源 |
| `docs/页面/*.md` | 具体页面设计稿 |
| `docs/《链记》APP UI设计规范0.md` | 色彩/字体/IP 规范 |
| `PRODUCT-MODEL.md` | 产品判断和数据模型 |

---

## 1. 当前进度锚点

当前阶段：阶段 2 · 核心功能
当前任务：启动页品牌替换（仓鼠 IP + slogan）
下一步操作：P2 链路学习模式增强（完成屏动效、分享）

### 2026-08-15 更新

- ✅ 启动页去掉 365Till 日历图，改用仓鼠 IP `icon-1024.png` + slogan
- ✅ iOS LaunchScreen 与 Flutter Splash 首帧对齐

### 2026-05-31 更新

- ✅ `StudyStatsService`：聚合 Fragment/Chain/Session KPI、待续节点、时间线、近 7 日统计
- ✅ `StudyController` + `study_tab.dart`：Hive 真实数据、空态、继续走链导航
- ✅ `ChainLearnPage` + `/chain/learn/:id` 路由：逐节学习、掌握度、记录心得、完成屏
- ✅ `StudyNoteSheet`：首次写入 `StudySession`，联动 Tab 刷新
- ✅ `LocalProfileService` + `MineController` + `mine_tab.dart`：本地昵称/统计/图表/打卡
- ✅ `LianjiProfileEditPage` / `LianjiSettingsPage`：资料编辑、反馈、隐私、关于、清缓存
- ✅ 碎片详情：掌握度 Segmented + 记录心得入口
- ✅ `study_stats_service_test.dart` 单元测试

---

## 2. 技术栈

| 层级 | 选择 | 原因 | 状态 |
|---|---|---|---|
| 跨端框架 | Flutter 3 | 跨平台 iOS 优先 | ✅ 已确定 |
| 状态管理 | GetX + flutter_modular | 对齐参考工程架构 | ✅ 已接入 |
| 本地存储 | Hive | 轻量、支持复杂对象、本地优先 | 待接入 |
| 路由 | GetX 路由（`GetMaterialApp`） | 与 modular 集成 | ✅ 已接入 |
| 网络 | Dio + dio_cookie_manager | 链接解析 API 调用 | ✅ 已接入 |
| 分享 | share_plus | 系统分享能力 | ✅ 已接入 |
| 外部跳转 | url_launcher | 打开原链接 | ✅ 已接入 |
| 图标 | hugeicons ^1.1.7 | 统一线性风格 | ✅ 已接入 |
| 主题 | 自定义 LianjiTheme | 粉色系 iOS + IP | ✅ 部分完成 |
| 测试 | flutter_test | 官方测试框架 | ✅ 已确定 |
| 构建 | `flutter build ios --simulator --no-codesign` | iOS 模拟器构建 | ✅ 可用 |

---

## 3. 现有项目结构

```
lib/
├── main.dart                         # 入口 → app_bootstrap
├── bootstrap/
│   └── app_bootstrap.dart            # ModularApp 启动
├── app/
│   ├── app_module.dart               # 根模块 DI + 路由注册
│   ├── app_widget.dart               # GetMaterialApp
│   └── routes/
│       └── app_routes.dart           # 路由定义
├── core/                             # 跨领域公共服务
│   ├── services/                    # 通知、分享、用户配置等
│   ├── date/                         # 日期工具
│   ├── locale/                       # 国际化
│   └── ...
├── infra/                            # 数据层
│   ├── network/                      # Dio API 封装
│   └── repositories/                 # Repository 模式
├── modules/                          # 功能模块（按页面/特性）
│   ├── main/                         # 四 Tab 主界面
│   │   ├── main_page.dart           # 底部 TabBar 容器
│   │   ├── main_controller.dart
│   │   ├── main_module.dart
│   │   └── tabs/
│   │       ├── home_tab.dart         # 收藏 Tab（待改造）
│   │       ├── study_tab.dart        # 学习 Tab（待改造）
│   │       ├── search_tab.dart       # 搜索 Tab（待改造）
│   │       └── mine_tab.dart         # 我的 Tab（待改造）
│   ├── fragment/                     # 【待创建】碎片管理
│   ├── chain/                        # 【待创建】链路管理
│   ├── chain_learn/                  # 【待创建】学习模式
│   └── ...
├── shared/
│   ├── theme/                        # 主题系统
│   │   ├── lianji_theme.dart        # 粉色主题配置
│   │   ├── lianji_tokens.dart        # 设计 Token
│   │   ├── lianji_typography.dart    # 字体层级
│   │   └── ...
│   ├── widgets/                      # 通用组件
│   │   ├── lianji_pressable.dart     # 按钮组件
│   │   ├── lianji_segmented.dart     # Segmented Control
│   │   ├── lianji_tabbar.dart        # TabBar
│   │   ├── lianji_search_pill.dart   # 搜索条
│   │   └── ...
│   └── utils/
└── domain/                           # 【待创建】领域层
    ├── models/                       # 实体类（Fragment, Chain, ChainNode, StudySession）
    └── repositories/                  # Repository 接口定义
```

---

## 4. 阶段

### 阶段 0：产品与设计基础 ✅ 已完成

目标：将想法转化为可执行的产品、设计文档。

| 任务 | 交付物 | 状态 |
|---|---|---|
| P0-T1 | `Product-Spec.md` — 结构化需求 + 验收标准 | ✅ 已完成 |
| P0-T2 | `Design-Brief.md` — UI/交互规范 | ✅ 已完成 |
| P0-T3 | `docs/页面/*.md` — 12 个页面设计稿 | ✅ 已完成 |

### 阶段 1：基础搭建

目标：创建最小可用骨架，包含数据模型和四 Tab 基础框架。

| 任务 | 交付物 | 验证方式 | 依赖 | 状态 |
|---|---|---|---|---|
| P1-T1 | 项目脚手架 + 主题系统 | 应用可本地启动 | — | ✅ 已完成 |
| P1-T2 | **核心数据模型** | 类型检查 + 单元测试 | P0 | **进行中** |
| P1-T3 | 四 Tab 骨架（收藏/学习/搜索/我的） | 视觉对比设计稿 | P1-T1 | 待开始 |
| P1-T4 | 本地存储层（Fragment/Chain CRUD） | 集成测试 | P1-T2 | 待开始 |

#### P1-T2 详细任务：核心数据模型

**涉及文件（新建）**：

```
lib/domain/models/
├── fragment.dart          # Fragment 实体 + LearnStatus enum
├── chain.dart             # Chain 实体 + ChainColor enum
├── chain_node.dart        # ChainNode 实体
├── study_session.dart     # StudySession 实体
└── platform.dart          # Platform enum

lib/infra/repositories/
├── fragment_repository.dart
├── chain_repository.dart
└── study_session_repository.dart
```

**验收标准**：
- [ ] Fragment 模型包含所有字段（id, url, title, description, coverUrl, platform, tags, note, learnStatus, openCount, createdAt, updatedAt）
- [ ] Chain 模型包含所有字段（id, title, description, coverColor, isPublic, shareToken, createdAt, updatedAt）
- [ ] ChainNode 模型包含所有字段（id, chainId, fragmentId, order, nodeNote）
- [ ] StudySession 模型包含所有字段（id, chainId?, fragmentId, nodeId?, note, duration, createdAt）
- [ ] 所有 enum 有完整值：LearnStatus (unlearned/learning/mastered)、Platform (bilibili/zhihu/wechat/weibo/xiaohongshu/web/other)、ChainColor (pink/purple/blue/green/orange/yellow)
- [ ] 数据模型通过 Dart 类型检查（无 `dynamic` 滥用）
- [ ] Repository 接口定义完整（create/read/update/delete/list）

#### P1-T3 详细任务：四 Tab 骨架

**涉及文件（改造）**：
- `lib/modules/main/tabs/home_tab.dart` → 改造为收藏 Tab
- `lib/modules/main/tabs/study_tab.dart` → 改造为学习 Tab
- `lib/modules/main/tabs/search_tab.dart` → 搜索 Tab
- `lib/modules/main/tabs/mine_tab.dart` → 我的 Tab

**改造范围**：
- 按设计稿重写 Tab 内容，移除旧的日历/纪念日代码
- Tab 图标切换为 Hugeicons
- 底部 TabBar 样式对齐 Design-Brief
- 空态组件（IP 表情 + 引导文案）
- 骨架屏 Shimmer 组件

**验收标准**：
- [ ] 四个 Tab 均能切换，内容与设计稿一致
- [ ] 收藏 Tab 显示：Hero + 搜索条 + 链路横向滚动 + Segment + 碎片列表
- [ ] 学习 Tab 显示：进行中链路大卡 + KPI + 待续节点
- [ ] 搜索 Tab：有搜索框，支持跳转
- [ ] 我的 Tab：基础信息 + 设置入口
- [ ] 无现有旧代码残留（事件/纪念日相关）
- [ ] `flutter analyze lib/` 无 error

### 阶段 2：核心流程（MVP）

目标：实现完整的用户价值闭环（分享保存 → 碎片管理 → 链路 CRUD → 学习模式）。

| 任务 | 交付物 | 验证方式 | 依赖 | 状态 |
|---|---|---|---|---|
| P2-T1 | 分享保存弹窗（FR-001） | 功能测试 | P1-T4 | 待开始 |
| P2-T2 | 碎片详情页（FR-002） | 功能测试 | P1-T4 | 待开始 |
| P2-T3 | 链路列表 + 创建编辑页（FR-003） | 功能测试 | P1-T4 | 待开始 |
| P2-T4 | 链路详情页（FR-004） | 功能测试 | P2-T3 | 待开始 |
| P2-T5 | 链路学习模式（FR-005） | 功能测试 | P2-T4 | 待开始 |
| P2-T6 | 记录学习心得（FR-006）+ 打开原链接（FR-007） | 功能测试 | P2-T5 | 待开始 |
| P2-T7 | 加入链路选择器（FR-008） | 功能测试 | P2-T3 | 待开始 |

#### P2-T1 详细任务：分享保存弹窗

**路由**：`ShareSaveSheet`（Bottom Sheet，半屏）

**验收标准**：
- [ ] 骨架屏 + IP 加载动画 +「正在抓取标题与封面…」
- [ ] 解析成功后显示：封面 + 标题 + 来源平台 + 时间
- [ ] 解析失败时：保留 URL + 手动输入标题 +「仍要保存」
- [ ] 单选：仅碎片 / 加入已有链路 / 新建链路
- [ ] 标签 Chip 可编辑
- [ ] 保存按钮：全宽粉，正常 / 禁用 / loading 三态
- [ ] 保存成功后 Toast「已保存到链记」

#### P2-T2 详细任务：碎片详情页

**路由**：`/fragment/:id`

**验收标准**：
- [ ] Hero 封面 16:9 + 平台 Pill
- [ ] 标题（3行）+ 简介（4行可展开）+ 标签 Chip + 原链接
- [ ] 双 CTA：「打开原链接」（主）+「加入链路」（次）
- [ ] KPI 三格：打开次数 / 最近打开 / 掌握状态
- [ ] 所属链路列表（若有）+ 学习记录时间线
- [ ] 吸底「+ 记录本次学习」
- [ ] 右更多菜单：编辑 / 删除 / 复制链接

#### P2-T3 详细任务：链路列表 + 创建编辑页

**路由**：`/chains` + `/chain/edit/:id?`

**链路列表验收标准**：
- [ ] 统计条：总条数 + 总节点数
- [ ] 排序下拉：最近更新 / 创建时间 / 进度
- [ ] 链路卡片：封面渐变 + 节点数角标 + 标题描述 + 彩虹进度条 + 迷你链可视化
- [ ] + 新建按钮
- [ ] 长按快捷菜单：编辑 / 分享 / 删除
- [ ] 空态：IP「困困哒」+ 引导文案

**创建/编辑页验收标准**：
- [ ] 顶栏：取消 / 编辑链路 / 保存
- [ ] 封面颜色选择器：6 色圆形
- [ ] 标题输入（1-30字）+ 简介 TextArea
- [ ] 节点列表：序号①②③ + 封面 + 标题 + 拖拽手柄 + 删除
- [ ] 节点间彩虹虚线连接
- [ ] 节点说明（可选）
- [ ] 底部添加：从收藏选择 / 粘贴链接
- [ ] 校验：标题必填、节点≥2、节点≤50
- [ ] 拖拽排序实时更新序号

#### P2-T4 详细任务：链路详情页

**路由**：`/chain/:id`

**验收标准**：
- [ ] Hero：渐变封面 + 标题 + 简介 + 进度环（百分比）
- [ ] 双 CTA：「继续学习」/「从头开始」（根据进度）+「编辑链路」
- [ ] 链路地图：竖向时间轴，节点间彩虹实线 + 链环
- [ ] 节点行：序号圆（已学=实心粉/当前=脉冲/未学=空心）+ 封面 + 标题 + 状态 Pill
- [ ] 当前节点高亮浅粉底
- [ ] 底部数据：总学习次数 + 最近学习时间
- [ ] 点击节点 → 碎片详情

#### P2-T5 详细任务：链路学习模式

**路由**：`/chain/learn/:chainId`

**验收标准**：
- [ ] 全屏无 Tab Bar
- [ ] 顶栏：退出（二次确认）+ 节点 N/M + 跳过本节
- [ ] 彩虹进度条（4pt 全宽）
- [ ] 当前节点：节标题 + 封面大图 + 平台 + 简介
- [ ] 节点过渡说明卡片（若有）
- [ ] 「打开原内容学习」：跳转外链，返回后保持状态
- [ ] 掌握程度 Segmented：`未学` `初学` `复盘` `已掌握`
- [ ] 「记录心得」+「下一节 →」
- [ ] 最后一节完成 → confetti + IP 点赞 + 完成页
- [ ] 退出时 Toast「进度已保存」

#### P2-T6 详细任务：记录心得 + 打开原链接

**记录心得 Modal**：
- [ ] 显示当前节点/碎片名
- [ ] TextArea：min 120pt，placeholder，500 字上限
- [ ] 勾选「标记本节为已掌握」
- [ ] 保存（空内容可保存）+ 跳过
- [ ] 保存后写入时间线

**打开原链接**：
- [ ] url_launcher 跳转外部 APP/浏览器
- [ ] 成功打开后 openCount +1
- [ ] URL 失效时 Toast「链接已失效」

#### P2-T7 详细任务：加入链路选择器

**路由**：Bottom Sheet Modal（覆盖碎片详情 / 编辑链路）

**验收标准**：
- [ ] 半屏 Sheet，拖拽条
- [ ] 「+ 新建链路并加入」虚线按钮
- [ ] 已有链路列表：Radio + 封面 + 名 + 节点数
- [ ] 插入位置：追加到末尾 / 选择位置
- [ ] 确认按钮：全宽粉，未选时禁用
- [ ] 成功后 Toast「已加入」+ 关闭

### 阶段 3：增强体验

目标：完善搜索、数据展示和个人中心。

| 任务 | 交付物 | 验证方式 | 依赖 | 状态 |
|---|---|---|---|---|
| P3-T1 | 收藏首页完整实现（FR-009） | 手动验证 | P2-T2 | 待开始 |
| P3-T2 | 学习首页完整实现（FR-010） | 手动验证 | P2-T5 | 待开始 |
| P3-T3 | 全局搜索增强 | 手动验证 | P2-T2 | 待开始 |
| P3-T4 | 本地存储加密/数据迁移 | 集成测试 | P1-T4 | 待开始 |

### 阶段 4：分享闭环（P1）

| 任务 | 交付物 | 验证方式 | 依赖 | 状态 |
|---|---|---|---|---|
| P4-T1 | 分享链路预览 + 他人查看页 | 功能测试 | P2-T4 | 待开始 |

### 阶段 5：加固与发布

| 任务 | 交付物 | 验证方式 | 依赖 | 状态 |
|---|---|---|---|---|
| P5-T1 | 已知 bug 修复 + 回归检查 | 测试通过 | P2 全部 | 待开始 |
| P5-T2 | 阶段级集成审查 | Stage 1 + Stage 2 | P5-T1 | 待开始 |
| P5-T3 | 发布构建 + RELEASE.md | 构建产物可运行 | P5-T2 | 待开始 |

---

## 5. 代码规范

### 5.1 命名规则

| 类型 | 规则 | 示例 |
|---|---|---|
| 文件 | 小写下划线 | `fragment_repository.dart` |
| 类 | 大驼峰 | `class FragmentModel` |
| 枚举值 | 全小写下划线 | `LearnStatus.unlearned` |
| 常量 | 全大写下划线 | `MAX_NODE_COUNT = 50` |
| GetX Controller | `XxxController` | `FragmentController` |
| 路由命名 | `/fragment/:id` | — |

### 5.2 组件分层

| 层级 | 规则 |
|---|---|
| `shared/widgets/` | 无状态展示组件，可在任意模块复用 |
| `modules/xxx/` | 页面 + Controller，仅限本模块 |
| `domain/models/` | 纯数据模型，无 UI 依赖 |
| `infra/` | 网络 + Repository，无 UI 依赖 |

### 5.3 禁止事项

- **禁止**：在 `domain/models/` 中引入任何 UI 依赖（`flutter/material.dart`）
- **禁止**：在 `infra/` 中直接使用 `GetX` 状态管理
- **禁止**：在 Controller 中直接写业务逻辑，必须调用 Repository
- **禁止**：提交带有 `TODO` / `FIXME` 的代码（除非有对应的 Issue）

---

## 6. 验证命令

| 用途 | 命令 | 提交前必须 |
|---|---|---|
| 安装依赖 | `flutter pub get` | 否 |
| 静态分析 | `flutter analyze lib/` | **是** |
| 类型检查 | `dart analyze lib/` | 是 |
| 单元测试 | `flutter test` | 是 |
| iOS 模拟器构建 | `flutter build ios --simulator --no-codesign` | 是 |
| 完整分析（含警告） | `flutter analyze lib/ --fatal-infos` | 是 |

**当前分析状态**：`flutter analyze lib/` 应为 0 error。

---

## 7. 风险

| 风险 | 影响 | 缓解措施 |
|---|---|---|
| P1-T3 改造可能影响现有 Tab 功能 | 中 | 先备份，再改造，每次改完 `flutter analyze` |
| 分享 Extension iOS 权限受限 | 高 | MVP 阶段先做 App 内粘贴链接作为兜底 |
| Hive 迁移困难 | 中 | 数据模型变更时设计迁移脚本 |
| 长上下文导致代码不一致 | 高 | 每个 Task 前重新读取 Product-Spec + Design-Brief |

---

## 8. 变更记录

| 日期 | 变更内容 | 原因 |
|---|---|---|
| 2026-05-31 | 文档全面填实（Product-Spec + Design-Brief + PRODUCT-MODEL） | 用户启动产品开发 |
| 2026-05-31 | DEV-PLAN.md 全面重构，对齐产品需求和实际代码 | 文档和代码脱节 |
