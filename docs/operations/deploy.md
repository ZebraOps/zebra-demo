# 部署指南

ZebraOps 有三种部署形态，按用途选择：

| 形态 | 用途 | 入口 |
|---|---|---|
| 演示栈 | 本地看效果 / 演示，无需模型 key | `bash demo/up.sh`（见 [快速开始](../user-guide/quickstart.md)） |
| 本地开发栈 | 改源码、联调 | 各服务本机端口（见下） |
| 生产部署 | 真实使用 | 本文「生产部署」节 |

## 1. 服务与端口

| 服务 | 端口 | 技术栈 | 说明 |
|---|---|---|---|
| ZebraAdmin | 4120 | React 19 + Vite | 前端（dev server 或构建产物 + nginx） |
| ZebraGateway | 4121 | Go / Gin | **唯一入口**：JWT 校验 → 权限判定 → 反代 |
| ZebraRBAC | 4122 | FastAPI | 身份与权限（JWT 签发） |
| ZebraCICD | 4123 | Go / Gin | 发布 / K8s |
| ZebraRAG | 4124 | FastAPI + pgvector | 知识库 |
| agent_api | 4125 | FastAPI | AI 控制面（事件/审批/审计/设置） |
| 小马 assistant | 4126 | FastAPI + SSE | 对话 runtime |
| ZebraAlert | 4127 | FastAPI | 告警 |
| ZebraJob | 4128 | FastAPI | 调度 |
| zebra-edge | 18080 | nginx | 统一入口（托管前端 + 反代） |

基础设施：PostgreSQL **15432**（容器内 5432，多库）、Redis **6379**（CICD 任务队列）、Jenkins 9080、镜像仓库 5000、模型桩 4199。

## 2. 本地开发栈

各服务本机独立启动（推荐用各仓自带的启动脚本或文档）：

```bash
# 基础设施
docker compose -f <demo>/docker-compose.infra.yml up -d   # PG(15432) + Redis + Jenkins + registry

# 服务（示意，命令行以各仓 README 为准）
#   zebra-rbac   : 4122   uv run uvicorn app.main:app --port 4122
#   zebra-gateway: 4121   go run main.go
#   zebra-cicd   : 4123   go run main.go
#   zebra-rag    : 4124   uv run uvicorn app.main:app --port 4124
#   agent_api    : 4125   python -m uvicorn agent_api.app:app   （必须从仓库根启动！）
#   小马         : 4126   python -m uvicorn …
#   zebra-alert  : 4127   uv run uvicorn app.main:app --port 4127
#   zebra-job    : 4128   uv run uvicorn app.main:app --port 4128
#   zebra-admin  : 4120   pnpm dev
```

> `agent_api` 必须**从仓库根**用 `-m uvicorn agent_api.app:app`；在 `agent_api/` 目录里用 `app:app` 会报 `attempted relative import with no known parent package`。

## 3. 生产部署

### 3.1 前置

- Linux 主机 + Docker / Compose v2（或自管 systemd）。
- PostgreSQL 16+（需 `pgvector` 扩展，用于 RAG 与 AI 工具）。
- Redis 7+（CICD 队列）。
- 反向代理 / 边缘（nginx）做 HTTPS 终止与前端托管。
- 足够的模型额度或自建 OpenAI 兼容网关（RAG/小马需要 embedding + chat + rerank）。

### 3.2 关键约束（务必遵守）

1. **只在网关暴露**：业务服务（4122-4128）与数据库**不要**对公网开放，统一走网关 4121（或边缘 18080）。
2. **密钥随机且保密**：`SECRET_KEY`（JWT 签名/PAT）必须随机生成；RBAC 与网关一致。见 `zebra-agent/docs/CREDENTIAL-ROTATION.md`。
3. **改默认口令**：演示账号 `admin/demo-admin-2026`、PG `zebra/zebra`、Redis、Jenkins 口令全部替换。
4. **密钥不落明文**：通过环境变量或密钥管理系统注入，不留在 `.env` 明文里。
5. **字段级加密的密钥**：CICD 用 `ZEBRA_FIELD_KEY`（AES-256-GCM）加密凭据字段，生产需固定并妥善保管（换了会导致已存凭据解不开）。

### 3.3 数据库准备

```sql
CREATE DATABASE zebra_rbac;
CREATE DATABASE zebra_gateway;
CREATE DATABASE zebra_cicd;
CREATE DATABASE zebra_rag;
CREATE DATABASE zebra_alert;
CREATE DATABASE zebra_job;
-- RAG 需要扩展
\c zebra_rag
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS pg_trgm;
```

### 3.4 初始化顺序

```
1) 起基础设施（PG 建库 + 扩展、Redis）
2) 起 ZebraRBAC → 跑迁移（alembic upgrade head），初始化管理员与基础数据
3) 起 ZebraGateway → 导入初始路由/白名单（首次启动自动从 configs.yaml 导入 DB）
4) 起 ZebraCICD / ZebraRAG / ZebraAlert / ZebraJob / agent_api / 小马
5) 前端构建产物部署到 nginx（或 zebra-edge）
6) 验收：各服务 /health、登录、权限、发布中心、小马
```

### 3.5 配置来源

- 服务级：各仓 `config/configs.yaml` 或环境变量（详见 [配置参考](./config.md)）。
- 平台级热配置：`platform_config`（模型、检索阈值、发布策略、功能开关），30s 热生效。见平台设置页。

## 4. 验收清单

- [ ] 5121-5128 各服务 `/health` 返回 200
- [ ] 前端登录页 200，能登录
- [ ] 无 token 访问受保护接口返回 401；越权返回 403
- [ ] 发布中心能读到数据
- [ ] 小马能完成一次对话（有模型）或返回桩结果（演示）
- [ ] 网关访问日志有记录

## 5. 常见部署问题

见 [故障排查](./troubleshooting.md)。最容易踩的两个：
- **CORS**：前端换了端口，非 GET 写操作 403 且响应体为空（Origin 不在网关白名单）。
- **网关 404**：ZebraAlert/ZebraJob 的 `rewrite` 要写成前缀本身（`/alert`、`/job`），否则经网关全 404。
