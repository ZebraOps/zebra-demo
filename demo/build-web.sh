#!/usr/bin/env bash
# 重新生成演示前端产物（deploy/demo/web/dist）。
#
# 为什么要单独一步：ZebraAdmin 的 node_modules 有几百 MB，直接当 docker build
# 的上下文会把构建拖到不可接受；所以镜像里放的是「已经构建好的 dist」。
# 改了前端代码就跑一次这个脚本，再 docker compose ... build web。
#
# 关键点：必须以「同源」方式构建（VITE_API_BASE=/），否则 axios 会把请求打到
# 构建期的绝对地址（历史上外网打开页面登录转圈就是这个原因）。
set -euo pipefail

ADMIN_DIR="${ADMIN_DIR:-F:/code/zebraops/ZebraAdmin}"
OUT_DIR="$(cd "$(dirname "$0")" && pwd)/web/dist"

cd "$ADMIN_DIR"
echo "[build-web] 在 $ADMIN_DIR 构建（同源模式）→ $OUT_DIR"
VITE_API_BASE=/ npx vite build --outDir "$OUT_DIR" --emptyOutDir

echo "[build-web] 完成：$(du -sh "$OUT_DIR" | cut -f1)"
