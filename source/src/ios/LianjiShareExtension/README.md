# iOS Share Extension 注册说明

源码已在 `LianjiShareExtension/`，首次需在 Xcode 中注册 Target（仅需一次）：

1. 打开 `ios/Runner.xcworkspace`
2. **File → New → Target → Share Extension**，Product Name：`LianjiShareExtension`
3. 删除 Xcode 自动生成的 `ShareViewController.swift`，将本目录下文件加入 Target：
   - `ShareViewController.swift`
   - `Info.plist`（替换 Extension 的 Info.plist 内容）
   - `LianjiShareExtension.entitlements`
4. **Signing & Capabilities**：
   - Runner 与 Extension 均添加 App Group：`group.com.nightelf.365till`
   - Runner 使用 `Runner/Runner.entitlements`
5. Extension **Build Settings → Info.plist File** 指向 `LianjiShareExtension/Info.plist`
6. **Embed App Extensions**：Runner → General → Frameworks, Libraries, and Embedded Content 中加入 `LianjiShareExtension.appex`

完成后，系统分享面板会出现「链记」，分享链接会写入 App Group 并通过 `lianji://share` 唤起主 App 进入审核页。
