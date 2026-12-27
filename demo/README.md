# ZebraOps 演示栈（一条命令起全套）

一套**与本机开发栈完全隔离**的 ZebraOps 演示环境：网关 + RBAC + 发布中心 + 知识库 +
AI 控制面 + 小马助手 + 告警中心 + 调度内核 + 桩模型 + 慢端点基准靶 + 前端 + PG 16 + Redis 7，
共 **13 个常驻容器 + 1 个一次性 `demo-seed` 种子容器**，宿主端口统一 `5xxx`（前端 `8080`），不需要任何模型 API key。

```bash
bash demo/up.sh            # 构建 + 起栈 + 灌种子数据（自动探测同级 PascalCase / kebab-case 源码目录）
```

打开 <http://127.0.0.1:8080> ，用 **admin / demo-admin-2026** 登录。

> `demo/up.sh` 会自动兼容同级目录的本地 PascalCase 命名（如 `ZebraGateway`、`ZebraAgent`）与 GitHub 克隆的 kebab-case 命名（如 `zebra-gateway`、`zebra-agent`），通过 `docker build --build-context` 传入源码路径，规避 Compose 相对路径与 Windows 临时文件问题；镜像已就绪时也可执行 `bash demo/up.sh --no-build` 直接起栈。

> 所有口令、JWT secret、内部令牌都是**演示专用假值**（`demo/.env.demo.example` 里可覆盖），
> 仅用于本地演示；文件里出现的每一个值都不对应任何真实环境。

## 端口与容器（13 个常驻容器 + 1 个一次性种子）

| 服务 | 宿主端口 | 容器名 | 说明 |
|---|---|---|---|
| 前端（nginx + ZebraAdmin 产物） | 8080 | `demo-web` | 登录入口，托管前端静态包并反代 API 前缀 |
| ZebraGateway | 5121 | `demo-gateway` | 唯一 API 入口，JWT 校验 + 动态路由（30s 热加载） |
| ZebraRBAC | 5122 | `demo-rbac` | 首次启动自建表 + 灌演示权限 + 建 admin |
| ZebraCICD | 5123 | `demo-cicd` | 发布中心（asynq 队列跑在 `demo-redis` 上） |
| ZebraRAG | 5124 | `demo-rag` | 知识库（embedding / LLM 均指向桩模型） |
| agent_api（AI 控制面） | 5125 | `demo-agent-api` | 事件 / 三合一审批 / 审计 / 架构拓扑 / 平台设置（35 项） |
| 小马助手 | 5126 | `demo-xiaoma` | SSE 对话 runtime + MCP 工具调用 |
| ZebraAlert | 5127 | `demo-alert` | 告警接入 / 归一化 / 降噪 / 值班 / 拓扑影响关联 / 预案点火 |
| ZebraJob | 5128 | `demo-job` | 定时与多步编排：条件、验证、并发组、人工审批（启动种入标准任务） |
| 桩模型 | 5199 | `demo-stub` | OpenAI 兼容桩，无需外部 API key |
| 慢端点基准靶 | —（容器内 5133） | `demo-slow` | `demo/slow_endpoint.py`：每次请求固定 `sleep 1.0s`（`SLOW_DELAY=1.0`）后返回 `HTTP 200 {"ok":true}`，供 `verify.sh` / `demo_flow.py` 定量测量编排并发组相比串行执行的真实加速比 |
| PostgreSQL 16（pgvector） | 55432 | `demo-postgres` | 6 个业务库（`zebra_rbac` / `zebra_gateway` / `zebra_cicd` / `zebra_rag` / `zebra_alert` / `zebra_job`，AI 控制面表在 `zebra_cicd` 内）+ 默认 `postgres` 库（实例共 7 库） |
| Redis 7 | 56379 | `demo-redis` | CICD 异步任务队列与缓存 |

一次性任务：`demo-seed` 容器在各服务建完表后灌入演示数据并正常退出（`Exited (0)`），
这是**设计如此**，不是崩溃。

### 容器内网跨服务联动（`demo-alert:5127`）

除网关统一转发外，`demo-alert` 在容器网络内注入了三条跨服务联动地址：

* `ZEBRA_ALERT_JOB_URL=http://job:5128`：命中处置预案时向 `demo-job` 点火触发编排（`demo-job` 侧通过 `ZEBRA_JOB_ALERT_URL=http://alert:5127` 回写执行结果）；
* `ZEBRA_ALERT_TOPOLOGY_URL=http://agent-api:5125/api/topology`：拉取服务依赖拓扑，用于告警详情的影响范围关联与拓扑跳转；
* `ZEBRA_ALERT_RBAC_URL=http://gateway:5121`（配合演示服务账号 `ZEBRA_ALERT_SVC_USER` / `ZEBRA_ALERT_SVC_PASSWORD`）：经网关认证读取用户与值班人员信息。

