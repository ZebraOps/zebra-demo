#!/usr/bin/env bash
# 把本地仓库镜像到 GitHub（一次一个仓，或全部）。
#
# 为什么是「镜像」而不是「迁移」：
#   GitLab 仍是主仓（CI、Runner、内部访问都在那边），GitHub 是对外展示与备份。
#   所以这里只做「多推一个 remote」，不改 origin、不重写历史。
#
# 用法
#   export GITHUB_OWNER=chenwenming            # 用户名或组织名
#   export GITHUB_TOKEN=...                     # 或写进 ~/.github_token（不给 git 保存）
#   bash scripts/push-to-github.sh              # 全部推送
#   bash scripts/push-to-github.sh zebraalert   # 只推一个
#
# 可选
#   VISIBILITY=private|public   默认 public
#   BRANCHES="main feat/x"      默认推 main + 当前分支
#
# 安全：token 只拼进本次 push 的 URL，不写 .git/config，不落盘。
set -euo pipefail

PROXY="${PROXY:-http://127.0.0.1:7897}"      # 家宽直连 github 不通，走本地 Clash
PROXY_ARGS=(-c http.version=HTTP/1.1)
[ -n "$PROXY" ] && PROXY_ARGS+=(-c "http.https://github.com/.proxy=$PROXY")

TOKEN="${GITHUB_TOKEN:-}"
if [ -z "$TOKEN" ] && [ -f "$HOME/.github_token" ]; then
  TOKEN="$(tr -d ' \r\n' < "$HOME/.github_token")"
fi
OWNER="${GITHUB_OWNER:-}"
VISIBILITY="${VISIBILITY:-public}"

if [ -z "$TOKEN" ] || [ -z "$OWNER" ]; then
  echo "缺少 GITHUB_OWNER / GITHUB_TOKEN。" >&2
  echo "  export GITHUB_OWNER=<用户名或组织>" >&2
  echo "  export GITHUB_TOKEN=<token> 或 echo <token> > ~/.github_token" >&2
  exit 2
fi

# 仓库名 → 本地目录 → 一句话简介（GitHub 上的 About）
# 顺序就是 GitHub 页面上给人的阅读顺序：先平台、再告警调度、后前端与演示。
REPOS=(
  "zebra-agent|F:/code/ZebraAgent|AI 原生智能运维平台：37 个 MCP 工具、RBAC、审计与写后回查"
  "zebraalert|F:/code/zebraops/ZebraAlert|告警接入与响应：归一化、去重、抑制、路由、值班、事件聚合"
  "zebrajob|F:/code/zebraops/ZebraJob|薄调度内核：cron/interval、多步编排、审批与风险定档"
  "zebra-rbac|F:/code/zebraops/ZebraRBAC|统一权限服务：组织、角色、功能点、数据范围"
  "zebra-cicd|F:/code/zebraops/ZebraCICD|发布与变更治理：流水线、K8s 工作负载、审计"
  "zebra-rag|F:/code/zebraops/ZebraRAG|知识库与检索增强：文档入库、切片、混合检索"
  "zebra-gateway|F:/code/zebraops/ZebraGateway|统一网关：路由、鉴权注入、限流与审计"
  "zebra-admin|F:/code/zebraops/ZebraAdmin|运维控制台前端：黑白灰设计体系、RBAC 驱动菜单"
  "zebraweb|F:/code/zebraops/ZebraWeb|官网与系统文档"
  "zebraops|F:/code/zebraops/ZebraDemo|一键演示栈：12 容器、零 API key、与开发栈完全隔离"
)

api() { # api <method> <path> [body]
  local method="$1" path="$2" body="${3:-}"
  if [ -n "$body" ]; then
    curl -sS -X "$method" -x "$PROXY" \
      -H "Authorization: Bearer $TOKEN" \
      -H "Accept: application/vnd.github+json" \
      -H "Content-Type: application/json" \
      -d "$body" "https://api.github.com$path"
  else
    curl -sS -X "$method" -x "$PROXY" \
      -H "Authorization: Bearer $TOKEN" \
      -H "Accept: application/vnd.github+json" \
      "https://api.github.com$path"
  fi
}

ensure_repo() { # ensure_repo <name> <desc>
  local name="$1" desc="$2" out
  out="$(api GET "/repos/$OWNER/$name")"
  if echo "$out" | grep -q '"full_name"'; then
    echo "  已存在"
    return 0
  fi
  local body
  body=$(printf '{"name":"%s","description":"%s","private":%s,"has_issues":true,"has_wiki":false}' \
    "$name" "$desc" "$([ "$VISIBILITY" = "public" ] && echo false || echo true)")
  # 组织下建仓要换端点
  if api GET "/orgs/$OWNER" | grep -q '"login"'; then
    out="$(api POST "/orgs/$OWNER/repos" "$body")"
  else
    out="$(api POST "/user/repos" "$body")"
  fi
  if echo "$out" | grep -q '"full_name"'; then
    echo "  已创建（$VISIBILITY）"
  else
    echo "$out" | grep -q "Resource not accessible" && cat >&2 <<'HINT'
  创建失败：token 没有建仓权限。
    → github.com/settings/tokens 编辑该 token：
      Account permissions → Administration: Read and write
      Repository permissions → Contents: Read and write
      Repository access → All repositories（或至少选中这 10 个）
HINT
    echo "  创建失败：$(echo "$out" | head -3 | tr -d '\n')" >&2
    return 1
  fi
}

push_repo() { # push_repo <name> <dir> <desc>
  local name="$1" dir="$2" desc="$3"
  echo "==> $name  ($dir)"
  cd "$dir"
  git rev-parse --git-dir >/dev/null 2>&1 || { echo "  不是 git 仓库，跳过" >&2; return 1; }

  ensure_repo "$name" "$desc" || { echo "  跳过推送（仓还没建起来）" >&2; return 1; }

  local url="https://x-access-token:$TOKEN@github.com/$OWNER/$name.git"
  git remote get-url github >/dev/null 2>&1 && git remote remove github
  git remote add github "https://github.com/$OWNER/$name.git"
  echo "  remote github 指向 https://github.com/$OWNER/$name.git（token 不落盘）"

  # 分支：main 一定推，另外带上当前分支（ZebraAgent 在 feat 上）
  local branches
  branches="$(printf '%s\n' ${BRANCHES:-main $(git rev-parse --abbrev-ref HEAD | grep -v '^HEAD$' || true)} | awk '!seen[$0]++')"
  for b in $branches; do
    git rev-parse --verify "$b" >/dev/null 2>&1 || continue
    printf "  推送 %-22s " "$b"
    if git "${PROXY_ARGS[@]}" push -q "$url" "refs/heads/$b:refs/heads/$b" 2>/dev/null; then
      echo "ok ($(git rev-parse --short "$b"))"
    else
      echo "失败"
    fi
  done
  git "${PROXY_ARGS[@]}" push -q "$url" --tags 2>/dev/null && echo "  标签 ok" || true
}

main() {
  local only="${1:-}"
  local failed=0
  for row in "${REPOS[@]}"; do
    IFS='|' read -r name dir desc <<< "$row"
    if [ -n "$only" ] && [ "$only" != "$name" ]; then continue; fi
    push_repo "$name" "$dir" "$desc" || failed=$((failed + 1))
  done
  echo
  [ "$failed" -eq 0 ] && echo "全部完成 → https://github.com/$OWNER" || echo "有 $failed 个仓库失败，见上面输出"
  return "$failed"
}

main "$@"
