#!/usr/bin/env bash
# 一条命令起演示栈（推荐入口）。
#
# 为什么入口是脚本而不是纯 `docker compose up --build`：
# 1) 本机 compose 的 build 在收尾阶段会间歇性报
#      invalid output path: GetFileAttributesEx F:\f\code\...\.hermes-tmp.XXXX
#    （镜像其实已打好，但退出码 1、容器不重建）；
# 2) 源码在别的仓库里，用 named context（docker build --build-context）比相对路径稳。
#
# 用法：
#   bash demo/up.sh             # 构建 + 起
#   bash demo/up.sh --no-build  # 只起（镜像已存在）
#
# 目录约定（可用环境变量覆盖）：
#   ZEBRA_SRC_ROOT   五个服务仓库所在目录，默认 = ZebraDemo 的父目录
#   ZEBRA_AGENT_ROOT ZebraAgent 仓库，默认 = 上面那个目录的兄弟目录下的 ZebraAgent
set -euo pipefail

# docker 是原生 Windows 程序，必须给它 Windows 风格路径（F:/... 而不是 /f/...）
pwdw() { (cd "$1" && pwd -W 2>/dev/null) || printf '%s' "$1"; }

HERE="$(pwdw "$(dirname "$0")")"
ROOT="$(pwdw "$HERE/..")"
SRC_ROOT="${ZEBRA_SRC_ROOT:-$(pwdw "$ROOT/..")}"
AGENT_ROOT="${ZEBRA_AGENT_ROOT:-$(pwdw "$SRC_ROOT/..")/ZebraAgent}"

COMPOSE=(docker compose -p zebrademo -f "$HERE/docker-compose.demo.yml")

need_dir() { [ -d "$1" ] || { echo "找不到目录：$1（用 ZEBRA_SRC_ROOT / ZEBRA_AGENT_ROOT 指定）" >&2; exit 1; }; }
for d in ZebraGateway ZebraCICD ZebraRBAC ZebraRAG; do need_dir "$SRC_ROOT/$d"; done
need_dir "$AGENT_ROOT"

build() {  # image dockerfile src_context [额外 build args...]
  local image="$1" df="$2" src="$3"; shift 3
  echo "[up] build $image"
  docker build -q -f "$HERE/$df" -t "$image" --build-context "src=$src" "$@" "$HERE"
}

if [ "${1:-}" != "--no-build" ]; then
  echo "[up] 源码根：$SRC_ROOT ｜ ZebraAgent：$AGENT_ROOT"
  build demo-gateway:local Dockerfile.gateway "$SRC_ROOT/ZebraGateway" \
        --build-arg GO_IMAGE=docker.m.daocloud.io/library/golang:1.25
  build demo-cicd:local    Dockerfile.cicd    "$SRC_ROOT/ZebraCICD"
  build demo-rbac:local    Dockerfile.python  "$SRC_ROOT/ZebraRBAC" \
        --build-arg REQ_FILE=requirements.local.txt --build-arg EXTRA_PKGS=httpx==0.28.1
  build demo-rag:local     Dockerfile.python  "$SRC_ROOT/ZebraRAG"
  build demo-agent:local   Dockerfile.agent   "$AGENT_ROOT"
  build demo-stub:local    Dockerfile.stub    "$AGENT_ROOT"
  docker build -q -f "$HERE/web/Dockerfile" -t demo-web:local "$HERE/web"
fi

"${COMPOSE[@]}" up -d --no-build
echo
"${COMPOSE[@]}" ps --format 'table {{.Name}}\t{{.Status}}'
echo
echo "验收：bash demo/verify.sh ｜ 入口：http://127.0.0.1:8080 （admin / demo-admin-2026）"
