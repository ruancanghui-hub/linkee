#!/usr/bin/env bash
# 将 docs/legal-site 发布到 GitHub Pages（gh-pages 分支）
# 前置：已添加 remote `github` 且本机可 push 到 ruancanghui-hub/linkee
#
# 用法（仓库根目录）：
#   ./docs/legal-site/deploy-gh-pages.sh
#
# 首次 push 若 HTTPS 报认证错误，任选其一：
#   gh auth login && gh auth setup-git
#   或配置 SSH：git remote set-url github git@github.com:ruancanghui-hub/linkee.git

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SITE_DIR="$(cd "$(dirname "$0")" && pwd)"
REMOTE="${GITHUB_PAGES_REMOTE:-github}"
BRANCH="${GITHUB_PAGES_BRANCH:-gh-pages}"

if ! git -C "$ROOT" remote get-url "$REMOTE" >/dev/null 2>&1; then
  echo "缺少 git remote「$REMOTE」。请先执行："
  echo "  git remote add github https://github.com/ruancanghui-hub/linkee.git"
  exit 1
fi

DEPLOY_DIR="$(mktemp -d)"
trap 'rm -rf "$DEPLOY_DIR"' EXIT

cp "$SITE_DIR/index.html" "$SITE_DIR/privacy.html" "$SITE_DIR/terms.html" "$SITE_DIR/app-ads.txt" "$DEPLOY_DIR/"
touch "$DEPLOY_DIR/.nojekyll"

cd "$DEPLOY_DIR"
git init -q
git checkout -b "$BRANCH"
git add .
git commit -q -m "Deploy legal-site for GitHub Pages."

git remote add origin "$(git -C "$ROOT" remote get-url "$REMOTE")"
git push -u origin "$BRANCH" --force

echo ""
echo "已推送分支 $BRANCH → $REMOTE"
echo "若尚未开启 Pages，请到 GitHub → Settings → Pages："
echo "  Source: Deploy from a branch"
echo "  Branch: $BRANCH / (root)"
echo ""
echo "Connect 可填："
echo "  隐私政策: https://ruancanghui-hub.github.io/linkee/privacy.html"
echo "  技术支持: https://ruancanghui-hub.github.io/linkee/index.html"
echo ""
echo "AdMob app-ads.txt（项目页备份，非 AdMob 主抓取路径）："
echo "  https://ruancanghui-hub.github.io/linkee/app-ads.txt"
echo "  根域验证请运行: ./docs/legal-site/deploy-app-ads-root.sh"
