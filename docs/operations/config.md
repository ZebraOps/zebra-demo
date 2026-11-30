# 配置参考

配置分两层：

- **L0 启动参数**：各服务 `config/configs.yaml` 或环境变量，**改了要重启**。密钥、端口、数据库 DSN、外部系统凭据在这层。
- **L1 平台开关**：`platform_config` 表，页面 `/settings` 或接口改，**30 秒热生效**，不用重启（标注"需重启"的除外）。

## 1. 统一约定

- 环境变量注入通常带服务前缀（如网关 `ZEBRA_GW_APP_*`、CICD `ZEBRA_APP_*`、Job `ZEBRA_JOB_*`、Alert `ZEBRA_ALERT_*`）。
- 敏感项一律只写不读（接口返回掩码/空串）。
- 可选 Nacos：配置了 Nacos 后，服务启动时从 Nacos 拉取数据库连接、Token 等覆盖本地 `configs.yaml`。

## 2. ZebraRBAC

| 变量 | 说明 |
|---|---|
| `SECRET_KEY` | JWT 签名密钥（RBAC 是签发方，全平台验签方需一致） |
| `ZEBRA_APP_DATABASEURL` | PostgreSQL（`zebra_rbac`） |
| `ZEBRA_INTERNAL_TOKEN` | 读平台配置（`/internal/settings/effective`）的内部令牌 |
| `NACOS_*` | 可选配置中心 / 注册 |

## 3. ZebraGateway（前缀 `ZEBRA_GW_APP_`）

| 变量 | 默认 | 说明 |
|---|---|---|
| `PORT` | 4121 | 监听端口 |
| `JWTSECRET` | — | 必须与 RBAC `SECRET_KEY` 一致 |
| `RBACURL` | — | ZebraRBAC 地址 |
| `DATABASEURL` | — | PostgreSQL（`zebra_gateway`） |
| `CacheTTL` | 300 | 权限缓存秒数，0 禁用 |
| `RouteReloadInterval` | 30s | 路由热更新间隔 |
| `ZEBRA_ACCESS_LOG_KEEP_DAYS` / `BUFFER` / `BATCH` | 30 / 4096 / 200 | 访问日志留存/队列/批量 |

CORS 白名单是**硬编码**（`main.go`），换前端端口要改代码。

## 4. ZebraCICD

| 变量 | 说明 |
|---|---|
| `ZEBRA_APP_PORT` | 4123 |
| `ZEBRA_APP_DATABASEURL` | PostgreSQL（`zebra_cicd`） |
| `ZEBRA_FIELD_KEY` | 字段级加密密钥（AES-256-GCM，**必须稳定**） |
| `ZEBRA_APP_GITLABURL` / `GITLABTOKEN` | GitLab 集成 |
| `ZEBRA_APP_JENKINSURL` / `USER` / `PASS` | Jenkins |
| `ZEBRA_APP_HARBORURL` | Harbor |
| `ZEBRA_REDIS_ADDR` / `PASSWORD` | Redis（Asynq 队列） |
| `ZEBRA_INTERNAL_TOKEN` | 读平台配置（`host.docker.internal:4125`） |
| `ZEBRA_DEPLOY_ROLLOUT_TIMEOUT_SECONDS` | 就绪等待，默认 180 |

## 5. ZebraRAG

| 变量 | 说明 |
|---|---|
| `PG_SERVER` / `PG_USER` / `PG_PASSWORD` / `PG_DB` | PostgreSQL（`zebra_rag`，需 pgvector） |
| `SECRET_KEY` | 与 RBAC 共享（验签） |
| `OPENAI_API_KEY` / `OPENAI_API_BASE` | 模型 provider（运行时可由 `platform_config` 的 `rag.*` 覆盖） |

## 6. ZebraAlert

