# iOS 桌面小组件（Till365Widget）

Runner 已配置 **App Group**：`group.com.nightelf.365till`（见 `Runner/Runner.entitlements`），与 Flutter 中 `Till365HomeWidgetConfig.appGroupId` 一致。

## 在 Xcode 中添加 Widget Extension（一次性）

1. 打开 `ios/Runner.xcworkspace`。
2. **File → New → Target… → Widget Extension**，产品名填 **`Till365Widget`**（与 Dart 里 `iOSName: Till365Widget` 一致），Language **Swift**，Finish。
3. 选中 **Till365Widget** target → **Signing & Capabilities** → **+ Capability → App Groups**，勾选 `group.com.nightelf.365till`（若列表没有则新建同名组）。
4. 将本目录下 **`Till365WidgetEntry.swift`** 中代码合并进 Xcode 生成的 `Till365Widget.swift`（或替换为同逻辑），保证 `kind` 为 **`Till365Widget`**。
5. Clean + Run；长按主屏添加 **365 Till** 小组件。

未添加 Extension 时，主 App 仍可运行；仅无法从主屏添加 iOS 小组件。
