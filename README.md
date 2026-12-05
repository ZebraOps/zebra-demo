# ZebraOps 斑马智能运维平台

[English](./README.en.md) | 中文

本仓库是 **ZebraOps 平台的门面**：一份项目总览 + 一套**一条命令起全套**的演示栈。

- 只想看看它长什么样 / 给同事演示 → 见「快速开始」，**不需要**任何模型 key。
- 想改源码 → 各服务仓库在「仓库地图」里，本仓库只放演示编排与文档，不重复实现业务逻辑。

> 业务代码**不在这里**。本仓库只包含编排（compose / Dockerfile / 种子数据 / 验收脚本）与文档，
> 构建时从同级的服务源码仓库取代码。

<!-- zebra-platform-map: 各仓库同一份，改一处要跟着改其余 9 个 -->
> **ZebraOps 平台的一个服务。** 官网 <https://zops.org.cn> · 系统文档 <https://zops.org.cn/docs> · 一条命令起全套演示见 [ZebraDemo](https://github.com/ZebraOps/zebra-demo)

| 服务 | 职责 | 端口 |
| --- | --- | --- |
| [ZebraGateway](https://github.com/ZebraOps/zebra-gateway) | 唯一入口：JWT 认证、动态路由、白名单、访问日志 | 4121 |
| [ZebraRBAC](https://github.com/ZebraOps/zebra-rbac) | 用户 / 部门 / 角色 / 权限点 / 菜单树 | 4122 |
| [ZebraCICD](https://github.com/ZebraOps/zebra-cicd) | 应用、构建、发布、K8s 集群与主机 | 4123 |
| [ZebraRAG](https://github.com/ZebraOps/zebra-rag) | 知识库、切片、检索、评测 | 4124 |
| [ZebraAgent](https://github.com/ZebraOps/zebra-agent) | 智能体、MCP 工具面、小马助手 | 4125 |
| [ZebraAlert](https://github.com/ZebraOps/zebra-alert) | 告警接入、归一、降噪、值班、事件 | 4127 |
| [ZebraJob](https://github.com/ZebraOps/zebra-job) | 调度内核、多步编排、审批、重试 | 4128 |
| [ZebraAdmin](https://github.com/ZebraOps/zebra-admin) | 控制台（React，唯一前端） | 4120 |
| [ZebraWeb](https://github.com/ZebraOps/zebra-web) | 官网（静态单页，双语） | 5173 |
| [**ZebraDemo**](https://github.com/ZebraOps/zebra-demo) | 演示栈编排 + 项目总览 | 8080 |

[![ci](https://github.com/ZebraOps/zebra-demo/actions/workflows/ci.yml/badge.svg)](https://github.com/ZebraOps/zebra-demo/actions/workflows/ci.yml)

## 🧭 这是什么

ZebraOps 是一个面向 DevOps / SRE 的**一体化运维平台**：把「权限、发布、基础设施、知识库、
AI 助手、审计」放在一个入口里，且所有 AI 动作都受 RBAC 与人工审批约束。

| 能力 | 一句话 | 落在哪个服务 |
|---|---|---|
| 统一权限 | 组织 / 岗位 / 角色 / 菜单 / 功能点（按 `method + uri` 授权）、项目级与集合级数据权限 | ZebraRBAC |
| 统一入口 | 动态路由、JWT 校验、白名单、请求级访问日志（读 30 天 / 写 180 天，先归档再删） | ZebraGateway |
| 发布中心 | 仓库 → 应用 → 构建/部署模板 → 环境 → 发布任务（preflight、DryRun、发布快照与 diff、失败回滚、生产审批闸门） | ZebraCICD |
| 基础设施 | K8s 集群/工作负载工作台、Linux 节点、容器终端、镜像仓库、Git 站点（多平台） | ZebraCICD |
| 知识库 | 文档入库 → 结构化切片 → 向量 + 关键词混合检索 → rerank → 带出处回答、版本与回滚 | ZebraRAG |
| AI 工具面 | 253 路由 → 237 动作 / 43 工具（read/write/destructive 分级），写操作必须审批 + 验证 + 可回滚 | ZebraAgent（MCP） |
| 小马助手 | 平台内置对话助手：读真实数据、能调工具、写操作给确认卡 | ZebraAgent（assistant） |
| 平台治理 | 全局日志、平台设置（热生效）、审计回放、事件中心/审批中心 | ZebraAgent（agent_api + ZebraAdmin） |
| 告警 | 告警接入/归一化/去重/抑制/路由/值班/事件聚合，只点火不处置 | ZebraAlert |
| 调度 | 薄调度内核：cron/interval、多步编排、审批与风险定档 | ZebraJob |
| 前端 | React + antd 管理台（菜单、表格、表单、设计系统） | ZebraAdmin |
| 官网 | React + Vite，中英双语，黑白灰四色 | ZebraWeb |

**关于 AI 的准确说法**：平台的「AI 能力」= 知识库的 LLM（RAG）+ 小马助手；工具面本身是确定性代码，
外部 harness 通过 MCP 调它——不是平台自己在做判断。演示栈里模型走桩服务，只证明链路通，不代表模型效果。

## 📦 演示栈包含什么

12 个容器 + 1 个一次性种子任务，全部绑 `127.0.0.1`，端口 5xxx，与开发栈完全隔离：

| 容器 | 端口 | 说明 |
|---|---|---|
| demo-web | 8080 | 后台前端（构建产物 + nginx） |
| demo-gateway | 5121 | 唯一入口 |
| demo-rbac / demo-cicd / demo-rag / demo-agent-api / demo-xiaoma / demo-stub | 5122–5126 / 5199 | 六个服务 + 模型桩 |
| demo-alert | 5127 | 告警接入 / 治理 / 关联 / 推送 / 预案点火 |
| demo-job | 5128 | 定时与编排：条件、验证、人工审批（含启动时自动建 3 条标准任务） |
| demo-postgres / demo-redis | 55432 / 56379 | PG（七个库）+ Redis |

验收（`bash demo/verify.sh          # 全部通过才 exit 0；写进去的数据会自己回收
python scripts/demo_flow.py  # 5 分钟故事线：接入 → 降噪 → 并发编排（可用 --keep 留着看页面）`）覆盖：各服务 `/health`（5121–5128 全 200）、前端（8080/login 200）、
告警链路（接入告警 → id=N，级别 P1）、调度器（任务数=3：探测 tick / 升级扫描 / 每日摘要）。

> 两个已修的坑：① 网关会剥掉前缀——`/alert/health` 转发成 `/health`，所以 ZebraAlert / ZebraJob
> 的 `rewrite` 写成前缀本身（`/alert`、`/job`），否则经网关全 404；② Windows/MSYS 下 curl 传中文
> JSON 会 400，验收脚本统一用 ASCII 摘要。

## 🏗️ 架构（演示栈实际拓扑）

```
                   浏览器
                     │  http://127.0.0.1:8080
              ┌──────▼──────┐
              │ demo-web    │ nginx：托管前端 + 反代 API 前缀
              └──────┬──────┘
                     │ /rbac /cicd /rag /agent/api /assistant /alert /job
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

## 🚀 快速开始

前置：各服务源码仓库在本机（演示栈会从它们取代码构建）。
默认布局 = 服务仓库与本仓库同级（同级目录下有 `zebra-gateway` / `zebra-cicd` / `zebra-rbac` /
`zebra-rag` / `zebra-admin` / `zebra-agent` / `zebraalert` / `zebrajob` 等）。

不一致就用环境变量指过去：

```bash
export ZEBRA_SRC_ROOT=..          # 服务仓库所在目录（默认与本仓库同级）
export ZEBRA_AGENT_ROOT=../zebra-agent
```

起栈（约 1 分钟到全 healthy；首次要构建镜像）：

```bash
bash demo/up.sh
```

打开 <http://127.0.0.1:8080>，用 **admin / demo-admin-2026** 登录。

验收（13 段：health / 登录 / 权限 / 发布中心 / 小马 / 前端 / 告警链路 / 接入向导 / 噪声静默 /
节假日批量 / 编排并发组 / 调度状态）：

```bash
bash demo/verify.sh
```

清理（会删演示库数据卷）：

```bash
docker compose -p zebrademo -f demo/docker-compose.demo.yml down -v
```

端口与隔离：`8080`（前端）、`5121-5126`（网关/RBAC/CICD/RAG/控制面/小马）、`5127-5128`（告警/调度）、
`5199`（桩模型）、`55432`（PG）、`56379`（Redis），全部绑 `127.0.0.1`；容器 `demo-*`、网络 `zebrademo-net`、
卷 `zebrademo-*`，**不占用**开发栈的 4121-4126 / 15432 / 9080 / 5000 / 18080。

细节在 [`demo/README.md`](demo/README.md)：端口表、演示数据、没有模型 key 怎么跑、改前端怎么重新出包。
做过什么、踩过哪些坑在 [`demo/MAKING-OF.md`](demo/MAKING-OF.md)；验收输出与页面截图在 `evidence/`。

## 🌐 官网

官网独立成仓库 **ZebraWeb**（`https://github.com/ZebraOps/zebra-web`）：React + Vite、中英双语、黑白灰四色，
产品截图取自本项目演示环境。品牌基调与设计说明在 ZebraWeb 的 `docs/`。

## 🗺️ 仓库地图

一共 10 个仓库。按「先看懂、再跑起来、最后看细节」的顺序读：

| # | 仓库 | 职责 | 建议 |
|---|---|---|---|
| 1 | **zebra-ops**（本仓库） | 项目门面 + 一键演示栈（编排 / 种子 / 验收） | 从这里开始：`bash demo/up.sh` |
| 2 | [zebra-agent](https://github.com/ZebraOps/zebra-agent) | 工具面（43 个 MCP 工具）、控制面 API、小马助手、架构文档 | 想知道「AI 到底做了哪些事」看这里 |
| 3 | [zebraalert](https://github.com/ZebraOps/zebra-alert) | 告警接入与响应：归一化 / 去重 / 抑制 / 路由 / 值班 / 事件聚合 | 告警这条线的全部逻辑 |
| 4 | [zebrajob](https://github.com/ZebraOps/zebra-job) | 薄调度内核：cron / interval、多步编排、审批与风险定档 | 定时任务与自愈的执行面 |
| 5 | [zebra-rbac](https://github.com/ZebraOps/zebra-rbac) | 统一权限：组织 / 角色 / 功能点 / 数据范围 | 所有「能不能点」都归它管 |
| 6 | [zebra-cicd](https://github.com/ZebraOps/zebra-cicd) | 发布中心与基础设施（Go）：流水线、K8s 工作负载、审计 | 变更从哪里来 |
| 7 | [zebra-rag](https://github.com/ZebraOps/zebra-rag) | 知识库（FastAPI + pgvector）：文档入库、切片、混合检索 | 问答与 SOP 的底座 |
| 8 | [zebra-gateway](https://github.com/ZebraOps/zebra-gateway) | 统一网关（Go）：动态路由、JWT 校验、访问日志 | 所有流量的大门 |
| 9 | [zebra-admin](https://github.com/ZebraOps/zebra-admin) | 运维控制台（React + antd）：黑白灰设计体系，菜单由 RBAC 驱动 | 界面在这里 |
| 10 | [zebraweb](https://github.com/ZebraOps/zebra-web) | 官网与系统文档（React + Vite） | 对外形象 |

**远端**：主仓在私有 GitLab 组 `zebra-ops`（CI / Runner / 内网访问都在那边）；GitHub 是**镜像**，
只多一个 remote，不改 origin、不重写历史：

```bash
export GITHUB_OWNER=<用户名或组织>
export GITHUB_TOKEN=...            # 或 echo <token> > ~/.github_token
bash scripts/push-to-github.sh     # 全部；也可只推一个：bash scripts/push-to-github.sh zebraalert
```

脚本做的事：GitHub 上没有就建（带简介）、有就复用；然后 `main` + 当前分支 + tags 全推。
token 只拼进本次 push 的 URL，不写进 `.git/config`。

## 📚 文档导航

| 想了解 | 看这里 |
|---|---|
| **全平台文档规划（索引 / 优先级 / 缺口）** | `docs/DOCS-PLAN.md` |
| 用户手册（按菜单模块） | `docs/user-guide/` |
| 部署 / 升级 / 备份 / 排障 / 配置 | `docs/operations/` |
| 数据模型 | `docs/data-model.md` |
| 商业化 / 法务（服务目录 / 报价 / SLA / 隐私 / 商标） | `docs/commercial/`、`docs/legal/`、`TRADEMARK.md` |
| 整体架构与技术选型 | `zebra-agent/docs/ARCHITECTURE.md` |
| 平台里到底有哪些 AI 能力、边界在哪 | `zebra-agent/docs/AI-NATIVE.md` |
| 怎么运行、怎么排障、运维约定 | `zebra-agent/docs/OPERATIONS.md` |
| 后续规划与复基线 | `zebra-agent/docs/ROADMAP.md` |
| 演示栈怎么用 / 怎么改 | `demo/README.md` |
| 演示栈怎么做的、踩过哪些坑 | `demo/MAKING-OF.md` |
| 怎么镜像到 GitHub / 推送前清理了什么 | `docs/GITHUB.md` |


## ✅ 验收

一条命令跑完 16 项断言，逐条打印 OK / FAIL，**只在最后统一判退出码**（早期版本在第 7 段就 exit，
后面追加的告警、调度检查从来没真正生效过）：

```bash
bash demo/verify.sh                 # 默认口令 demo-admin-2026
bash demo/verify.sh '<admin口令>'    # 或显式传
```

脚本自己收尾：建过的任务、节假日会删掉，重复跑不会堆垃圾；能「量」的绝不「看」——
并发组比 `duration_ms`，而不是只看接口返回 200。
## ⚠️ 边界（别拿它当生产）

- 演示栈**不连**真 Jenkins / Harbor / K8s，发布类操作会明确报错而不是静默成功。
- 模型是桩：embedding 只反映字面重合，不能用来评估检索质量。
- 演示数据（项目 / 应用 / 任务）是造的，不指向真实仓库。
- 所有口令、JWT secret、内部令牌都是演示假值，写在 compose 默认值与 `.env.demo.example` 里。

## 📄 License

[Apache-2.0](./LICENSE)，署名见 [NOTICE](./NOTICE)。
