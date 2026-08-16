# 发布说明

状态：可发布
负责人：release-builder
最后更新：2026-08-16

## 发布：链记 1.3.7

版本：`1.3.7`（Build `140`）
日期：2026-08-16
Git tag：`v1.3.7`
对照上一版：`1.3.6`（Build `136`，广告接入）

## 商店发布文案（可直接粘贴）

**标题：** 启动页换上仓鼠 IP

**What's New / 本次更新：**

启动页终于是链记自己的脸了。

• 冷启动改为仓鼠 IP 方标，不再闪过旧的 365 日历图
• 新增 slogan：收藏链接，串成你的学习之路
• 原生启动屏与 App 内启动页对齐，减少品牌跳变

**English (App Store 可选)：**

• New splash with the Lianji hamster mascot
• Slogan: Save links. Build your learning path.
• Native launch screen now matches the in-app splash

## 1. 发布范围

| 领域 | 包含 | 备注 |
| --- | --- | --- |
| 产品需求 | 启动页品牌替换 | Product-Spec 2026-08-15 变更记录 |
| 设计变更 | 仓鼠 IP 方标 + slogan；禁止 365 日历图 | `docs/页面/13-启动页.md`、Design-Brief 13.0 |
| 代码变更 | Flutter Splash、iOS LaunchScreen、我页 ListTile、分享扩展版本号 | 见下方 |
| 迁移/数据变更 | 无 | 无需迁移 |

不包含：广告策略变更、Android 启动页重做、新功能。

## 2. 构建验证

| 检查项 | 命令/方法 | 结果 |
| --- | --- | --- |
| 安装 | 真机 Debug `flutter run`（iPhone 13） | 通过；冷启动后进入主界面 |
| 类型检查 | `dart analyze lib/modules/main/tabs/mine_tab.dart` | 无 error（仅既有 unused 参数 warning） |
| 代码检查 | Stage 1 / Stage 2 审查 | PASS（启动页品牌替换、ListTile 修复） |
| 测试 | 本次无新增自动化测试 | 启动页以真机目视为准 |
| 构建 | iOS Debug 真机编译 | 通过 |
| 手动冒烟测试 | 启动页图标/slogan、「我」页设置列表 | 启动页已对齐仓鼠 IP；ListTile 断言已修 |

## 3. 用户可见的变更

- 冷启动：浅粉渐变底 + 居中仓鼠 IP 方标 +「链记」+ slogan「收藏链接，串成你的学习之路」
- iOS 原生 LaunchScreen 改用独立资源 `SplashLogo`，避免系统缓存旧的 `icon-1024` 365 日历图
- Flutter 启动页与原生启动屏同构，减少闪一下换图

## 4. Bug 修复

- 修复「我」页设置分组里 `SwitchListTile` 被白底圆角容器挡住水波纹，触发 Flutter debug 断言
- 分享扩展 `Info.plist` 改为使用 `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION`，避免缺 `CFBundleVersion` 导致安装失败
- Flutter 3.44 下关闭 Swift Package Manager，避免 `google_mobile_ads` 与 `webview_flutter_wkwebview` 冲突导致无法编译
- `tdesign_flutter` 改用兼容 Flutter 3.44 `IconData` 的 git 源，修复编译失败

## 5. 已知问题

| 问题 | 严重程度 | 临时解决方案 |
| --- | --- | --- |
| 已安装过旧包的设备，iOS 可能仍缓存旧 LaunchScreen | 中 | 删 App 重装；若安装卡住，重启 iPhone 后再装 |
| Android `launch_background.xml` 仍可能铺旧 IP 插画 | 中 | 本次 iOS 优先，Android 启动页未改 |
| 中国大陆地区不展示 AdMob（产品策略） | 低 | 海外账号/地区可见；与本次启动页无关 |
| LaunchScreen slogan 写死中文 | 低 | 英文系统仍显示中文 slogan |
| 桌面图标缓存偶发仍显示旧图标 | 低 | 删 App 重装，或等系统刷新图标缓存 |

## 6. 回滚方案

1. 上一可用版本：`1.3.6`（commit `f87fe89`，广告接入上架版）。
2. 回滚：`git checkout f87fe89`（或切回 tag 前的 `feature_2.0_version`），按该版本重新 Archive / 上传。
3. 无需回滚用户数据或迁移。
4. 回滚后启动页会回到 365 日历图，属预期。
5. 若 App Store 已提交 1.3.7：在 App Store Connect 拒绝该版本或提交 1.3.6 的新 build。

## 7. 发布决策

- [x] 产品范围与 `Product-Spec.md` 一致。
- [x] UI 与 `docs/页面/13-启动页.md` / Design-Brief 13.0 一致。
- [x] Stage 1 审查通过。
- [x] Stage 2 审查通过。
- [x] 真机 Debug 可运行。
- [x] 回滚方案明确。

决策：发布 1.3.7（Build 140）。App Store 提交需在 Xcode Archive 后单独执行。
