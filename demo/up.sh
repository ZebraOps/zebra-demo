#!/usr/bin/env bash
# 一条命令起演示栈（推荐入口）。
#
# 为什么入口是脚本而不是纯 `docker compose up --build`：
# 1) 本机 compose 的 build 在收尾阶段会间歇性报
#      invalid output path: GetFileAttributesEx F:\f\code\...\.hermes-tmp.XXXX
#    （镜像其实已打好，但退出码 1、容器不重建）；
# 2) 源码在别的仓库里，用 named context（docker build --build-context）比相对路径稳；
# 3) 自动兼容本机 PascalCase 目录名（ZebraGateway 等）与 GitHub 克隆的 kebab-case（zebra-gateway 等）。
#
# 用法：
#   bash demo/up.sh             # 构建 + 起
#   bash demo/up.sh --no-build  # 只起（镜像已存在）
#
# 目录约定（可用环境变量覆盖）：
#   ZEBRA_SRC_ROOT   服务仓库所在父目录，默认 = 本仓库的父目录
#   ZEBRA_AGENT_ROOT ZebraAgent 仓库，默认自动探测同级 zebra-agent / ZebraAgent 或上一级 ZebraAgent
set -euo pipefail

# docker 是原生 Windows 程序，必须给它 Windows 风格路径（F:/... 而不是 /f/...）
pwdw() { (cd "$1" && pwd -W 2>/dev/null) || printf '%s' "$1"; }

HERE="$(pwdw "$(dirname "$0")")"
ROOT="$(pwdw "$HERE/..")"
SRC_ROOT="${ZEBRA_SRC_ROOT:-$(pwdw "$ROOT/..")}"

pick_dir() {  # 在多个候选目录中选第一个存在的（兼容 GitHub kebab-case 与本地 PascalCase）
  local cand
  for cand in "$@"; do
    if [ -d "$cand" ]; then
      pwdw "$cand"
      return 0
    fi
  done
  echo "找不到目录（已尝试：$*）；请用 ZEBRA_SRC_ROOT / ZEBRA_AGENT_ROOT 指定" >&2
  exit 1
}

GW_DIR="$(pick_dir    "$SRC_ROOT/ZebraGateway" "$SRC_ROOT/zebra-gateway")"
CICD_DIR="$(pick_dir  "$SRC_ROOT/ZebraCICD"    "$SRC_ROOT/zebra-cicd")"
RBAC_DIR="$(pick_dir  "$SRC_ROOT/ZebraRBAC"    "$SRC_ROOT/zebra-rbac")"
RAG_DIR="$(pick_dir   "$SRC_ROOT/ZebraRAG"     "$SRC_ROOT/zebra-rag")"
ALERT_DIR="$(pick_dir "$SRC_ROOT/ZebraAlert"   "$SRC_ROOT/zebra-alert")"
JOB_DIR="$(pick_dir   "$SRC_ROOT/ZebraJob"     "$SRC_ROOT/zebra-job")"

if [ -n "${ZEBRA_AGENT_ROOT:-}" ]; then
  AGENT_ROOT="$(pick_dir "$ZEBRA_AGENT_ROOT")"
else
  PARENT_OF_SRC="$(pwdw "$SRC_ROOT/..")"
  AGENT_ROOT="$(pick_dir "$SRC_ROOT/zebra-agent" "$SRC_ROOT/ZebraAgent" "$PARENT_OF_SRC/ZebraAgent" "$PARENT_OF_SRC/zebra-agent")"
fi
export ZEBRA_SRC_ROOT="$SRC_ROOT"
export ZEBRA_AGENT_ROOT="$AGENT_ROOT"

COMPOSE=(docker compose -p zebrademo -f "$HERE/docker-compose.demo.yml")

build() {  # image dockerfile src_context [额外 build args...]
  local image="$1" df="$2" src="$3"; shift 3
  echo "[up] build $image"
  docker build -q -f "$HERE/$df" -t "$image" --build-context "src=$src" "$@" "$HERE"
}

if [ "${1:-}" != "--no-build" ]; then
  echo "[up] 源码根：$SRC_ROOT ｜ ZebraAgent：$AGENT_ROOT"
  build demo-gateway:local Dockerfile.gateway "$GW_DIR" \
        --build-arg GO_IMAGE=docker.m.daocloud.io/library/golang:1.25
  build demo-cicd:local    Dockerfile.cicd    "$CICD_DIR"
  build demo-rbac:local    Dockerfile.python  "$RBAC_DIR" \
        --build-arg REQ_FILE=requirements.local.txt --build-arg EXTRA_PKGS=httpx==0.28.1
  build demo-rag:local     Dockerfile.python  "$RAG_DIR"
  build demo-alert:local   Dockerfile.python  "$ALERT_DIR"
  build demo-job:local     Dockerfile.python  "$JOB_DIR"
  build demo-agent:local   Dockerfile.agent   "$AGENT_ROOT"
  build demo-stub:local    Dockerfile.stub    "$AGENT_ROOT"
  echo "[up] build demo-slow:local"
  docker build -q -f "$HERE/Dockerfile.slow" -t demo-slow:local "$HERE"
  echo "[up] build demo-web:local"
  docker build -q -f "$HERE/web/Dockerfile" -t demo-web:local "$HERE/web"
fi

"${COMPOSE[@]}" up -d --no-build
echo
"${COMPOSE[@]}" ps --format 'table {{.Name}}\t{{.Status}}'
echo
echo "验收：bash demo/verify.sh ｜ 入口：http://127.0.0.1:8080 （admin / demo-admin-2026）"