| 变量 | 默认 | 说明 |
|---|---|---|
| `ZEBRA_ALERT_DSN` | 本机 zebra_alert | 主库 |
| `ZEBRA_ALERT_CICD_DSN` | 换 zebra_cicd | 只读关联 |
| `ZEBRA_ALERT_FEISHU_WEBHOOK` / `_SECRET` | 空 | 不配则推送落 skipped |
| `ZEBRA_ALERT_INGEST_TOKEN` | 空 | 入站令牌 |
| `ZEBRA_ALERT_REPEAT_MIN` | 30 | 重复推送抑制窗口（分钟） |
| `ZEBRA_ALERT_ESCALATE_MIN` | 10 | P0 未确认升级 |
| `ZEBRA_ALERT_CORRELATE_HOURS` | 6 | 关联变更窗口 |
| `ZEBRA_ALERT_INTERNAL_SCHED` | 1 | 内置线程；接 ZebraJob 后置 0 |
| `ZEBRA_ALERT_TOPOLOGY_URL` | 4125/api/topology | 拓扑快照来源 |
| `ZEBRA_ALERT_SVC_USER` / `_PASSWORD` | — | 读拓扑的只读服务账号 |

## 7. ZebraJob

| 变量 | 默认 | 说明 |
|---|---|---|
| `ZEBRA_JOB_DSN` | 本机 zebra_job | 主库 |
| `ZEBRA_JOB_TICK` | 5 | 调度扫描间隔（秒） |
| `ZEBRA_JOB_LEADER_TTL` | 15 | 选主租约（秒） |
| `ZEBRA_JOB_INSTANCE` | 主机名-pid | 实例标识，多副本必须唯一 |
| `ZEBRA_JOB_MISFIRE_GRACE` | 120 | 迟多少秒算 misfire |
| `ZEBRA_JOB_WORKERS` | 8 | 线程池 |
| `ZEBRA_JOB_ALERT_URL` / `_TOKEN` | 4127 | 失败信号送去 ZebraAlert |
| `ZEBRA_JOB_AUTOINIT` | 0 | 启动时自动建表 |

## 8. ZebraAgent / 小马

- 运行时开关在 **`platform_config`**（见下）与 `/agent/models`、`/agent/capabilities`。
- `ZEBRA_ALLOW_WRITE`：是否允许注册写工具（默认关；配合 `feature.agent.write_enabled`）。
- 模型 key 存 DB（Fernet 密文，只写不读）。

## 9. platform_config（L1，30s 热生效，`/settings`）

散在各微服务的控制开关统一到这里（约 6 组 21 项）：

| 分组 | 示例项 | 消费者 |
|---|---|---|
| 模型与向量 | `rag.llm.model/endpoint/api_key`、`rag.embedding.*`、`rag.rerank.model` | RAG、小马 |
| 检索与答案 | `rag.min_score`、`rag.top_k`、`rag.llm.temperature`、`rag.rerank.enabled` | RAG |
| 入库与切片 | `rag.chunk_size`、`chunk_overlap`、`rag.upload.max_mb` | RAG |
| 发布策略 | `cicd.deploy.max_batch_size`、`cicd.task.stale_timeout_minutes`（需重启） | CICD |
| 权限与会话 | `rbac.password.min_length`、`rbac.access_token_expire_minutes` | RBAC |
| 功能开关 | `feature.agent.write_enabled`、`feature.deploy.auto_rollback_default`、`feature.rag.enabled` | 小马/CICD/RAG |

分层口径：L0 启动参数（env/configs.yaml）→ L1 平台开关（platform_config）→ L2 资源级（业务表+授权）→ L3 密钥（只写不读）。**不是所有配置都该进页面**。一致性校验：`deploy/scripts/check-settings-keys.py` 双向核对"库里有但没人读 / 代码读了但库里没行"。

## 10. Nacos（可选）

```bash
export NACOS_SERVER_ADDR="localhost:8848"
export NACOS_NAMESPACE="zebra-dev"
export NACOS_USERNAME="nacos"
export NACOS_PASSWORD="…"
```
未设置 `NACOS_SERVER_ADDR` 时自动跳过，仅用本地配置。
