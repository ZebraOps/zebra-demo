#!/usr/bin/env bash
# 演示栈验收脚本：逐条跑验收标准，任一失败就以非 0 退出。
# 用法：bash demo/verify.sh [admin口令]
#
# 三条设计原则（上一版在这三处都踩过）：
#   1. **只在最后判断退出码** —— 上一版在第 7 段就 exit，后面追加的告警/调度检查从来没生效。
#   2. 每个写操作都要能回收（建任务/节假日就删），重复跑不堆垃圾。
#   3. 能「量」的不「看」：并发组比 duration_ms，不只是看接口 200。
set -uo pipefail

PASS="${1:-demo-admin-2026}"
GW=http://127.0.0.1:5121
fail=0
ok()   { printf '   [OK] %s\n' "$1"; }
bad()  { printf '   [FAIL] %s\n' "$1"; fail=1; }
code() { curl -s --noproxy '*' -o /dev/null -w '%{http_code}' --max-time 10 "$1"; }
jget() { python -c "import sys,json;d=json.load(sys.stdin);print(eval('d'+sys.argv[1]))" "$1" 2>/dev/null; }

echo "== 1) 各服务 /health =="
for p in 5121 5122 5123 5124 5125 5126 5127 5128; do
  if [ "$p" = "5128" ]; then path=/job/health; else path=/health; fi
  c=$(code "http://127.0.0.1:$p$path")
  printf '   %s%s -> %s\n' "$p" "$path" "$c"
  [ "$c" = "200" ] || fail=1
done
SLOW=$(docker exec demo-job python -c "import urllib.request;print(urllib.request.urlopen('http://slow:5133/hook', timeout=5).status)" 2>/dev/null)
printf '   slow(内部 5133) -> %s\n' "${SLOW:-FAIL}"
[ "$SLOW" = "200" ] || fail=1

echo "== 2) 网关鉴权（无 token 应 401） =="
noauth=$(code "$GW/cicd/api/applications")
printf '   /cicd/api/applications 不带 token -> %s（期望 401）\n' "$noauth"
[ "$noauth" = "401" ] || fail=1

echo "== 3) 登录拿 token =="
LOGIN=$(curl -s --noproxy '*' --max-time 15 -H 'Content-Type: application/json' \
  -d "{\"username\":\"admin\",\"password\":\"$PASS\"}" "$GW/rbac/login/access-token")
TOKEN=$(printf '%s' "$LOGIN" | jget "['data']['token']")
if [ -z "$TOKEN" ]; then
  bad "登录失败：${LOGIN:0:300}"
else
  ok "token 长度 ${#TOKEN}"
fi
AUTH_H="Authorization: Bearer $TOKEN"

echo "== 4) /rbac/authorization =="
ALL=$(curl -s --noproxy '*' --max-time 15 -H "$AUTH_H" "$GW/rbac/authorization" | jget "['data']['permissions']['all']")
printf '   permissions.all = %s\n' "$ALL"
[ "$ALL" = "True" ] || fail=1

echo "== 5) /cicd/api/applications =="
APPS_CODE=$(curl -s --noproxy '*' -o /dev/null -w '%{http_code}' --max-time 15 -H "$AUTH_H" "$GW/cicd/api/applications")
printf '   HTTP %s\n' "$APPS_CODE"
[ "$APPS_CODE" = "200" ] || fail=1

echo "== 6) 小马应答一次 =="
# 用 Python 发请求：git-bash 会把命令行里的中文按本地代码页编码，
# curl -d '{"message":"中文"}' 得到的不是 UTF-8，服务端会报 "error parsing the body"。
CHAT_OUT=$(TOKEN="$TOKEN" python - <<'PY'
import json, os, urllib.request
req = urllib.request.Request(
    "http://127.0.0.1:5126/assistant/chat",
    data=json.dumps({"message": "hello, who are you?"}).encode("utf-8"),
    headers={"Content-Type": "application/json", "Authorization": "Bearer " + os.environ["TOKEN"]},
)
with urllib.request.urlopen(req, timeout=90) as resp:
    print(resp.read().decode("utf-8"))
PY
)
printf '%s' "$CHAT_OUT" | grep -q 'event: answer' && ok "收到 answer 事件" || bad "未收到 answer 事件"

