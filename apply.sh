#!/usr/bin/env bash
# dsh-session-delete-desktop — DSH 桌面版 0.3.0 (Windows) 会话删除补丁
# 用法（Git Bash 内）：bash apply.sh [DeepSeek Harness 安装目录]
set -euo pipefail

# 自动探测常见安装位置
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

INSTALL_ROOT="$(find_install "${1:-}")" || { echo "找不到 DeepSeek Harness 安装目录，请手动传入：bash apply.sh <安装目录>"; exit 1; }
PKG="$INSTALL_ROOT/resources/app/dsh/node_modules/@deepseek-ai"
HERE="$(cd "$(dirname "$0")" && pwd)"

FILES=(
  "dsh-api-session-controller/lib/index.js"
  "dsh-api-session-controller/lib/typert.host.js"
  "dsh-api-session-controller/lib/typert.remote-client.js"
  "dsh-api-remotes/lib/client.js"
  "dsh-client-ui-workspace/lib/client.js"
)

# 幂等：已打过则跳过
if grep -qs "sessionDeleteDirectory" "$PKG/dsh-api-session-controller/lib/index.js"; then
  echo "已打过补丁，跳过。"; exit 0
fi

# 1) 备份
TS=$(date +%Y%m%d-%H%M%S)
for f in "${FILES[@]}"; do
  src="$PKG/$f"
  [ -f "$src" ] || { echo "缺少目标文件 $src —— 版本不符？"; exit 1; }
  cp "$src" "$src.orig-$TS"
  echo "备份 $f"
done

# 2) 逐文件打补丁；任一失败则整体回滚
applied=()
rollback() {
  echo "!! 出错，回滚已修改文件"
  for f in "${applied[@]}"; do cp "$PKG/$f.orig-$TS" "$PKG/$f"; done
  exit 1
}
for f in "${FILES[@]}"; do
  pf="$HERE/patches/$f.patch"
  if patch -s --dry-run "$PKG/$f" < "$pf" >/dev/null 2>&1; then
    patch -s "$PKG/$f" < "$pf" || rollback
    applied+=("$f")
    echo "已打补丁 $f"
  else
    echo "!! 补丁不匹配 $f —— 文件版本不符或已被改动"
    rollback
  fi
done

# 3) 语法校验（node 可用时）
if command -v node >/dev/null 2>&1; then
  for f in dsh-api-session-controller/lib/index.js dsh-client-ui-workspace/lib/client.js; do
    node --check "$PKG/$f" 2>/dev/null || { echo "!! 语法校验失败 $f"; rollback; }
  done
  echo "语法校验通过"
fi

echo ""
echo "完成。完全退出 DSH 桌面版（托盘右键退出）再重新启动后生效。"
echo "还原：bash restore.sh"
