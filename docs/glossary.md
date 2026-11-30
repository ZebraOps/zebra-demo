# 术语表 Glossary

ZebraOps 里一些反复出现的词，统一定义，避免"同一个词各自理解"。

| 术语 | 含义 |
|---|---|
| **ZebraOps / 斑马运维** | 整个平台项目。10 个仓库组成。 |
| **网关 / Gateway** | ZebraGateway，平台唯一入口：JWT 校验 + 功能点鉴权 + 反代。 |
| **RBAC** | ZebraRBAC，统一权限服务，也是 JWT 签发方。 |
| **功能点** | 一条 `method + uri` 的权限单元。无权限点 = 网关按拒绝处理。 |
| **菜单权限 / 组件权限** | 页面可见性 / 按钮可见性，均由 RBAC 驱动。 |
| **on-behalf-of** | AI 工具调用携带**发起人**的 JWT，权限 = 发起人权限 ∩ 工具上限；模型不比人大。 |
| **工具面 / MCP** | 由路由契约生成的受治理工具集合（当前 43 工具 / 237 动作），供小马/外部 harness 调用。 |
| **catalog** | `zebra-agent/tools/catalog.yaml`，从路由契约生成的工具目录。改接口必须重生成。 |
| **动作 / action** | 工具内的单个操作，带 `risk: read / write / destructive` 分级。 |
| **destructive** | 危险动作；写模式下不暴露给模型。 |
| **dry-run** | 写操作先算影响、不落库。 |
| **审批闸门 / approval** | 写操作需人工审批后执行；审批单存 `agent_approval`。 |
| **Verify / 验证** | 写后回查真实状态（`verify_rules`），结果记 `verify_status`；不可验证的登记原因。 |
| **回滚 / rollback** | 按 `rollback_rules` 白名单字段撤回；回滚也是一次工具调用。 |
| **trace_id** | 一次会话/调用链的追踪 ID，贯穿 plan→tool→result→verify。 |
| **incident / 事件** | 告警聚合成的一件事（按 `service|environment` 聚合），有状态机。 |
| **告警 / alert** | 单条告警实例。 |
| **去重键 / dedupe_key** | 告警指纹（含实体），`UNIQUE(source_id, dedupe_key)`。 |
| **抖动 / flapping** | 30 分钟内反复恢复/触发的告警，降级进摘要。 |
| **父压子抑制** | 父级（host/node/cluster）告警抑制子告警推送，但仍入库可查。 |
| **影响面 / blast radius** | 告警关联的拓扑受影响范围（快照）。 |
| **值班 / oncall** | 班次轮换 + 临时换班 + 节假日 + @到人。 |
| **playbook / 处置预案** | 告警匹配后触发哪个编排（只点火，不执行）。 |
| **调度 / Job** | ZebraJob，薄调度内核：cron/interval、多步编排、审批。 |
| **选主 / lease** | `job_locks` 行租约，多副本只让一个调度。 |
| **应用 × 环境** | 发布的核心维度；发布参数由部署配置解析。 |
| **preflight** | 发布前参数检查，缺项阻断。 |
| **chunk / 切片** | RAG 文档按结构切出的检索单元，带 embedding 与 `heading_path`。 |
| **混合检索 / RRF** | 向量 + 关键词两路召回，加权 RRF 融合，再 rerank。 |
| **rerank** | 交叉编码器重排，提升排序质量。 |
| **拒答 / refusal** | 知识库无相关内容时不生成答案。 |
| **平台设置 / platform_config** | L1 热生效开关（30s），页面 `/settings` 改。 |
| **L0/L1/L2/L3** | 启动参数 / 平台开关 / 资源级 / 密钥 的配置分层。 |
| **小马 / Xiaoma** | 平台内置 AI 助手（SSE 对话、工具调用、写操作确认卡）。 |
| **演示栈 / demo** | 一条命令起 12 容器的本地演示环境（桩模型）。 |