echo "== 7) 前端 =="
FE=$(code http://127.0.0.1:8080/login)
printf '   http://127.0.0.1:8080/login -> %s\n' "$FE"
[ "$FE" = "200" ] || fail=1

echo "== 8) 告警链路（接入 → 归一 → 查询） =="
ING=$(curl -s --noproxy '*' --max-time 15 -H 'Content-Type: application/json' -H "$AUTH_H" \
  -d '{"name":"DemoStackSmoke","severity":"P1","service":"pg","environment":"prod","status":"firing","summary":"demo smoke check"}' \
  "$GW/alert/api/ingest/generic")
AID=$(printf '%s' "$ING" | jget "['results'][0]['id']")
printf '   接入告警 -> id=%s\n' "${AID:-失败}"
[ -n "$AID" ] || bad "接入告警失败：${ING:0:300}"
if [ -n "$AID" ]; then
  DET=$(curl -s --noproxy '*' --max-time 10 -H "$AUTH_H" "$GW/alert/api/alerts/$AID")
  SEV=$(printf '%s' "$DET" | jget "['severity']")
  printf '   级别=%s\n' "${SEV:-?}"
  [ "$SEV" = "P1" ] || fail=1
fi

echo "== 9) 接入向导：从样例推断 + 试跑（都不落库） =="
# 这步必须走 python：把 mapping JSON 拼进 curl -d 时，引号和空格会让服务端报
# "There was an error parsing the body"，看着像功能坏了，其实是 shell 转义。
WIZ=$(TOKEN="$TOKEN" python - <<'PY'
import json, os, urllib.request
base, tok = "http://127.0.0.1:5121", os.environ["TOKEN"]
def post(path, body):
    req = urllib.request.Request(base + path, data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json",
                                          "Authorization": "Bearer " + tok})
    return json.loads(urllib.request.urlopen(req, timeout=20).read())
sample = {"status": "firing", "alerts": [
    {"status": "firing", "labels": {"alertname": "HighErrorRate", "severity": "critical",
                                    "service": "pg", "env": "prod", "instance": "10.0.0.1:9100"},
     "annotations": {"summary": "err 12%"}},
    {"labels": {"alertname": "DiskFull", "severity": "warning", "service": "pg", "env": "prod"},
     "annotations": {"summary": "disk"}},
]}
inf = post("/alert/api/mappings/infer", {"source_kind": "alertmanager", "sample": sample})
prev = post("/alert/api/mappings/preview", {"mapping": inf["draft"], "sample": sample})
print("NAME=" + str(inf["draft"]["fields"].get("name")))
print("SEV=" + str(inf["draft"]["severity_map"].get("critical")))
print("COUNT=" + str(prev.get("count")))
print("WARN=" + str(len(inf.get("warnings") or [])))
PY
)
WNAME=$(printf '%s\n' "$WIZ" | grep '^NAME=' | cut -d= -f2-)
WSEV=$(printf '%s\n' "$WIZ" | grep '^SEV=' | cut -d= -f2-)
WCOUNT=$(printf '%s\n' "$WIZ" | grep '^COUNT=' | cut -d= -f2-)
[ "$WNAME" = "labels.alertname" ] && ok "推断 name -> $WNAME" || bad "推断失败：${WIZ:0:300}"
[ "$WSEV" = "P0" ] && ok "推断级别 critical -> P0" || bad "级别推断失败：${WSEV:-无}"
printf '   试跑生成 %s 条（期望 2）\n' "${WCOUNT:-?}"
[ "$WCOUNT" = "2" ] || fail=1

echo "== 10) 噪声 → 静默草案（会命中多少条） =="
curl -s --noproxy '*' --max-time 15 -H 'Content-Type: application/json' -H "$AUTH_H" \
  -d '{"alerts":[{"name":"DemoNoise","severity":"warning","service":"demo-noise","environment":"dev","status":"firing","labels":{"alertname":"DemoNoise","service":"demo-noise"}}]}' \
  "$GW/alert/api/ingest/generic" >/dev/null
DRAFT2=$(curl -s --noproxy '*' --max-time 15 -H 'Content-Type: application/json' -H "$AUTH_H" \
  -d '{"service":"demo-noise","name":"DemoNoise","hours":24,"scope":"alert"}' "$GW/alert/api/noise/silence-draft")
MATCHED=$(printf '%s' "$DRAFT2" | jget "['matched']")
printf '   静默草案命中 %s 条\n' "${MATCHED:-?}"
if [ "${MATCHED:-0}" -ge 1 ] 2>/dev/null; then ok "按 labels 能算出命中数"; else
  bad "草案没命中：$(printf '%s' "$DRAFT2" | jget "['note']")"
fi

echo "== 11) 节假日批量导入（写 3 天再删掉） =="
BATCH=$(curl -s --noproxy '*' --max-time 15 -H 'Content-Type: application/json' -H "$AUTH_H" \
  -d '{"items":[{"day":"2027-05-01","name":"verify","kind":"holiday"},{"day":"2027-05-02","name":"verify","kind":"holiday"},{"day":"2027-05-03","name":"verify","kind":"holiday"}],"overwrite":true}' \
  "$GW/alert/api/oncall/holidays/batch")
