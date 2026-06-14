#!/usr/bin/env bash
# 将 app-ads.txt 发布到 GitHub **用户 Pages 根域**
# 目标 URL：https://ruancanghui-hub.github.io/app-ads.txt
#
# AdMob 会从 App Store 开发者网站域名根目录抓取 app-ads.txt，
# 不会读 /linkee/app-ads.txt。必须用 username.github.io 仓库或自定义根域。
#
# 用法（仓库根目录）：
#   ./docs/legal-site/deploy-app-ads-root.sh
#
# 前置：
#   1. GitHub 上已创建仓库 ruancanghui-hub/ruancanghui-hub.github.io（空仓库即可）
#   2. 已 gh auth login 或配置 SSH
#   3. git remote add github-pages-root git@github.com:ruancanghui-hub/ruancanghui-hub.github.io.git

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SITE_DIR="$(cd "$(dirname "$0")" && pwd)"
REMOTE="${GITHUB_USER_PAGES_REMOTE:-github-pages-root}"
BRANCH="${GITHUB_USER_PAGES_BRANCH:-main}"

if ! git -C "$ROOT" remote get-url "$REMOTE" >/dev/null 2>&1; then
  echo "缺少 remote「$REMOTE」。请先创建 GitHub 仓库 ruancanghui-hub.github.io，然后："
  echo "  git remote add github-pages-root git@github.com:ruancanghui-hub/ruancanghui-hub.github.io.git"
  exit 1
fi

REMOTE_URL="$(git -C "$ROOT" remote get-url "$REMOTE")"
if ! git ls-remote "$REMOTE_URL" HEAD >/dev/null 2>&1; then
  echo "无法访问 GitHub 仓库（Repository not found 或无权 push）："
  echo "  $REMOTE_URL"
  echo ""
  echo "请先在浏览器创建仓库（名称必须完全一致）："
  echo "  https://github.com/new"
  echo "  Owner: ruancanghui-hub"
  echo "  Repository name: ruancanghui-hub.github.io"
  echo "  Public · 不要勾选 README / .gitignore"
  echo ""
  echo "创建完成后重试："
  echo "  ./docs/legal-site/deploy-app-ads-root.sh"
  exit 1
fi

DEPLOY_DIR="$(mktemp -d)"
trap 'rm -rf "$DEPLOY_DIR"' EXIT

cp "$SITE_DIR/user-pages-root/app-ads.txt" "$DEPLOY_DIR/"
touch "$DEPLOY_DIR/.nojekyll"

cd "$DEPLOY_DIR"
git init -q
git checkout -b "$BRANCH"
git add .
git commit -q -m "Add app-ads.txt for AdMob verification."

git remote add origin "$REMOTE_URL"
git push -u origin "$BRANCH" --force

echo ""
echo "已推送 app-ads.txt → $REMOTE ($BRANCH)"
echo ""
echo "请到 GitHub → ruancanghui-hub.github.io → Settings → Pages："
echo "  Source: Deploy from a branch"
echo "  Branch: $BRANCH / (root)"
echo ""
echo "生效后验证："
echo "  curl -s https://ruancanghui-hub.github.io/app-ads.txt"
echo ""
echo "AdMob 控制台 → 应用 → app-ads.txt → 检查更新（可能需数分钟至 24 小时）"
