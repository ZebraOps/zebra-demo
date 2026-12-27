# ZebraDemo — ZebraOps 一键演示栈（源仓）

[English](./README.en.md) | 中文

本仓库是 **ZebraOps 一键演示栈的编排源仓**（`zebra-demo`），包含整套平台的 Docker Compose 编排、Dockerfile、种子数据与 13 段验收脚本；其 `demo/` 目录通过门面仓中的 `scripts/sync-demo.sh` 同步至 [`zebraops`](https://github.com/ZebraOps/zebraops)。

- 只想看看它长什么样 / 给同事演示 → 见「快速开始」，**不需要**任何模型 key。
- 想改业务源码 → 各服务仓库在「仓库地图」里，本仓库只放演示编排与验收，不重复实现业务逻辑。

> 业务代码**不在这里**。本仓库只包含编排（compose / Dockerfile / 种子数据 / 验收脚本）与演示说明，
> 构建时从同级的服务源码仓库取代码。

<!-- zebra-platform-map: 各仓库同一份，改一处要跟着改其余 10 个 -->
> **ZebraOps 平台仓库导航（11 个公开仓，Apache-2.0）。** 官网 <https://zops.org.cn> · 系统文档 <https://zops.org.cn/docs> · 一条命令起全套演示见 [zebraops](https://github.com/ZebraOps/zebraops)（源仓 [ZebraDemo](https://github.com/ZebraOps/zebra-demo)）

| 仓库 / 服务 | 职责 | 端口 |
| --- | --- | --- |
| [ZebraGateway](https://github.com/ZebraOps/zebra-gateway) | 唯一入口：JWT 认证、动态路由、白名单、访问日志 | 4121 |
| [ZebraRBAC](https://github.com/ZebraOps/zebra-rbac) | 用户 / 部门 / 角色 / 权限点 / 菜单树 | 4122 |
| [ZebraCICD](https://github.com/ZebraOps/zebra-cicd) | 应用、构建、发布、K8s 集群与主机 | 4123 |
| [ZebraRAG](https://github.com/ZebraOps/zebra-rag) | 知识库、切片、检索、评测 | 4124 |
| [ZebraAgent](https://github.com/ZebraOps/zebra-agent) | 智能体控制面、MCP 工具面、小马助手 | 4125 / 4126 |
| [ZebraAlert](https://github.com/ZebraOps/zebra-alert) | 告警接入、归一、降噪、值班、事件 | 4127 |
| [ZebraJob](https://github.com/ZebraOps/zebra-job) | 调度内核、多步编排、审批、重试 | 4128 |
| [ZebraAdmin](https://github.com/ZebraOps/zebra-admin) | 管理控制台（React，唯一前端） | 4120 |
| [ZebraWeb](https://github.com/ZebraOps/zebra-web) | 对外官网与系统文档（静态多页，双语） | — |
| [**ZebraDemo**](https://github.com/ZebraOps/zebra-demo) | 一键演示栈源仓（13 容器编排、种子、验收） | 8080 (demo) |
| [zebraops](https://github.com/ZebraOps/zebraops) | 项目门面、架构与运维总文档、同步演示栈 | — |

[![ci](https://github.com/ZebraOps/zebra-demo/actions/workflows/ci.yml/badge.svg)](https://github.com/ZebraOps/zebra-demo/actions/workflows/ci.yml)

## 🧭 这是什么

ZebraOps 是一个面向 DevOps / SRE 的**一体化运维平台**：把「权限、发布、基础设施、知识库、
AI 助手、告警、调度、审计」放在一个入口里，且所有 AI 动作都受 RBAC 与人工审批约束。

| 能力 | 一句话 | 落在哪个服务 |
|---|---|---|
| 统一权限 | 组织 / 岗位 / 角色 / 菜单 / 功能点（按 `method + uri` 授权）、项目级与集合级数据权限 | ZebraRBAC |
| 统一入口 | 动态路由、JWT 校验、白名单、请求级访问日志（读 30 天 / 写 180 天，先归档再删） | ZebraGateway |
| 发布中心 | 仓库 → 应用 → 构建/部署模板 → 环境 → 发布任务（preflight、DryRun、发布快照与 diff、失败回滚、生产审批闸门、**发版后观察窗守卫**与 **SHA-256 证据回执**） | ZebraCICD |
| 基础设施 | K8s 集群/工作负载工作台、Linux 节点、容器终端、镜像仓库、Git 站点（多平台） | ZebraCICD |
| 知识库 | 文档入库（`draft` 草稿态隔离在线检索）→ 结构化切片 → 向量 + 关键词混合检索 → rerank → 带出处回答、版本回滚与质量看板 | ZebraRAG |
| AI 工具面 | **367 条业务路由**（`cicd 177 / rbac 93 / alert 63 / gateway 17 / job 17`）→ **338 个动作 / 67 个契约工具**（`read 21 / write 12 / destructive 34`；MCP 另含 4 控制面 + 1 `rag_query` = **72**，只读模式 `65 / 70`），**179 个写动作**必须审批 + 验证 + 可回滚 | ZebraAgent（MCP） |
| 小马助手 | 平台内置对话助手：读真实数据、能调工具、写操作给确认卡、支持一键 `[现场证据]` 研判与外部 MCP 常驻会话 | ZebraAgent（assistant） |
| 平台治理 | 全局日志、平台设置（`platform_config` 7 组 **35 项**热生效）、审计回放（SHA-256 证据回执 + `draft` 复盘初稿）、事件中心、**三合一统一审批台**、**交互式四视图架构拓扑**、**四层权限与爆炸半径透视台**、主备模型故障转移与 **30 天统一账单/预算只读熔断** | ZebraAgent（agent_api + ZebraAdmin） |
| 告警 | 告警接入/归一化/去重/抑制/路由/值班/事件聚合、拓扑影响关联跳转、**20 条标准预案 + 11 项排障技能**资产包与零副作用沙箱空跑演练，只点火不处置 | ZebraAlert |
| 调度 | 薄调度内核：cron/interval、多步编排（含并发组）、审批与风险定档、指数退避重试 | ZebraJob |
| 前端 | React 19 + antd 5 管理台（7 个一级菜单组 / 46 个页面菜单项（共 58 个菜单节点）/ 52 个页面路由（共 76 条路由定义）） | ZebraAdmin |
| 官网 | React 18 + Vite 6，4 个独立 HTML 多页入口，中英双语，Cloudflare Workers 静态托管 | ZebraWeb |

**关于 AI 的准确说法**：平台的「AI 能力」= 知识库的 LLM（RAG）+ 小马助手；工具面本身是确定性代码，
外部 harness 通过 MCP 调它——不是平台自己在做判断。演示栈里模型走桩服务，只证明链路通，不代表模型效果。

> 规模数字为 `2026-12` 实测基线（来源 `zebra-agent/docs/CAPABILITY-PLAN.md`）：
> **367 条业务路由**（`cicd 177 / rbac 93 / alert 63 / gateway 17 / job 17`，29 条豁免排除）→ **338 个暴露动作**（`read 159 / write 131 / destructive 48` → **179 个非只读动作**）/ **67 个契约工具**（MCP 共 **72 个工具**；只读模式 `65 / 70`）/ **149 条生成验证规则**（`strong 112 / medium 15 / weak 22`，上限 `<= 25`）+ **30 条显式不可验证** = **179**（未覆盖 0；运行时三文件合并去重共 **154 条**）/ **20 条标准预案 + 11 项排障技能** / **35 项热生效配置**。

## 📦 演示栈包含什么

**13 个常驻容器 + 1 个一次性 `demo-seed` 种子容器**，宿主端口全部绑 `127.0.0.1`，统一 5xxx 段，与开发栈完全隔离：

| 容器 | 端口 | 说明 |
|---|---|---|
| `demo-web` | 8080 | 后台前端（预构建产物 + nginx） |
| `demo-gateway` | 5121 | 唯一 API 入口 |
| `demo-rbac` / `demo-cicd` / `demo-rag` / `demo-agent-api` / `demo-xiaoma` / `demo-stub` | 5122–5126 / 5199 | RBAC、发布中心、知识库、AI 控制面、小马助手 + 模型桩 |
| `demo-alert` | 5127 | 告警接入 / 治理 / 关联 / 推送 / 预案点火 |
| `demo-job` | 5128 | 定时与编排：条件、验证、人工审批（启动自动建标准平台任务） |
| `demo-slow` | —（仅容器网络内 5133） | 内网慢端点基准靶（`demo/slow_endpoint.py`）：固定 `sleep 1.0s`（`SLOW_DELAY=1.0`）后返回 `HTTP 200 {"ok":true}`，供 `verify.sh` / `demo_flow.py` 定量测量编排并发组相比串行执行的真实加速比 |
| `demo-postgres` / `demo-redis` | 55432 / 56379 | PostgreSQL 16（6 个业务库 + 默认 `postgres` 库，共 7 库）+ Redis 7 |

验收命令（输出可复现）：

```bash
bash demo/verify.sh          # 13 段断言，全部通过才 exit 0；测试写入的数据自动回收
python scripts/demo_flow.py  # 5 分钟故事线：接入 → 降噪 → 并发编排（可用 --keep 留着看页面）
```

`demo/verify.sh` 共 **13 段断言**，覆盖：① 各服务健康检查（`5121–5127` `/health`、`5128` `/job/health` 及内网 `slow:5133/hook` 全 200）；② 网关无 token `401` 拦截；③ 登录签发 JWT；④ `/rbac/authorization` 权限聚合；⑤ 发布中心应用列表；⑥ 小马 SSE 对话（`event: answer`）；⑦ 前端（`8080/login` 200）；⑧ 告警接入 → 归一 → 查询（`P1`）；⑨ 接入映射向导推断与试跑（不落库）；⑩ 噪声转静默草案命中计算；⑪ 节假日批量导入与清理；⑫ 编排并发组加速比实测（对比串行 `duration_ms` 与非连续并发组 `400` 校验）；⑬ 调度器任务列表与待审批队列。

> 两个已修的坑：① 网关会剥掉前缀——`/alert/health` 转发成 `/health`，所以 ZebraAlert / ZebraJob
> 的 `rewrite` 写成前缀本身（`/alert`、`/job`），否则经网关全 404；② Windows/MSYS 下 curl 传中文
> JSON 会 400，验收脚本统一用 ASCII 摘要。

## 🏗️ 架构（演示栈实际拓扑）

```text
                             浏览器
                               │  http://127.0.0.1:8080
                        ┌──────▼──────┐
                        │  demo-web   │ nginx：托管前端 + 反代 API 前缀
                        └──────┬──────┘
                               │ /rbac /cicd /rag /agent/api /assistant /alert /job
                        ┌──────▼──────┐
                        │demo-gateway │◄──────────────────┐ 5121 · JWT 校验 + 动态路由（30s 热加载）
                        └──┬───┬───┬──┘                   │
         ┌───────────┬─────┘   │   └─────┬─────────────┬──┼─────────┐
    ┌────▼────┐ ┌────▼─────┐ ┌─▼────────┐│        ┌────▼──▲──┐ ┌────▼─────┐
    │demo-rbac│ │demo-cicd │ │ demo-rag ││        │demo-alert│◄┤ demo-job │
    │  5122   │ │   5123   │ │   5124   ││        │   5127   ├─►   5128   │
    └────┬────┘ └──┬────┬──┘ └──┬────┬──┘│        └────┬──┬──┘ └──┬────┬──┘
         │         │    │       │    │   │             │  │       │    │
         │    ┌────▼─┐  │       │  ┌─▼───▼─────┐       │  │       │ ┌──▼──────┐
         │    │redis │  │       │  │ demo-stub │ 5199  │  │       │ │demo-slow│
         │    │56379 │  │       │  │  模型桩   │       │  │       │ │内网 5133│
         │    └──────┘  │       │  └─────▲─────┘       │  │       │ └─────────┘
         │              │       │        │             │  │       │
         │              │   ┌───┴────────┴───┐         │  │       │
         │              │   │ demo-agent-api │◄────────┘  │ 5125  │
         │              │   │ demo-xiaoma    │ 5126       │       │
         │              │   └───────┬────────┘            │       │
         └──────────────┴───────────┼─────────────────────┴───────┘
                                    ▼
                     ┌──────────────────────────────┐
                     │ demo-postgres :55432 (PG 16) │
                     │ 6 个业务库：zebra_rbac /     │
                     │ zebra_gateway / zebra_cicd / │
                     │ zebra_rag / zebra_alert /    │
                     │ zebra_job（+ postgres 默认库）│
                     └──────────────────────────────┘
  demo-alert (5127) 内网跨服务联动：
  • ZEBRA_ALERT_JOB_URL=http://job:5128（预案点火 <-> ZEBRA_JOB_ALERT_URL 回写告警）
  • ZEBRA_ALERT_TOPOLOGY_URL=http://agent-api:5125/api/topology（故障影响面与拓扑关联）
  • ZEBRA_ALERT_RBAC_URL=http://gateway:5121（携演示服务凭据经网关读取用户与值班信息）
```

## 🚀 快速开始

前置：各服务源码仓库在本机（演示栈会从它们取代码构建）。
默认布局 = 服务仓库与本仓库同级，`demo/up.sh` 会**自动探测并兼容**本机 PascalCase 目录名（`ZebraGateway` 等）与 GitHub 克隆的 kebab-case 目录名（`zebra-gateway` / `zebra-cicd` / `zebra-rbac` /
`zebra-rag` / `zebra-admin` / `zebra-agent` / `zebra-alert` / `zebra-job` 等）。

不一致就用环境变量指过去（建议用绝对路径，因为直接跑 `docker compose -f demo/docker-compose.demo.yml` 时相对路径会从 `demo/` 目录解析）：

```bash
export ZEBRA_SRC_ROOT="$(cd .. && pwd)"          # 服务仓库所在目录（默认与本仓库同级）
export ZEBRA_AGENT_ROOT="$(cd ../zebra-agent && pwd)"
```

起栈（约 1 分钟到全 healthy；首次要构建镜像）：

```bash
bash demo/up.sh
```

打开 <http://127.0.0.1:8080>，用 **admin / demo-admin-2026** 登录。

验收（13 段断言：`5121–5127 /health` + `5128 /job/health` + `slow:5133/hook` / 无 token `401` 拦截 / 登录 / 权限 / 发布中心 / 小马 / 前端 / 告警链路 / 接入向导 / 噪声静默 /
节假日批量 / 编排并发组加速比与 `400` 校验 / 调度任务与待审批队列）：

```bash
bash demo/verify.sh
```

清理（会删演示库数据卷）：

```bash
docker compose -p zebrademo -f demo/docker-compose.demo.yml down -v
```

端口与隔离：`8080`（前端）、`5121-5126`（网关/RBAC/CICD/RAG/控制面/小马）、`5127-5128`（告警/调度）、
`5199`（桩模型）、`55432`（PG 16）、`56379`（Redis）、容器内 `5133`（`demo-slow`），全部绑 `127.0.0.1`；
容器 `demo-*`、网络 `zebrademo-net`、卷 `zebrademo-*`，**不占用**开发栈的 `4120-4128 / 4199 / 15432 / 9080 / 5000 / 18080`。

细节在 [`demo/README.md`](demo/README.md)：13 个常驻容器清单、6 个业务库、没有模型 key 怎么跑、改前端怎么重新出包。
做过什么、踩过哪些坑在 [`demo/MAKING-OF.md`](demo/MAKING-OF.md)；验收输出与页面截图在 `evidence/`。

## 🌐 官网

官网独立成仓库 **ZebraWeb**（`https://github.com/ZebraOps/zebra-web`）：React 18 + Vite 6、4 个独立 HTML 多页入口、中英双语、着色黑白灰 + 安全橙点缀，线上托管于 Cloudflare Workers 静态资源（`zops.org.cn`）。

## 🗺️ 仓库地图

全平台共 **11 个公开仓库**（GitHub `ZebraOps` 组织，Apache-2.0）。按「先看懂、再跑起来、最后看细节」的顺序读：

| # | 仓库 | 职责 | 建议 |
|---|---|---|---|
| 1 | [zebraops](https://github.com/ZebraOps/zebraops) | 项目门面 + 同步演示栈 + 平台运维与开源治理总文档 | 平台总入口 |
| 2 | **zebra-demo**（本仓库） | 一键演示栈源仓（13 容器编排 / 种子 / 13 段验收） | 改演示栈从这里开始：`bash demo/up.sh` |
| 3 | [zebra-agent](https://github.com/ZebraOps/zebra-agent) | 工具面（67 契约工具 / 72 MCP 工具）、控制面 API、小马助手、架构文档 | 想知道「AI 到底做了哪些事」看这里 |
| 4 | [zebra-alert](https://github.com/ZebraOps/zebra-alert) | 告警接入与响应：归一化 / 去重 / 抑制 / 路由 / 值班 / 事件聚合 | 告警这条线的全部逻辑 |
| 5 | [zebra-job](https://github.com/ZebraOps/zebra-job) | 薄调度内核：cron / interval、多步编排、审批与风险定档 | 定时任务与自愈的执行面 |
| 6 | [zebra-rbac](https://github.com/ZebraOps/zebra-rbac) | 统一权限：组织 / 角色 / 功能点 / 数据范围 | 所有「能不能点」都归它管 |
| 7 | [zebra-cicd](https://github.com/ZebraOps/zebra-cicd) | 发布中心与基础设施（Go）：流水线、K8s 工作负载、审计 | 变更从哪里来 |
| 8 | [zebra-rag](https://github.com/ZebraOps/zebra-rag) | 知识库（FastAPI + pgvector）：文档入库、切片、混合检索 | 问答与 SOP 的底座 |
| 9 | [zebra-gateway](https://github.com/ZebraOps/zebra-gateway) | 统一网关（Go）：动态路由、JWT 校验、访问日志 | 所有流量的大门 |
| 10 | [zebra-admin](https://github.com/ZebraOps/zebra-admin) | 运维控制台（React 19 + antd 5）：黑白灰设计体系，菜单由 RBAC 驱动 | 界面在这里 |
| 11 | [zebra-web](https://github.com/ZebraOps/zebra-web) | 对外官网与系统文档（React 18 + Vite 6，4 个 HTML 入口） | 对外形象 |

**远端与 CI**：GitHub `ZebraOps` 是公开主仓（Apache-2.0），GitHub Actions 运行自动化 CI；私有 GitLab `zebra-ops` 组保留备份镜像。推送脚本见 [`zebraops/scripts/push-to-github.sh`](https://github.com/ZebraOps/zebraops/blob/main/scripts/push-to-github.sh)。

## ✅ 验收

一条命令跑完 **13 段断言**，逐条打印 OK / FAIL，**只在最后统一判退出码**：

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
- 所有口令、JWT secret、内部令牌都是演示假值，写在 compose 默认值与 `demo/.env.demo.example` 里。

## 📄 License

[Apache-2.0](./LICENSE)，署名见 [NOTICE](./NOTICE)。
