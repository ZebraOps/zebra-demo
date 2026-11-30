# 数据模型

ZebraOps 用 PostgreSQL 单集群、按服务分库。库之间**无跨库外键**（微服务边界），服务间通过 HTTP 关联。本文给出各库的表清单与关键关系，精确 DDL 见各仓迁移/模型代码。

## 1. 库总览

| 库 | 所属服务 | 迁移方式 | 主要对象 |
|---|---|---|---|
| `zebra_rbac` | ZebraRBAC | Alembic（17 步） | 身份与权限 |
| `zebra_gateway` | ZebraGateway | GORM AutoMigrate | 动态路由、白名单、访问日志 |
| `zebra_cicd` | ZebraCICD | GORM AutoMigrate | 发布、基础设施、审计 |
| `zebra_rag` | ZebraRAG | Alembic | 知识库、向量 |
| `zebra_alert` | ZebraAlert | Alembic（基线） | 告警、事件、值班 |
| `zebra_job` | ZebraJob | Alembic | 调度、审批 |
| agent 控制面 | ZebraAgent | `db/*.sql` 片段 | trace / 审批 / 事件 / 设置 |

> RAG 库需 `pgvector` 与 `pg_trgm` 扩展。

## 2. zebra_rbac（权限）

- 主体：`users`、`organizations`（组织/部门）、`positions`（岗位）、`groups`（用户组）、`roles`。
- 权限要素：`functions`（功能点，`method + uri`）、`menus`（菜单树）、`components`（组件/按钮权限）、`jobs`（职位）。
- 关联表：`user_roles`、`user_organizations`、`role_functions`、`role_menus`、`role_components`、`role_collections`（知识库集合级）、`role_repos` / `user_grants`（项目级数据范围）等。
- 约 19 个模型、17 步 Alembic 迁移。`getUserRoutes` 由此拼出用户可见菜单树。

## 3. zebra_gateway（网关）

| 表 | 内容 |
|---|---|
| `service_routes` | 前缀、目标、rewrite、enabled（热更新源） |
| `whitelist_routes` | method + path，免鉴权 |
| `gateway_access_log` | 请求级访问日志（读 30 天 / 写 180 天，分级留存） |

首次启动表为空时从 `configs.yaml` 导入；之后以 DB 为准。

## 4. zebra_cicd（发布与基础设施）

约 19 张表：

- 发布：`deploy_tasks`（含 `image_tag`/`rollback_from` 等）、`deploy_task_events`（状态迁移）、`deploy_task` 相关批次。
- 资产：`repos`、`applications`、`application_deployments`(+`_histories`)、`environments`、`cloud_providers`。
- 模板：`build_templates`(+`template_histories`)、`deployment_templates`(+history)、`param_templates`。
- 基础设施：`k8s_clusters`、`servers`、`image_repositories`、`git_servers`、`languages`。
- 审计：`audit_logs`。

凭据字段（K8s token、Git token、SSH key、Harbor 密码）以 `enc:v1:` 前缀 AES-256-GCM 加密存储。`deploy_tasks` 有部分唯一索引保证「同一应用×环境」只有一个活跃任务。

## 5. zebra_rag（知识库）

| 表 | 内容 |
|---|---|
| `collections` | 集合（`chunk_size`/`chunk_overlap`） |
| `documents` | 文档（当前版本指针） |
| `document_versions` | 全量版本快照（可回滚） |
| `chunks` | 切片：正文、`embedding vector(1536)`、`embedding_model`、`heading_path`（ivfflat 索引） |
| `incident_templates` / `sop_templates` | 事件/SOP 模板 |

混合检索：向量 cosine + `pg_trgm` 关键词，RRF 融合 + rerank。

## 6. zebra_alert（告警）

约 17 张表：

- 告警：`alert_source`、`alerts`（`UNIQUE(source_id, dedupe_key)`，`related_changes`/`related_topology`）、`alert_events`（状态时间线）、`alert_notifications`（每条推送结果）、`alert_silences`。
- 探测：`probe_targets`、`probe_runs`、`probe_tick_lease`。
- 预案/映射：`alert_playbooks`、`alert_playbook_runs`、`alert_source_mappings`。
- 推送/路由/值班：`alert_channels`、`alert_routes`、`oncall_rotations`、`oncall_overrides`、`oncall_holidays`、`contact_bindings`。
- 事件聚合：`alert_incidents`。

## 7. zebra_job（调度）

| 表 | 内容 |
|---|---|
| `jobs` | 任务定义（cron/interval、策略、`next_run_at`） |
| `job_runs` | 每次执行记录（attempt、状态、耗时、输出、`detail.params`） |
| `job_locks` | 选主租约（多副本安全） |
| `job_approvals` | 审批单（多级/多人/超时状态） |
| `job_approval_rules` | 审批按业务域路由 |
| `v_job_health` | 24h 成功/失败（看板视图） |

## 8. agent 控制面（ZebraAgent）

控制面/审计相关表（按实际部署所在库）：`agent_trace`、`agent_tool_call`、`agent_approval`、`agent_writes`（两阶段对账）、`agent_incident`、`agent_session`/`agent_message`（会话）、`agent_memory`、`agent_tool`/`agent_skill`/`agent_capability`(+`_binding`)、`agent_model`、`agent_llm_call`（计费）、`agent_mcp_server`、`platform_config`（平台开关）。

> 说明：审计表（`agent_tool_call`）需频繁 JOIN 发布记录，实践中常与 `zebra_cicd` 同库；生产化时按时间分区。视图 `v_unverified_writes` / `v_orphan_writes` 用于暴露未验证/中断的写入。

## 9. 关系与约束要点

- **无跨库外键**：服务间靠 HTTP（网关路由）关联，例如告警的 `related_changes` 指向 CICD 的发布记录是按服务名只读查询得出的快照。
- **快照优于实时关联**：告警的拓扑影响面、发布改动资源都是"当时算出来存快照"，事后复盘看的是当时状态。
- **幂等/唯一**：告警按指纹唯一、CICD 同应用×环境活跃任务唯一、调度按 `next_run_at` 乐观抢占。
- **软删除**：记忆等支持软删除/恢复；审计日志按保留策略归档后清理。
