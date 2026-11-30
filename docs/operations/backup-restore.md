# 备份与恢复

ZebraOps 的数据都在 PostgreSQL 集群（按服务分库）+ 各服务配置/密钥里。RAG 的原始文档若开启了文件存储也需单独备份。

## 1. 要备份什么

| 对象 | 内容 | 是否关键 |
|---|---|---|
| PostgreSQL 各库 | 见下表 | ✅ 最核心 |
| 配置 | `platform_config`（在库里）+ 各服务 `configs.yaml` / 环境变量 | ✅ |
| 密钥 | `SECRET_KEY`(JWT)、`ZEBRA_FIELD_KEY`(CICD 字段加密)、模型/外部系统凭据 | ✅ 必须与数据一并保留 |
| RAG 文档源 | 若上传的原始文件落盘/对象存储 | 视部署 |
| 前端产物 | `dist`（可由源码重建，非必须） | 否 |

### 数据库

| 库 | 内容 |
|---|---|
| `zebra_rbac` | 用户、组、角色、菜单、权限点、组织、岗位 |
| `zebra_gateway` | 动态路由、白名单、访问日志 |
| `zebra_cicd` | 仓库/应用/环境/模板/部署记录/K8s 集群/机器（凭据字段为密文） |
| `zebra_rag` | 集合、文档、切片、embedding（pgvector） |
| `zebra_alert` | 告警、事件、探测、预案、映射、值班 |
| `zebra_job` | 任务、执行记录、审批 |
| agent 控制面 | trace / tool_call / approval / incident / settings 等（按实际库） |

## 2. 备份

```bash
# 逐库逻辑备份（建议 -Fc 自定义格式，便于并行/选择性恢复）
BK=/backup/$(date +%Y%m%d-%H%M)
mkdir -p "$BK"
for db in zebra_rbac zebra_gateway zebra_cicd zebra_rag zebra_alert zebra_job; do
  pg_dump -h 127.0.0.1 -p 15432 -U zebra -Fc -d "$db" -f "$BK/$db.dump"
done
# 全局对象（角色等，如需）
pg_dumpall -h 127.0.0.1 -p 15432 -U zebra -g -f "$BK/globals.sql"
```

密钥与配置单独存（不要和数据混在同一个暴露面）：

- `SECRET_KEY`、`ZEBRA_FIELD_KEY`、模型/外部凭据 → 存密钥管理（Vault / KMS / 加密归档）。
- 各服务 `configs.yaml` 与部署用 `.env` → 加密后归档。

**频率建议**：核心库每日全量 + 关键库（rbac/cicd）更高频 WAL 归档；大表（访问日志、审计）按保留策略归档后清理（见各服务留存说明）。

## 3. 恢复

```text
1) 准备 PostgreSQL（同大版本），创建空库并建扩展（vector / pg_trgm）
2) 按依赖顺序恢复库（不分顺序也可，因库间无外键；建议先 rbac）
   pg_restore -h 127.0.0.1 -p 15432 -U zebra -d zebra_rbac --clean --if-exists "$BK/zebra_rbac.dump"
3) 还原密钥：SECRET_KEY / ZEBRA_FIELD_KEY 必须与备份时一致，否则 JWT 全失效、CICD 已存凭据解不开
4) 还原配置（configs.yaml / platform_config 已随库恢复）
5) 起服务 → /health → 登录验收
```

**关键点**：
- `ZEBRA_FIELD_KEY` 必须与备份时一致，否则 CICD 里加密的凭据（Git/K8s/SSH/Harbor）无法解密。
- `SECRET_KEY` 变了会让所有已签发 JWT 失效（需重新登录），并可能影响 RAG 验签。

## 4. 灾备与演练

- 异地/异机保留备份副本；至少一份离线。
- **定期演练恢复**（每季度），确认备份可还原、密钥匹配、服务能起来——没演练过的备份不算数。
- 记录 RPO/RTO 目标（见 `deploy.md` 生产部署与后续 SLO 文档）。

## 5. 恢复后检查

- [ ] 各库能连、表齐全、关键数据条数正常
- [ ] 能用管理员登录（`SECRET_KEY` 一致）
- [ ] CICD 能读取已加密凭据（`ZEBRA_FIELD_KEY` 一致）
- [ ] 网关路由/白名单在、访问日志恢复
- [ ] RAG 检索正常（embedding 维度与模型一致）
