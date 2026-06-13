# 365 Till（365Till）

Flutter 模块化应用（**V1** 以 [docs/需求文档.md](docs/需求文档.md) 为准）：保留原 **五 Tab** 壳（倒数日 / 倒数本 / 历史上的今天 / 我的 / 更多），其中「倒数日」Tab 的数据与交互为 V1 流程（排序、农历、详情、长按删、表单创建）；「计算」「设置」从 AppBar 或工具入口进入。**已配置 Supabase 并登录**时事件与提醒配置同步云端；**未配置或未登录**时事件仅保存在本机。偏好（日期显示顺序、通知总开关等）始终使用 **SharedPreferences**。

> `history_of_today` Edge Function 供「历史上的今天」Tab 调用；部署方式见下文。

## 环境

- Flutter SDK（与 `pubspec.yaml` 中 `sdk` 约束一致）
- [Supabase CLI](https://supabase.com/docs/guides/cli)（迁移与 Edge Functions 部署）

Dart 包名：`till365`（`pubspec.yaml` 的 `name`）。

## Supabase 配置

1. 创建项目，在 **SQL** 中执行或推送迁移：  
   `supabase db push`（迁移文件见 [supabase/migrations](supabase/migrations)）。
2. **Authentication**：启用 Email 注册/登录（或你选用的方式）。
3. **Edge Function** `history_of_today`：  
   - 设置密钥：`supabase secrets set GEMINI_API_KEY=你的_Google_AI_Studio_Key`  
   - 部署：`supabase functions deploy history_of_today`  
   - 函数源码：[supabase/functions/history_of_today/index.ts](supabase/functions/history_of_today/index.ts)
4. **Edge Function** `resolve_link`（分享链接标题/封面解析兜底）：  
   - 部署：`./scripts/deploy_resolve_link.sh` 或 `supabase functions deploy resolve_link --no-verify-jwt`  
   - 函数源码：[supabase/functions/resolve_link/index.ts](supabase/functions/resolve_link/index.ts)  
   - 客户端未配置 Supabase 时仅走本机 HTML 解析；配置后客户端失败会自动请求该函数。

## iOS VIP 买断内购（服务端验单）

本项目默认产品 ID：
- `com.yucheng.plugindemo.vip.lifetime`（可按你的 App Store Connect 配置修改）

服务端需要：
1. 推送迁移（新增 `iap_receipts` 与 `user_entitlements`）：  
   `supabase db push`
2. 配置验单函数密钥：  
   ```bash
   supabase secrets set \
     IOS_VIP_PRODUCT_ID=com.your.bundle.vip.lifetime \
     APPLE_SHARED_SECRET=your_shared_secret_if_needed
   ```
3. 部署验单函数：  
   `supabase functions deploy verify_ios_purchase`

客户端流程：
- 设置页点击「立即购买」-> iOS 支付 -> 调用 `verify_ios_purchase` 验单 -> 写入 `user_entitlements` -> VIP 解锁。
- 支持「恢复购买」按钮用于换机或重装恢复。

## 运行 Flutter

使用 `--dart-define` 传入 Supabase 公网 URL 与 anon key（勿把 `service_role` 打进客户端）：

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJhbG...
```

未配置上述变量时，登录页可使用 **演示登录**；事件将保存在 **本机**（SharedPreferences），与云端无关。

## iOS 一键发布（Fastlane）

已提供：
- `ios/fastlane/Appfile`
- `ios/fastlane/Fastfile`

### 1) 安装 fastlane（仅首次）

```bash
cd ios
bundle init
bundle add fastlane
bundle exec fastlane --version
```

### 2) 准备环境变量

必填（建议放在 CI Secret）：

```bash
export FASTLANE_APPLE_ID="your_apple_id@example.com"
export IOS_BUNDLE_ID="com.yucheng.plugindemo"
export IOS_TEAM_ID="762B93YY5P"
export ASC_KEY_ID="YOUR_KEY_ID"
export ASC_ISSUER_ID="YOUR_ISSUER_ID"
export ASC_KEY_CONTENT="$(cat AuthKey_XXXXXX.p8)"
export IOS_BUILD_NAME="1.0.0"
export IOS_BUILD_NUMBER="3"
```

可选：
- `ASC_KEY_IS_BASE64=true`（当 `ASC_KEY_CONTENT` 使用 Base64 时）
- `IOS_IPA_PATH`（默认 `../build/ios/ipa/Runner.ipa`）
- `SKIP_WAIT_FOR_PROCESSING`（TestFlight 上传后是否等待处理）
- `TESTFLIGHT_EXTERNAL=true`（外部测试分发）
- `SUBMIT_FOR_REVIEW=true`（`release` lane 自动提交审核）
- `AUTOMATIC_RELEASE=true`（审核通过后自动发布）

### 3) 执行发布

```bash
cd ios
bundle exec fastlane beta     # 上传 TestFlight
bundle exec fastlane release  # 提交 App Store（默认不自动提交审核）
```

## 上架前检查（简要）

- **权限**：Android 13+ 通知权限已在 [AndroidManifest.xml](android/app/src/main/AndroidManifest.xml) 声明；iOS 日历/通知/提醒等用途说明见 [Info.plist](ios/Runner/Info.plist)，并已通过 [en.lproj / zh-Hans.lproj 的 InfoPlist.strings](ios/Runner/) 做中英本地化（系统弹窗不读 Flutter ARB）。提交 App Store 前请在 Xcode 归档检查 **Privacy** 与依赖自带的 Privacy Manifest（各 Pod 已可能包含清单）。详细自检见 [docs/APP_STORE_REVIEW_CHECKLIST.md](../../docs/APP_STORE_REVIEW_CHECKLIST.md)。
- **合规**：设置内提供隐私政策、用户协议与意见反馈入口（[lib/modules/legal/legal_documents_pages.dart](lib/modules/legal/legal_documents_pages.dart)）；发布前请将反馈邮箱与正文替换为正式内容，并准备商店隐私问卷（若使用 Supabase 同步账号与事件数据）。
- **构建**：`flutter build apk` / `flutter build appbundle` / `flutter build ipa`；生产环境勿将 `service_role` 写入客户端。
- **真机**：验证本地通知调度、点击通知进入详情、冷启动、关闭通知总开关后不再响铃。

## 参考

- 参考前端：[参考工程/emeraldays/src/App.tsx](参考工程/emeraldays/src/App.tsx)  
- 产品扩展需求（农历等）：[docs/需求文档.md](docs/需求文档.md)（未在参考 React 中实现的部分为后续迭代）

更多 Flutter 文档见 [Flutter 在线文档](https://docs.flutter.dev/)。
