# 链记 · TestFlight / 提审前验证记录

**验证日期**：2026-06-01

## 自动化验证（已通过）

| 项 | 命令 / 结果 |
|----|-------------|
| Dart 静态分析 | `flutter analyze`（合规相关文件无 error） |
| iOS Release 编译 | `flutter build ios --release --no-codesign` ✓ |
| Share Extension 嵌入 | `Runner.app/PlugIns/LianjiShareExtension.appex` 存在 ✓ |

## 真机验收（提审前请人工执行）

按 [APP_STORE_REVIEW_CHECKLIST.md](../APP_STORE_REVIEW_CHECKLIST.md) **第十七节 E**：

1. 删 App 重装 → 协议门 → 同意进入
2. Safari 分享链接 → 链记 → 保存成功
3. 我的 → 隐私 / 协议可读
4. 卸载重装 → 数据清空
5. TestFlight 包与 Archive 行为一致

## 上传 TestFlight

```bash
cd source/src/ios
# 配置 .env（ASC_KEY_*、IOS_BUNDLE_ID=com.nightelf.linkee）
bundle exec fastlane beta
```

## Connect 必填 URL

部署 [docs/legal-site/](../legal-site/) 后填写隐私政策 URL 与支持 URL。