## 隔离性

* compose project 名 `zebrademo`，容器前缀 `demo-`，网络 `zebrademo-net`，
  卷 `zebrademo-pgdata` / `zebrademo-redisdata`。
* 宿主端口只用 `8080 / 5121-5128 / 5199 / 55432 / 56379`（`demo-slow` 仅容器内网 `5133`），且全部绑在 `127.0.0.1`。
* 不会碰开发栈的 `zebra-*` 容器和 `4120-4128 / 4199 / 15432 / 9080 / 5000 / 18080`。

## 没有模型 key 怎么跑

`demo-stub` 是一个 OpenAI 兼容桩（`zebra-agent` 仓内的 `zebra-agent/tools/stub_model_server.py` + 本仓 `demo/stub_serve.py`）：

* `/v1/embeddings` → 确定性「字面重合」向量（1536 维），让知识库入库与检索链路真实跑通；
* `/v1/chat/completions` → `demo/stub_serve.py` 将监听地址从 `127.0.0.1` 改为 `0.0.0.0`，并默认关闭单步硬编码工具调用（`DEMO_STUB_TOOLCALL=0`，设为 `1` 可显式打开），直接返回干净的桩回答，契合小马按页面域按需加挂工具（`load_tools`）的两步机制。

`demo/seed/04-agent-model.sql` 把 `agent_model` 的默认模型设成 `http://stub:5199/v1`，
RAG 的 `OPENAI_API_BASE` / `LLM_API_ENDPOINT` 也指向它。工具与后端接口鉴权链路在 `demo/verify.sh` 中通过携带真实 JWT 调用网关接口逐项验证。

两个必须知道的限制：

* 桩 embedding 只反映**字面重合**，不能用来评估检索质量；
* 因为分数普遍偏低，演示栈把 `MIN_SCORE` 调到 0.2（真模型时是 0.45），否则知识库问答会被拒答。

## 数据是什么

* **RBAC 权限与菜单树**（`demo/seed/01-rbac-metadata.sql`）：从开发基线只读导出的菜单 / 功能点 / 组件 / 角色，不含任何真实用户与口令；`admin` 账号由 `demo-rbac` 启动时用 `ZEBRA_ADMIN_PASSWORD` 现建（bcrypt），口令不出现在 SQL 里。
* **CICD 演示业务数据**（`demo/seed/02-cicd-demo.sql`）：造的环境 / 语言 / 云商 / 镜像仓库 / 项目 / 应用 / 模板 / 三条发布任务，指向占位仓库与 registry，跑不了真发布。
* **网关动态路由与白名单**（`demo/seed/03-gateway-routes.sql`）：写入 `zebra_gateway` 库的 7 条上游转发规则（`/rbac`、`/cicd`、`/rag`、`/agent/api`、`/assistant`、`/alert`、`/job`）与免 JWT 白名单。
* **告警与事件演示数据**（`demo/seed/06-alert-demo.sql` + `ZEBRA_ALERT_SEED_DEMO=1`）：等 `demo-alert` 建表后灌入 `zebra_alert` 的演示告警、聚合事件、值班与通知规则基线。
* **AI 控制面与小马表结构及桩模型**（只读挂载 `ZebraAgent/db/*.sql` + `demo/seed/04-agent-model.sql` + `demo/seed/05-schema-patches.sql`）：在 `zebra_cicd` 库内初始化会话、审计、审批、事件、记忆、技能、MCP 与设置表，将默认模型指向 `http://stub:5199/v1` 并幂等补齐历史增量列。
* **调度标准任务**（`ZEBRA_JOB_SEED_DEMO=1`）：`demo-job` 启动时自动幂等种入平台标准定时与多步编排演示任务。

## 验收（13 段断言）

```bash
bash demo/verify.sh            # 13 段断言全部跑完统一判退出码，写入的临时任务与节假日自动清理
python scripts/demo_flow.py    # 故事线演练：接入 → 降噪 → 并发编排（--keep 保留数据）
```

`demo/verify.sh` 逐段验证以下 **13 项**：

