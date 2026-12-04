#!/usr/bin/env bash
# 一次性种子任务：等 CICD 把表 AutoMigrate 出来，再灌演示数据 / 网关路由 / agent 表结构。
# 设计原则：任何一步失败都让容器以非 0 退出（compose 里用 service_completed_successfully 兜住），
# 不要「告警后继续」——那会让后面的服务带着半套数据起来。
set -uo pipefail

PSQL="psql -v ON_ERROR_STOP=1 -q"

log() { echo "[seed] $*"; }

wait_table() {
  local db="$1" table="$2"
  for _ in $(seq 1 150); do
    if psql -d "$db" -tA -c "select to_regclass('public.$table')" 2>/dev/null | grep -qx "$table"; then
      log "表就绪：$db.$table"
      return 0
    fi
    sleep 2
  done
  log "等待超时：$db.$table 一直没出现"
  return 1
}

# 1) CICD 的表由 Go 进程 AutoMigrate 建立，等它出来
wait_table zebra_cicd applications || exit 1
wait_table zebra_cicd deploy_tasks || exit 1
# 2) 网关的表由 Go 进程 AutoMigrate 建立（gateway 在 seed 之后才启动，
#    但 AutoMigrate 也可能先跑；这里给一个短等待，超时不算失败——gateway 会自己建表，
#    只是路由要等它建成后才写不进去，所以这里必须成功）
wait_table zebra_gateway service_routes || exit 1

# 3) 演示数据
$PSQL -d zebra_cicd -f /seed/02-cicd-demo.sql || { log "02-cicd-demo.sql 失败"; exit 1; }
log "CICD 演示数据已写入"

$PSQL -d zebra_gateway -f /seed/03-gateway-routes.sql || { log "03-gateway-routes.sql 失败"; exit 1; }
log "网关路由已写入"

# 3.1) 告警中心演示数据：表由 demo-alert 启动时建，这里等它建出来再灌
#      （seed 的 depends_on 只保证 alert 容器起来了，不保证表已就绪）
wait_table zebra_alert alerts || exit 1
$PSQL -d zebra_alert -f /seed/06-alert-demo.sql || { log "06-alert-demo.sql 失败"; exit 1; }
log "告警演示数据已写入"

# 4) agent 控制面 / 小马 需要的表结构（来自 ZebraAgent/db，只读挂载）
#    顺序有依赖：assistant_schema 要先于 approval_session / memory 之类。
for f in assistant_schema.sql assistant_cost.sql settings_schema.sql audit_schema.sql \
         approval_schema.sql approval_session.sql incident_schema.sql incident_search_index.sql \
         memory.sql memory_soft_delete.sql capability_schema.sql capability_zh.sql \
         skill_body.sql skill_history.sql skill_use.sql mcp_server.sql mcp_server_write.sql \
         rollback_cols.sql rollback_status.sql write_atomic.sql; do
  if [ -f "/zebra-db/$f" ]; then
    # 增量脚本允许部分失败（有的是针对历史库的 ALTER），但必须把错误打出来，不静默吞
    if ! psql -q -v ON_ERROR_STOP=1 -d zebra_cicd -f "/zebra-db/$f" >/dev/null 2>/tmp/err.txt; then
      log "注意：$f 有语句未执行成功（多为历史库增量脚本）: $(tr '\n' ' ' < /tmp/err.txt | cut -c1-300)"
    fi
  fi
done

# 5) 默认模型（桩）
$PSQL -d zebra_cicd -f /seed/04-agent-model.sql || { log "04-agent-model.sql 失败"; exit 1; }
log "默认模型已指向桩服务 http://stub:5199/v1"

# 5.1) schema 补丁（开发库里直接 ALTER 过、没有迁移文件的列）
$PSQL -d zebra_cicd -f /seed/05-schema-patches.sql || { log "05-schema-patches.sql 失败"; exit 1; }
log "schema 补丁已应用"

# 6) 结果自检：关键表必须有行，否则直接失败（不让半套数据进演示）
check_count() {
  local db="$1" sql="$2" want="$3" label="$4"
  local got
  got=$(psql -d "$db" -tA -c "$sql" 2>/dev/null | tr -d ' ')
  if [ "${got:-0}" -lt "$want" ]; then
    log "自检失败：$label 只有 ${got:-0} 行（期望 >= $want）"
    return 1
  fi
  log "自检通过：$label = ${got}"
}

check_count zebra_cicd "select count(*) from environments" 3 "environments" || exit 1
check_count zebra_cicd "select count(*) from applications" 3 "applications" || exit 1
check_count zebra_cicd "select count(*) from agent_model where enabled" 1 "agent_model(enabled)" || exit 1
check_count zebra_gateway "select count(*) from service_routes where enabled" 5 "service_routes" || exit 1
check_count zebra_alert "select count(*) from alerts where dedupe_key like 'demo:%'" 10 "alerts(demo)" || exit 1
check_count zebra_alert "select count(*) from alert_incidents where incident_key like 'demo:%'" 2 "incidents(demo)" || exit 1

log "种子任务完成"
