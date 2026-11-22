# ZebraDemo · ZebraOps 斑马智能运维平台（介绍 + 一键演示）

本仓库是 **ZebraOps 这个项目自己的门面**：一份项目介绍 + 一套**一条命令起全套**的演示栈。

- 只想看看它长什么样 / 给同事演示 → 见下面「快速开始」，**不需要**任何模型 key。
- 想改源码 → 六个服务仓库在文末「仓库地图」里，本仓库只放演示编排，不重复实现业务逻辑。

> 说明：业务代码**不在这里**。本仓库只包含编排（compose / Dockerfile / 种子数据 / 验收脚本）
> 与文档，构建时从同级的六个源码仓库取代码。

## 这是什么

ZebraOps 是一个面向 DevOps / SRE 的**一体化运维平台**：把「权限、发布、基础设施、知识库、
AI 助手、审计」放在一个入口里，且所有 AI 动作都受 RBAC 与人工审批约束。

| 能力 | 一句话 | 落在哪个服务 |
|---|---|---|
| 统一权限 | 组织 / 岗位 / 角色 / 菜单 / 功能点（按 `method + uri` 授权）、项目级与集合级数据权限 | ZebraRBAC |
| 统一入口 | 动态路由、JWT 校验、白名单、请求级访问日志（读 30 天 / 写 180 天，先归档再删） | ZebraGateway |
| 发布中心 | 仓库 → 应用 → 构建/部署模板 → 环境 → 发布任务（preflight、DryRun、发布快照与 diff、失败回滚、生产审批闸门） | ZebraCICD |
| 基础设施 | K8s 集群/工作负载工作台、Linux 节点、容器终端、镜像仓库、Git 站点（多平台） | ZebraCICD |
| 知识库 | 文档入库 → 结构化切片 → 向量 + 关键词混合检索 → rerank → 带出处回答、版本与回滚 | ZebraRAG |
| AI 工具面 | 253 路由 → 237 动作 / 42 工具（read/write/destructive 分级），写操作必须审批 + 验证 + 可回滚 | ZebraAgent（MCP） |
| 小马助手 | 平台内置对话助手：读真实数据、能调工具、写操作给确认卡 | ZebraAgent（assistant） |
| 平台治理 | 全局日志、平台设置（热生效）、审计回放、事件中心/审批中心 | ZebraAgent（agent_api + ZebraAdmin） |
| 前端 | React + antd 管理台（菜单、表格、表单、设计系统） | ZebraAdmin |

**关于 AI 的准确说法**：平台的「AI 能力」= 知识库的 LLM（RAG）+ 小马助手；工具面本身是确定性代码，
外部 harness（如 Hermes）通过 MCP 调它——不是平台自己在做判断。演示栈里模型走桩服务，
只证明链路通，不代表模型效果。


## 演示栈包含什么（2026-11-22）

12 个容器 + 1 个一次性种子任务，全部绑 `127.0.0.1`，端口 5xxx，与开发栈完全隔离：

| 容器 | 端口 | 说明 |
|---|---|---|
| demo-web | 8080 | 后台前端（构建产物 + nginx） |
| demo-gateway | 5121 | 唯一入口 |
| demo-rbac / demo-cicd / demo-rag / demo-agent-api / demo-xiaoma / demo-stub | 5122–5126 / 5199 | 原有五个服务 + 模型桩 |
| **demo-alert** | 5127 | 告警接入 / 治理 / 关联 / 推送 / 预案点火 |
| **demo-job** | 5128 | 定时与编排：条件、验证、人工审批（含启动时自动建 3 条标准任务） |
| demo-postgres / demo-redis | 55432 / 56379 | PG（七个库）+ Redis |

验收（`bash demo/verify.sh`）现在覆盖到：

```
1) 各服务 /health ......... 5121–5128 全 200
7) 前端 .................. 8080/login 200
告警链路 ................. 接入告警 -> id=N，级别 P1
调度器 ................... 任务数=3（探测 tick / 升级扫描 / 每日摘要）
```

两个坑（都已修）：

- **网关会剥掉前缀**：`/alert/health` 转发成 `/health`。ZebraAlert / ZebraJob 的路由自带
  `/alert`、`/job` 前缀，所以演示栈里把 `rewrite` 写成前缀本身（`/alert`、`/job`），
  否则经网关全是 404。
- **curl 传中文 JSON 会 400**（Windows/MSYS 引号与编码）：验收脚本里统一用 ASCII 摘要。

## 架构（演示栈实际拓扑）

```
                   浏览器
                     │  http://127.0.0.1:8080
              ┌──────▼──────┐
              │ demo-web    │ nginx：托管前端 + 反代 API 前缀
              └──────┬──────┘
                     │ /rbac /cicd /rag /agent/api /assistant
              ┌──────▼──────┐
              │demo-gateway │ JWT 校验 + 动态路由（路由存 DB，30s 热加载）
              └──┬───┬───┬──┘
       ┌─────────┘   │   └───────────┐
  ┌────▼────┐  ┌─────▼─────┐  ┌──────▼──────┐
  │demo-rbac│  │ demo-cicd │  │  demo-rag   │
  │  5122   │  │   5123    │  │    5124     │
  └────┬────┘  └──┬─────┬──┘  └──────┬──────┘
       │          │     │            │
       │     ┌────▼──┐  │      ┌─────▼─────┐
       │     │ redis │  │      │demo-stub  │ 桩模型（无 key）
       │     └───────┘  │      │  5199     │
       │                │      └───────────┘
       │        ┌───────▼────────┐
       │        │ demo-agent-api │ 5125（事件/审批/审计/平台设置）
       │        │ demo-xiaoma    │ 5126（小马对话，SSE）
       │        └───────┬────────┘
       └────────────────▼──────────┐
                  ┌────────────────┴─┐
                  │ demo-postgres     │ pgvector：rbac/gateway/cicd/rag 四库
                  └───────────────────┘
```

