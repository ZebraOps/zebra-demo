#!/usr/bin/env bash
# 演示栈验收脚本：逐条跑验收标准，任一失败就以非 0 退出。
# 用法：bash deploy/demo/verify.sh [admin口令]
set -uo pipefail

PASS="${1:-demo-admin-2026}"
GW=http://127.0.0.1:5121
fail=0

code() { curl -s --noproxy '*' -o /dev/null -w '%{http_code}' --max-time 10 "$1"; }

echo "== 1) 各服务 /health =="
for p in 5121 5122 5123 5124 5125 5126; do
  c=$(code "http://127.0.0.1:$p/health")
  printf '   %s/health -> %s\n' "$p" "$c"
  [ "$c" = "200" ] || fail=1
done

echo "== 2) 网关鉴权（无 token 应 401） =="
noauth=$(code "$GW/cicd/api/applications")
echo "   /cicd/api/applications 不带 token -> $noauth（期望 401）"
[ "$noauth" = "401" ] || fail=1

echo "== 3) 登录拿 token =="
LOGIN=$(curl -s --noproxy '*' --max-time 15 -H 'Content-Type: application/json' \
  -d "{\"username\":\"admin\",\"password\":\"$PASS\"}" "$GW/rbac/login/access-token")
TOKEN=$(printf '%s' "$LOGIN" | python -c "import sys,json;d=json.load(sys.stdin);print((d.get('data') or {}).get('token',''))" 2>/dev/null)
if [ -z "$TOKEN" ]; then
  echo "   失败：$LOGIN" | head -c 500; echo; fail=1
else
  echo "   token 长度 = ${#TOKEN}"
fi

echo "== 4) /rbac/authorization（期望 permissions.all=true） =="
AUTH=$(curl -s --noproxy '*' --max-time 15 -H "Authorization: Bearer $TOKEN" "$GW/rbac/authorization")
ALL=$(printf '%s' "$AUTH" | python -c "import sys,json;d=json.load(sys.stdin);print((d.get('data') or {}).get('permissions',{}).get('all'))" 2>/dev/null)
echo "   permissions.all = $ALL"
[ "$ALL" = "True" ] || fail=1

echo "== 5) /cicd/api/applications =="
APPS_CODE=$(curl -s --noproxy '*' -o /dev/null -w '%{http_code}' --max-time 15 \
  -H "Authorization: Bearer $TOKEN" "$GW/cicd/api/applications")
echo "   HTTP $APPS_CODE"
curl -s --noproxy '*' --max-time 15 -H "Authorization: Bearer $TOKEN" "$GW/cicd/api/applications" | head -c 300; echo
[ "$APPS_CODE" = "200" ] || fail=1

echo "== 6) 小马应答一次 =="
# 用 Python 发请求：git-bash 会把命令行里的中文按本地代码页编码，
# curl -d '{"message":"中文"}' 得到的不是 UTF-8，服务端会报 "error parsing the body"。
CHAT_OUT=$(TOKEN="$TOKEN" python - <<'PY'
import json, os, urllib.request

req = urllib.request.Request(
    "http://127.0.0.1:5126/assistant/chat",
    data=json.dumps({"message": "hello, who are you?"}).encode("utf-8"),
    headers={"Content-Type": "application/json",
             "Authorization": "Bearer " + os.environ["TOKEN"]},
)
with urllib.request.urlopen(req, timeout=90) as resp:
    print(resp.read().decode("utf-8"))
PY
)
printf '%s' "$CHAT_OUT" | grep -q 'event: answer' && echo "   收到 answer 事件" || { echo "   未收到 answer 事件：$(printf '%s' "$CHAT_OUT" | head -c 400)"; fail=1; }
printf '%s' "$CHAT_OUT" | grep -A1 'event: answer' | tail -1 | head -c 300; echo

echo "== 7) 前端 =="
echo "   http://127.0.0.1:8080/login -> $(code http://127.0.0.1:8080/login)"

echo
if [ "$fail" -ne 0 ]; then echo "验收失败"; exit 1; fi
echo "验收全部通过"
