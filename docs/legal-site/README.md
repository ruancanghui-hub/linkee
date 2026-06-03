# 链记 · 合规静态页（App Store Connect URL）

用于 App Store Connect 填写的 **隐私政策 URL** 与 **技术支持 URL**。

GitHub 仓库：[ruancanghui-hub/linkee](https://github.com/ruancanghui-hub/linkee)

## GitHub Pages 部署（推荐）

本地已添加 remote `github`（保留 Gitee 的 `origin` 不变）。

### 1. 登录 GitHub（仅首次）

任选其一：

```bash
# 方式 A：GitHub CLI
brew install gh
gh auth login
gh auth setup-git

# 方式 B：SSH
git remote set-url github git@github.com:ruancanghui-hub/linkee.git
# 确保 ~/.ssh 已配置 GitHub 公钥
```

### 2. 一键发布

在仓库根目录执行：

```bash
chmod +x docs/legal-site/deploy-gh-pages.sh
./docs/legal-site/deploy-gh-pages.sh
```

脚本会将本目录内容推送到 **`gh-pages` 分支**根目录（含 `.nojekyll`）。

### 3. 开启 Pages（仅首次）

GitHub → [linkee Settings → Pages](https://github.com/ruancanghui-hub/linkee/settings/pages)：

- **Source**：Deploy from a branch
- **Branch**：`gh-pages` / **/ (root)**
- 保存后约 1–2 分钟生效

## Connect 填写地址

| 字段 | URL |
|------|-----|
| 隐私政策 URL | `https://ruancanghui-hub.github.io/linkee/privacy.html` |
| 技术支持 URL | `https://ruancanghui-hub.github.io/linkee/index.html` |

## 文件

| 文件 | 说明 |
|------|------|
| [index.html](./index.html) | 支持首页 + 文档链接 + 联系邮箱 |
| [privacy.html](./privacy.html) | 隐私政策摘要（完整版在应用内 assets） |
| [terms.html](./terms.html) | 用户协议摘要（完整版在应用内 assets） |
| [deploy-gh-pages.sh](./deploy-gh-pages.sh) | 发布到 `gh-pages` 分支 |

## 同步

应用内完整正文源文件：

- `source/src/assets/legal/privacy_zh.md` / `privacy_en.md`
- `source/src/assets/legal/terms_zh.md` / `terms_en.md`

重大变更时请同步更新本目录 HTML 与应用内 Markdown，然后重新运行 `deploy-gh-pages.sh`。
