# 链记 · 合规静态页（App Store Connect URL）

用于 App Store Connect 填写的 **隐私政策 URL** 与 **技术支持 URL**。

## 部署

将本目录发布到任意 HTTPS 静态托管，例如：

- GitHub Pages（仓库 Settings → Pages → 选 `docs/legal-site` 或单独分支）
- Cloudflare Pages
- 自有域名

## Connect 填写示例

部署完成后，将下列地址填入 App Store Connect（替换 `YOUR_DOMAIN`）：

| 字段 | URL |
|------|-----|
| 隐私政策 URL | `https://YOUR_DOMAIN/privacy.html` |
| 技术支持 URL | `https://YOUR_DOMAIN/index.html` |

## 文件

| 文件 | 说明 |
|------|------|
| [index.html](./index.html) | 支持首页 + 文档链接 + 联系邮箱 |
| [privacy.html](./privacy.html) | 隐私政策摘要（完整版在应用内 assets） |
| [terms.html](./terms.html) | 用户协议摘要（完整版在应用内 assets） |

## 同步

应用内完整正文源文件：

- `source/src/assets/legal/privacy_zh.md` / `privacy_en.md`
- `source/src/assets/legal/terms_zh.md` / `terms_en.md`

重大变更时请同步更新本目录 HTML 与应用内 Markdown。
