# 容量规划 / 性能调优

本文给出容量估算思路与主要调优旋钮，具体数值需按你的负载压测校准。

## 1. 影响容量的关键点

| 组件 | 瓶颈点 | 手段 |
|---|---|---|
| ZebraGateway | 每请求一次鉴权（带缓存）；反代 CPU/连接 | 权限缓存 TTL、水平扩副本 |
| PostgreSQL | 连接数、写入压力（访问日志/审计）、大表 | 连接池、按时间分区、归档 |
| ZebraRAG | embedding 批量、rerank 延迟、向量检索 | 批量入库、`top_k`/`min_score`、ivfflat 索引 |
| ZebraCICD | 并发部署、Asynq worker、K8s apiserver | worker 并发、批量上限、并发互斥 |
| ZebraAlert | 告警高峰写入、探测频率 | 去重/抑制、探测间隔、TTL |
| ZebraJob | 调度扫描频率、任务并发 | `TICK`、`WORKERS`、并发策略 |
| 模型 | 吞吐/延迟/额度 | 缓存命中、峰谷、批量 |

## 2. 单实例基线（起步参考，需压测校准）

| 服务 | CPU | 内存 | 备注 |
|---|---|---|---|
| gateway | 0.5–1 核 | 256–512 MB | 纯转发，主要受 QPS 影响 |
| rbac | 0.5 核 | 256–512 MB | CRUD + 鉴权查询，缓存后压力小 |
| cicd | 1 核 | 512 MB–1 GB | 部署任务重 |
| rag | 1–2 核 | 1–2 GB | 检索 + 调用模型 |
| agent/小马 | 1 核 | 512 MB–1 GB | 工具调用 + 模型往返 |
| alert | 0.5 核 | 512 MB | 写入密集 |
| job | 0.5 核 | 256 MB | 调度轻 |
| PostgreSQL | 2 核起 | 4 GB 起 | 与数据量/并发相关 |
| Redis | 0.5 核 | 256 MB | 队列 |

> 早期单机即可；随 QPS/数据量先扩 PG，再扩网关副本。

## 3. 调优旋钮

- **网关**：`CacheTTL`（默认 300s，改权限需等缓存；调小更实时但更常查 RBAC）。
- **RAG**：`platform_config` 的 `rag.top_k`、`rag.min_score`、`chunk_size`、`rag.upload.max_mb`；rerank 开关（关掉省延迟、掉精度）。
- **CICD**：`cicd.deploy.max_batch_size`、`cicd.task.stale_timeout_minutes`；Asynq `worker.concurrency`。
- **告警**：`repeat_min`、探测 `interval_s`、`consecutive_fail`；数据 TTL（`maintenance/prune`）。
- **调度**：`ZEBRA_JOB_TICK`、`ZEBRA_JOB_WORKERS`、concurrency 策略。
- **PostgreSQL**：连接池大小、`shared_buffers`、工作内存；大表按时间分区（访问日志/审计）。

## 4. 大表与留存

- 访问日志读 30 天 / 写 180 天，先归档再删；量大时按时间分区。
- `agent_tool_call` / 审计随写入增长，生产化按时间分区。
- RAG `chunks` 随语料增长，注意 ivfflat 索引与内存。

## 5. 容量规划步骤

1. 明确负载：QPS、并发告警量、发布频率、知识库规模、模型调用量。
2. 按上表估起步配置，留 2–3 倍余量。
3. 压测关键路径（登录/鉴权、告警 ingest、RAG 查询、发布）。
4. 用 `operations/slo.md` 的 SLI（延迟/错误率）观察，按瓶颈扩容。
5. 阶梯扩容：先 PG → 网关副本 → 重服务（cicd/rag/agent）。
