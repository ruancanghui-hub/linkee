# 开发计划

状态：进行中
负责人：dev-builder
最后更新：2026-05-31

## 1. 当前进度锚点

当前阶段：阶段 1 · 基础搭建
当前任务：P1-T1 项目脚手架（Flutter + GetX + flutter_modular）
下一步操作：P1-T2 核心数据模型（Fragment / ChainRoute）

## 2. 源文档

| 文档 | 状态 | 备注 |
| --- | --- | --- |
| `PRODUCT-MODEL.md` | 活跃 | 产品思维内核和可复用判断。 |
| `Product-Spec.md` | 草稿 | 产品需求的唯一权威来源。 |
| `Design-Brief.md` | 草稿 | 视觉和交互的唯一权威来源。 |
| `docs/参考工程/` | 活跃 | Flutter + GetX + flutter_modular 架构参考。 |
| `DEV-PLAN.md` | 进行中 | 执行计划和进度锚点。 |

## 3. 技术栈

| 层级 | 选择 | 原因 | 状态 |
| --- | --- | --- | --- |
| 前端 | Flutter 3 | 跨平台 iOS 优先 | 已确定 |
| 状态 / 路由 | GetX + flutter_modular | 对齐参考工程 | 已接入 |
| 存储 | TBD | 本地 SQLite / Hive 待定 | 草稿 |
| 测试 | flutter_test | 官方测试框架 | 草稿 |
| 构建 / 部署 | flutter build ios | 模拟器 / 真机 | 可用 |

## 4. 项目结构

```text
lib/
├── main.dart                 # 入口 → bootstrap
├── bootstrap/
│   └── app_bootstrap.dart    # ModularApp 启动
├── app/
│   ├── app_module.dart       # 根模块 DI + 路由
│   ├── app_widget.dart       # MaterialApp.router
│   └── routes/app_routes.dart
├── core/
│   ├── services/             # 全局服务
│   └── navigation/           # 路由观察者
├── modules/
│   ├── main/                 # 四 Tab 主界面
│   │   ├── main_module.dart
│   │   ├── main_page.dart
│   │   ├── main_controller.dart
│   │   └── tabs/             # 收藏 / 学习 / 搜索 / 我的
│   └── not_found/
├── shared/
│   ├── theme/                # LianjiTheme + 设计稿缩放
│   ├── widgets/              # TabBar 等共用组件
│   └── utils/
└── infra/                    # （待建）Repository / Network
```

## 5. 阶段

### 阶段 0：产品与设计基础

目标：将想法转化为可执行的产品、设计和开发文档。

| 任务 | 负责 Skill | 交付物 | 验证方式 | 状态 |
| --- | --- | --- | --- | --- |
| P0-T1 | product-spec-builder | `Product-Spec.md` | 需求有验收标准 | 待开始 |
| P0-T2 | design-brief-builder | `Design-Brief.md` | 设计规则足够具体 | 待开始 |
| P0-T3 | design-maker | 设计稿或替代设计说明 | UI 状态已覆盖 | 部分完成 |

### 阶段 1：基础搭建

目标：创建最小可用的产品骨架。

| 任务 | 负责 Skill | 交付物 | 验证方式 | 状态 |
| --- | --- | --- | --- | --- |
| P1-T1 | dev-builder | 项目脚手架 | 应用可本地启动 | **已完成** |
| P1-T2 | dev-builder | 核心数据模型 | 类型/测试通过 | 待开始 |
| P1-T3 | dev-builder | 主界面骨架 | 与设计稿视觉对比 | 进行中 |

### 阶段 2：核心流程

目标：实现主要的用户价值闭环。

| 任务 | 负责 Skill | 交付物 | 验证方式 | 状态 |
| --- | --- | --- | --- | --- |
| P2-T1 | dev-builder | 核心流程步骤 1 | 功能测试/手动检查 | 待开始 |
| P2-T2 | dev-builder | 核心流程步骤 2 | 功能测试/手动检查 | 待开始 |
| P2-T3 | code-review | 任务级审查 | Stage 1 和 Stage 2 通过 | 待开始 |

### 阶段 3：加固与发布

目标：准备可用的发布版本。

| 任务 | 负责 Skill | 交付物 | 验证方式 | 状态 |
| --- | --- | --- | --- | --- |
| P3-T1 | bug-fixer | 已知 bug 修复 | 回归检查通过 | 待开始 |
| P3-T2 | code-review | 阶段级审查 | 集成检查通过 | 待开始 |
| P3-T3 | release-builder | 发布构建和说明 | 构建产物可运行 | 待开始 |

## 6. 审查策略

- 每个涉及代码变更的任务都需要 Stage 1 和 Stage 2 审查。
- Stage 1 检查 Spec 和设计一致性。
- Stage 2 检查代码质量、可维护性、安全性和测试。
- Stage 2 的修复必须重新回到 Stage 1。

## 7. 验证命令

| 用途 | 命令 | 提交前必须执行 |
| --- | --- | --- |
| 安装 | `flutter pub get` | 否 |
| 静态分析 | `flutter analyze lib/` | 是 |
| 测试 | `flutter test` | 是 |
| iOS 构建 | `flutter build ios --simulator --no-codesign` | 是 |
| 运行 | `flutter run` | 否 |

## 8. 风险

| 风险 | 影响 | 缓解措施 |
| --- | --- | --- |
| 产品模型缺失 | 在没有产品判断的情况下写代码 | 在 Product Spec 之前运行 product-model-builder。 |
| 需求太模糊 | 返工 | 编码前运行 product-spec-builder。 |
| 设计稿缺失 | UI 不一致 | 创建设计稿或记录替代方案。 |
| 长上下文漂移 | 错误假设 | 每个阶段开始时重新读取文档。 |

## 9. 变更记录

| 日期 | 变更内容 | 原因 |
| --- | --- | --- |
| 2026-05-31 | lib/ 重构为 GetX + flutter_modular 分层 | 对齐 docs/参考工程/ 架构 |
| TBD | 初始框架 | Harness 初始化 |