## 快速开始

前置：六个源码仓库在本机（演示栈会从它们取代码构建）。
默认布局 = 五个服务仓库与 `ZebraDemo` 同级，`ZebraAgent` 在同一父目录：

```
F:/code/zebraops/{ZebraGateway,ZebraCICD,ZebraRBAC,ZebraRAG,ZebraDemo}
F:/code/ZebraAgent
```

不一致就用环境变量指过去：

```bash
export ZEBRA_SRC_ROOT=F:/code/zebraops      # 五个服务仓库所在目录
export ZEBRA_AGENT_ROOT=F:/code/ZebraAgent  # ZebraAgent 仓库
```

起栈（约 1 分钟到全 healthy；首次要构建镜像）：

```bash
bash demo/up.sh
```

打开 <http://127.0.0.1:8080>，用 **admin / demo-admin-2026** 登录。

验收（逐条跑：health / 登录 / 权限 / 发布中心数据 / 控制面 / 小马 / 前端）：

```bash
bash demo/verify.sh
```

清理（会删演示库数据卷）：

```bash
docker compose -p zebrademo -f demo/docker-compose.demo.yml down -v
```

端口与隔离：`8080`（前端）、`5121-5126`（网关/RBAC/CICD/RAG/控制面/小马）、`5199`（桩模型）、
`55432`（PG）、`56379`（Redis），全部绑 `127.0.0.1`；容器 `demo-*`、网络 `zebrademo-net`、
卷 `zebrademo-*`，**不占用**开发栈的 4121-4126 / 15432 / 9080 / 5000 / 18080。

细节都在 [`demo/README.md`](demo/README.md)：端口表、演示数据是什么、没有模型 key 怎么跑、改前端怎么重新出包。
做过什么、踩过哪些坑，在 [`demo/MAKING-OF.md`](demo/MAKING-OF.md)；验收输出与页面截图在 `evidence/`。

## 官网

官网已独立成仓库 **ZebraWeb**（`gitlab.com/zebra-ops/zebraweb`，本地 `F:/code/zebraops/ZebraWeb`）：
React + Vite、中英双语、黑白灰四色，产品截图取自本项目演示环境。

本仓库里原先那套手写单页（`site/`）已删除；品牌基调与设计说明迁移到 ZebraWeb 的 `docs/`。

## 仓库地图

| 仓库 | 本地路径 | 职责 |
|---|---|---|
| **ZebraDemo**（本仓库） | `F:/code/zebraops/ZebraDemo` | 一键演示栈（编排 / 种子 / 验收） |
| ZebraWeb | `F:/code/zebraops/ZebraWeb` | 对外官网（React + Vite，黑白灰四色） |
| ZebraAdmin | `F:/code/zebraops/ZebraAdmin` | React + antd 管理台 |
| ZebraGateway | `F:/code/zebraops/ZebraGateway` | API 网关：JWT、动态路由、访问日志 |
| ZebraRBAC | `F:/code/zebraops/ZebraRBAC` | 权限中心（FastAPI + PG） |
| ZebraCICD | `F:/code/zebraops/ZebraCICD` | 发布中心 + 基础设施（Go） |
| ZebraRAG | `F:/code/zebraops/ZebraRAG` | 知识库（FastAPI + pgvector） |
| ZebraAgent | `F:/code/ZebraAgent` | 工具面（MCP）、控制面 API、小马助手、品牌与文档 |

远端都在私有 GitLab 组 `zebra-ops` 下：`zebra-admin / zebra-gateway / zebra-rbac /
zebra-cicd / zebra-rag / zebra-agent`，本仓库是 `zebraops`（<https://gitlab.com/zebra-ops/zebraops>）。

## 文档导航

| 想了解 | 看这里 |
|---|---|
| 整体架构与技术选型 | `ZebraAgent/docs/ARCHITECTURE.md` |
| 平台里到底有哪些 AI 能力、边界在哪 | `ZebraAgent/docs/AI-NATIVE.md` |
| 怎么运行、怎么排障、运维约定 | `ZebraAgent/docs/OPERATIONS.md` |
| 后续规划与复基线 | `ZebraAgent/docs/ROADMAP.md` |
| 演示栈怎么用 / 怎么改 | `demo/README.md` |
| 演示栈怎么做的、踩过哪些坑 | `demo/MAKING-OF.md` |

## 边界（别拿它当生产）

- 演示栈**不连**真 Jenkins / Harbor / K8s，发布类操作会明确报错而不是静默成功。
- 模型是桩：embedding 只反映字面重合，不能用来评估检索质量。
- 演示数据（项目 / 应用 / 任务）是造的，不指向真实仓库。
- 所有口令、JWT secret、内部令牌都是演示假值，写在 compose 默认值与 `.env.demo.example` 里。
