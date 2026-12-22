#!/usr/bin/env bash
# 还原：用最近的 .orig-<时间戳> 备份覆盖回去
set -euo pipefail

find_install() {
  for c in \
    "${1:-}" \
    "/c/Program Files/DeepSeek Harness" \
    "/d/Programs/DeepSeek Harness" \
    "$LOCALAPPDATA/Programs/DeepSeek Harness" \
    "/e/Programs/DeepSeek Harness"; do
    [ -n "$c" ] && [ -d "$c/resources/app/dsh/node_modules/@deepseek-ai" ] && { echo "$c"; return 0; }
  done
  return 1
}

INSTALL_ROOT="$(find_install "${1:-}")" || { echo "找不到安装目录，请手动传入"; exit 1; }
PKG="$INSTALL_ROOT/resources/app/dsh/node_modules/@deepseek-ai"

FILES=(
  "dsh-api-session-controller/lib/index.js"
  "dsh-api-session-controller/lib/typert.host.js"
  "dsh-api-session-controller/lib/typert.remote-client.js"
  "dsh-api-remotes/lib/client.js"
  "dsh-client-ui-workspace/lib/client.js"
)
restored=0
for f in "${FILES[@]}"; do
  latest=$(ls -t "$PKG/$f".orig-* 2>/dev/null | head -1 || true)
  if [ -n "$latest" ]; then
    cp "$latest" "$PKG/$f"
    echo "还原 $f"
    restored=1
  fi
done
[ "$restored" = 1 ] || echo "没有找到备份文件。"
echo "重启 DSH 后生效。"
