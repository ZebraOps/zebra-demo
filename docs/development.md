# 开发指南 / 本地环境

面向要改源码或联调的人。部署到生产见 `operations/deploy.md`；各仓检查命令见 `CONTRIBUTING.md`。

## 1. 仓库布局

10 个仓库放在同一父目录（演示栈与本地联调默认按此布局取代码）：

```
Zebra/
├── zebra-admin/   # 前端控制台（React 19 + antd）
├── zebra-gateway/ # 网关（Go）
├── zebra-rbac/    # 权限（FastAPI）
├── zebra-cicd/    # 发布/基础设施（Go）
├── zebra-rag/     # 知识库（FastAPI + pgvector）
├── zebra-agent/   # AI 层（MCP 工具面 + 控制面 + 小马）
├── zebra-alert/   # 告警（FastAPI）
├── zebra-job/     # 调度（FastAPI）
├── zebra-web/     # 官网（React + Vite）
└── zebra-ops/     # 门面 + 演示栈 + 文档
```

## 2. 前置工具

| 工具 | 版本 | 用于 |
|---|---|---|
| Docker + Compose v2 | — | 基础设施 / 演示栈 |
| Go | 1.24（gateway）/ 1.25（cicd） | 按各仓 `go.mod` |
| Python | 3.11 | 各 Python 服务 |
| uv | 最新 | Python 依赖（`pyproject.toml` + `uv.lock`） |
| Node | 18+ / 20 | admin（pnpm）/ web（npm） |

## 3. 安装依赖

```bash
# Python 服务（rbac/rag/alert/job/agent）
cd zebra-rbac && uv sync

# Go 服务（gateway/cicd）—— 首次拉模块
cd zebra-gateway && go mod download

# 前端
cd zebra-admin && pnpm install
cd zebra-web   && npm install
```

## 4. 起本地栈

- 基础设施（PG 15432 + Redis + Jenkins + registry）：见 `operations/deploy.md`。
- 各服务端口与启动命令：见 `operations/deploy.md`「本地开发栈」。
- 一条命令起全套（含桩模型，无需 key）：`bash demo/up.sh`（演示栈，见 `user-guide/quickstart.md`）。
- 前端 dev：`cd zebra-admin && pnpm dev`（:4120，HMR）。

## 5. 常用开发任务

```bash
# 跑测试
uv run pytest tests -q            # Python 服务
go test ./... -count=1            # Go 服务
pnpm test / pnpm typecheck        # zebra-admin
npm run build                     # zebra-web

# 改了后端接口 → 重生成工具目录 + 同步（否则模型看不到）
python zebra-agent/scripts/extract_routes.py ...
python zebra-agent/tools/gen_catalog.py
curl -X POST localhost:4126/assistant/capabilities/sync -H "Authorization: Bearer ..."

# 数据库迁移
uv run alembic upgrade head       # rbac/rag/alert/job
```

## 6. 调试

- 网关访问日志：`GET /admin/logs`（或前端「基础设施 → 全局日志」），带 `trace_id` 可串后端。
- AI 调用链：控制面 `/api/audit/traces`、`agent_tool_call`。
- 前端请求：dev 下经 vite proxy，看浏览器 Network 与网关日志两头对。
- **注意**：dev server（4120）是 HMR 源码，`pnpm build` 不影响它；验证以实际渲染为准（见 troubleshooting）。

## 7. 提交前

按 `CONTRIBUTING.md`：分支 + Conventional Commits + 通过本仓检查 + 改行为补 CHANGELOG。CI 会跑与本地相同的检查。