WRITTEN=$(printf '%s' "$BATCH" | jget "['written']")
printf '   写入 %s 天\n' "${WRITTEN:-?}"
[ "$WRITTEN" = "3" ] || fail=1
for d in 2027-05-01 2027-05-02 2027-05-03; do
  curl -s --noproxy '*' -o /dev/null -X DELETE -H "$AUTH_H" "$GW/alert/api/oncall/holidays/$d"
done

echo "== 12) 编排：并发组真的更快 =="
mk_job() {
  local g="$2" steps=""
  for i in 1 2 3; do
    [ -n "$steps" ] && steps="$steps,"
    if [ -n "$g" ]; then
      steps="$steps{\"name\":\"s$i\",\"target\":\"http://slow:5133/hook\",\"method\":\"GET\",\"group\":\"$g\"}"
    else
      steps="$steps{\"name\":\"s$i\",\"target\":\"http://slow:5133/hook\",\"method\":\"GET\"}"
    fi
  done
  curl -s --noproxy '*' --max-time 20 -H 'Content-Type: application/json' -H "$AUTH_H" \
    -d "{\"name\":\"$1\",\"kind\":\"interval\",\"interval_s\":86400,\"target_type\":\"http\",\"steps\":[$steps],\"timeout_s\":30,\"notify_alert\":false}" \
    "$GW/job/api/jobs"
}
SID=$(mk_job verify-serial "" | jget "['id']")
PID=$(mk_job verify-parallel fanout | jget "['id']")
printf '   建任务 serial=%s parallel=%s\n' "${SID:-失败}" "${PID:-失败}"
[ -n "$SID" ] && [ -n "$PID" ] || bad "建任务失败"

BADG=$(curl -s --noproxy '*' -o /dev/null -w '%{http_code}' --max-time 15 -H 'Content-Type: application/json' -H "$AUTH_H" \
  -d '{"name":"verify-bad-group","kind":"interval","interval_s":86400,"target_type":"http","steps":[{"name":"a","target":"http://slow:5133/hook","group":"g"},{"name":"b","target":"http://slow:5133/hook"},{"name":"c","target":"http://slow:5133/hook","group":"g"}]}' \
  "$GW/job/api/jobs")
printf '   非连续并发组 -> HTTP %s（期望 400）\n' "$BADG"
[ "$BADG" = "400" ] || fail=1

if [ -n "$SID" ] && [ -n "$PID" ]; then
  SD=$(curl -s --noproxy '*' --max-time 60 -X POST -H "$AUTH_H" "$GW/job/api/jobs/by-name/verify-serial/run" | jget "['duration_ms']")
  PD=$(curl -s --noproxy '*' --max-time 60 -X POST -H "$AUTH_H" "$GW/job/api/jobs/by-name/verify-parallel/run" | jget "['duration_ms']")
  printf '   串行 %sms / 并发 %sms\n' "${SD:-?}" "${PD:-?}"
  if [ -n "${SD:-}" ] && [ -n "${PD:-}" ]; then
    [ "$SD" -ge 2500 ] || bad "串行耗时异常（$SD ms，3 步各 1s 应 >= 2500）"
    [ "$PD" -le 1800 ] || bad "并发没生效（$PD ms）"
  fi

  GRP=$(curl -s --noproxy '*' --max-time 15 -H "$AUTH_H" "$GW/job/api/runs?limit=20" | python -c "
import sys,json
items=json.load(sys.stdin).get('items') or []
for it in items:
    if it.get('job_name')=='verify-parallel':
        steps=(it.get('detail') or {}).get('steps') or []
        print(steps[0].get('group') if steps else '-')
        break
" 2>/dev/null)
  printf '   执行记录里的并发组标记 = %s\n' "${GRP:-无}"
  [ "$GRP" = "fanout" ] || fail=1

  curl -s --noproxy '*' -o /dev/null -X DELETE -H "$AUTH_H" "$GW/job/api/jobs/$SID"
  curl -s --noproxy '*' -o /dev/null -X DELETE -H "$AUTH_H" "$GW/job/api/jobs/$PID"
fi

echo "== 13) 调度器与审批队列 =="
jlen() { python -c "import sys,json;print(len(json.load(sys.stdin).get('items') or []))" 2>/dev/null; }
JN=$(curl -s --noproxy '*' --max-time 10 -H "$AUTH_H" "$GW/job/api/jobs" | jlen)
PN=$(curl -s --noproxy '*' --max-time 10 -H "$AUTH_H" "$GW/job/api/approvals?status=pending" | jlen)
printf '   任务数=%s 待审批=%s\n' "${JN:-?}" "${PN:-?}"

echo
if [ "$fail" -ne 0 ]; then echo "验收失败"; exit 1; fi
echo "验收全部通过"
