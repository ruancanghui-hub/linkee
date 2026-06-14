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
| [app-ads.txt](./app-ads.txt) | AdMob 授权（同步部署到 `/linkee/`，**根域验证见下**） |
| [deploy-gh-pages.sh](./deploy-gh-pages.sh) | 发布到 `gh-pages` 分支 |
| [deploy-app-ads-root.sh](./deploy-app-ads-root.sh) | 发布到 `ruancanghui-hub.github.io` 根域（AdMob 必需） |

## AdMob app-ads.txt（重要）

AdMob 会从 **App Store 开发者网站域名的根路径** 抓取：

```text
https://ruancanghui-hub.github.io/app-ads.txt
```

**不会**从 `https://ruancanghui-hub.github.io/linkee/app-ads.txt` 完成 iOS 验证（项目 Pages 在子目录）。

### 文件内容（须与 AdMob 控制台完全一致）

```text
google.com, pub-1210970407399902, DIRECT, f08c47fec0942fa0
```

### 一次性设置（根域）

1. 在 GitHub 新建仓库 **`ruancanghui-hub.github.io`**（名称必须一致）
2. 添加 remote：
   ```bash
   git remote add github-pages-root git@github.com:ruancanghui-hub/ruancanghui-hub.github.io.git
   ```
3. 发布：
   ```bash
   chmod +x docs/legal-site/deploy-app-ads-root.sh
   ./docs/legal-site/deploy-app-ads-root.sh
   ```
4. GitHub → 该仓库 **Settings → Pages** → Branch: `main` / root
5. 验证：
   ```bash
   curl https://ruancanghui-hub.github.io/app-ads.txt
   ```
6. AdMob → 应用 → **app-ads.txt** 标签 → **检查更新**（可等待最多 24 小时）

### App Store Connect 域名须一致

Connect 里「技术支持 URL / 营销 URL」的域名必须是 **`ruancanghui-hub.github.io`**（当前已是），不要改成无 app-ads.txt 的其他域。

若仍报「详细信息不一致」，核对 pub ID 是否为 AdMob 账号 **pub-1210970407399902**，且文件中无多余空格、无 BOM、纯 ASCII。

## 同步

应用内完整正文源文件：

- `source/src/assets/legal/privacy_zh.md` / `privacy_en.md`
- `source/src/assets/legal/terms_zh.md` / `terms_en.md`

重大变更时请同步更新本目录 HTML 与应用内 Markdown，然后重新运行 `deploy-gh-pages.sh`。
