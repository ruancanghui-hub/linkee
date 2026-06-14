#!/usr/bin/env bash
# 打开本工作区时注册 Superpowers 插件路径（Marketplace 缓存或 local 安装）。
set -euo pipefail

# 消费 stdin（Cursor hook 协议）
cat >/dev/null || true

find_superpowers_dir() {
  local local_dir="${HOME}/.cursor/plugins/local/superpowers"
  if [[ -f "${local_dir}/.cursor-plugin/plugin.json" ]]; then
    echo "${local_dir}"
    return 0
  fi

  local cache_root="${HOME}/.cursor/plugins/cache/cursor-public/superpowers"
  if [[ -d "${cache_root}" ]]; then
    local d
    for d in "${cache_root}"/*; do
      if [[ -f "${d}/.cursor-plugin/plugin.json" ]]; then
        echo "${d}"
        return 0
      fi
    done
  fi

  return 1
}

if path="$(find_superpowers_dir)"; then
  printf '{"pluginPaths":["%s"]}\n' "${path}"
else
  printf '{}\n'
fi