1. **各服务健康检查**：`5121–5127` 的 `/health`、`5128` 的 `/job/health` 以及容器内网 `slow:5133/hook` 全部返回 `200`；
2. **网关未认证拦截**：不带 token 请求 `/cicd/api/applications` 期望返回 `401`；
3. **登录签发 token**：`POST /rbac/login/access-token` 拿到有效 JWT；
4. **RBAC 权限聚合**：`/rbac/authorization` 返回 `permissions.all = True`；
5. **发布中心业务接口**：带 JWT 请求 `/cicd/api/applications` 返回 `200`；
6. **小马助手对话**：调用 `/assistant/chat` SSE 流收到 `event: answer`；
7. **前端控制台**：`http://127.0.0.1:8080/login` 返回 `200`；
8. **告警主链路**：通用接入 → 归一化落库 → 按 ID 查回级别 `P1`；
9. **接入映射向导**：Alertmanager 样例自动推断字段与级别映射 + 试跑预览生成 2 条（全程不落库）；
10. **噪声转静默草案**：按 `labels` 试算静默草案命中条数（`matched >= 1`）；
11. **值班节假日批量导入**：批量写入 3 天节假日校验条数后自动 `DELETE` 回收；
12. **编排并发组加速比实测**：对 `http://slow:5133/hook`（单次 `1.0s`）分别跑 3 步串行（`>= 2500ms`）与 3 步同并发组（`<= 1800ms`）对比 `duration_ms` 并核验执行记录 `group=fanout` 标记，同时校验非连续同名并发组返回 `400`，最后删除临时任务；
13. **调度器与审批队列**：查询 `/job/api/jobs` 任务列表与 `/job/api/approvals?status=pending` 待审批队列。

> 做过什么、失败时什么样、为什么这么修，全在 [MAKING-OF.md](MAKING-OF.md)；
> 验收输出原文与页面截图在 `evidence/`。

手工版：

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:5121/health
TOKEN=$(curl -s -H 'Content-Type: application/json' \
  -d '{"username":"admin","password":"demo-admin-2026"}' \
  http://127.0.0.1:5121/rbac/login/access-token \
  | python -c "import sys,json;print(json.load(sys.stdin)['data']['token'])")
curl -s -H "Authorization: Bearer $TOKEN" http://127.0.0.1:5121/rbac/authorization
curl -s -H "Authorization: Bearer $TOKEN" http://127.0.0.1:5121/cicd/api/applications
```

## 改前端之后

镜像里的 `web/dist` 是**预构建产物**（不把几百 MB 的 `node_modules` 当 docker 上下文）。
改了前端代码就重新出包再重建 `web` 容器：

```bash
# 默认自动探测同级 ../ZebraAdmin 或 ../zebra-admin；也可显式指定 ADMIN_DIR
ADMIN_DIR=../zebra-admin bash demo/build-web.sh
# 直接调 docker compose 时，需传入绝对路径 ZEBRA_SRC_ROOT / ZEBRA_AGENT_ROOT（或直接跑 bash demo/up.sh）
ZEBRA_SRC_ROOT="$(cd .. && pwd)" ZEBRA_AGENT_ROOT="$(cd ../zebra-agent && pwd)" \
  docker compose -p zebrademo -f demo/docker-compose.demo.yml up -d --build web
```

`build-web.sh` 用 `VITE_API_BASE=/` 构建（同源），否则 axios 会把请求打到构建期的绝对地址。

## 清理

```bash
docker compose -p zebrademo -f demo/docker-compose.demo.yml down -v
```

`-v` 会删演示库的数据卷；文件都保留，下次 `up` 是一条全新环境。

## 已知限制（实测确认，不是推测）

* 演示栈**不连真 Jenkins / Harbor / K8s 集群**（地址是占位值），发布任务里的「重新发布」
  会明确报错，不会静默成功。
* 桩模型只验证链路，不体现模型能力。
* `demo-seed` 是一次性容器，`docker ps` 里看不到它（`docker ps -a` 里状态是 `Exited (0)`）。
* **前端镜像里放的是预构建的 `web/dist`**（ZebraAdmin 的 `node_modules` 有几百 MB，当 docker
  上下文会把构建拖死）。改了前端要跑 `build-web.sh` 再重建 `web`。
* **网关用 `golang:1.25` 而不是 `golang:1.24`**：本机镜像源上 1.24 tag 拉取极慢，演示优先可用性；Dockerfile 默认值仍是 1.24，镜像源正常时删掉 compose 里的 `GO_IMAGE` 覆盖即可。CICD 则**必须** 1.25（`go.mod` 要求 `1.25.0`）。
* 上游依赖清单有两处差异在镜像构建参数里处理：
  `nacos-sdk-python` 会拉 `a2a-sdk`（要求 `pydantic>=2.11.3`，与钉死版本冲突）→ 演示栈不装它；
  RBAC 的 `app/core/platform_config.py` 在 import 期用 `httpx` → 用 `EXTRA_PKGS` 补装。
* 开发库历史手工加列（如 `agent_message.usage`）由 `demo/seed/05-schema-patches.sql` 幂等补齐。
* 知识库初始是空的（0 篇文档）：桩 embedding 只反映字面重合，塞评测语料会给出误导性的相似度，
  所以没有预置文档；要验证检索链路可在页面直接上传文档。
