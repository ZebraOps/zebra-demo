# ZebraOps 演示栈（一条命令起全套）

一套**与本机开发栈完全隔离**的 ZebraOps 演示环境：网关 + RBAC + 发布中心 + 知识库 +
AI 控制面 + 小马助手 + 告警中心 + 调度内核 + 桩模型 + 慢端点演练靶 + 前端 + PG 16 + Redis 7，
共 **13 个常驻容器 + 1 个一次性 `demo-seed` 种子容器**，宿主端口统一 `5xxx`（前端 `8080`），不需要任何模型 API key。

```bash
bash demo/up.sh            # 构建 + 起栈 + 灌种子数据（等价于 build 全部镜像 + up -d）
```

打开 <http://127.0.0.1:8080> ，用 **admin / demo-admin-2026** 登录。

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
| agent_api（AI 控制面） | 5125 | `demo-agent-api` | 事件 / 审批 / 审计 / 平台设置 |
| 小马助手 | 5126 | `demo-xiaoma` | SSE 对话 runtime + MCP 工具调用 |
| ZebraAlert | 5127 | `demo-alert` | 告警接入 / 归一化 / 降噪 / 值班 / 预案点火 |
| ZebraJob | 5128 | `demo-job` | 定时与多步编排：条件、验证、并发组、人工审批 |
| 桩模型 | 5199 | `demo-stub` | OpenAI 兼容桩，无需外部 API key |
| 慢端点演练靶 | —（容器内 5133） | `demo-slow` | 仅在容器内网暴露，供编排步骤超时重试与指数退避实验 |
| PostgreSQL 16（pgvector） | 55432 | `demo-postgres` | 6 个业务库（`zebra_rbac` / `zebra_gateway` / `zebra_cicd` / `zebra_rag` / `zebra_alert` / `zebra_job`，AI 控制面表在 `zebra_cicd` 内）+ 默认 `postgres` 库（实例共 7 库） |
| Redis 7 | 56379 | `demo-redis` | CICD 异步任务队列与缓存 |

一次性任务：`demo-seed` 容器在各服务建完表后灌入演示数据并正常退出（`Exited (0)`），
这是**设计如此**，不是崩溃。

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

* RBAC 的菜单 / 功能点 / 组件 / 角色：从开发基线**只读导出**（`demo/seed/01-rbac-metadata.sql`），
  不含任何真实用户与口令，所以页面菜单是完整的。
* CICD 的环境 / 语言 / 云商 / 镜像仓库 / 项目 / 应用 / 模板 / 三条发布任务：**造的演示数据**
  （`demo/seed/02-cicd-demo.sql`），指向占位仓库与 registry，跑不了真发布。
* admin 账号由容器启动时用 `ZEBRA_ADMIN_PASSWORD` 现建（bcrypt），口令不出现在 SQL 里。

## 验收（13 段断言）

```bash
bash demo/verify.sh            # 13 段断言：health / 登录 / 权限 / 发布中心 / 小马 / 前端 /
                               #           告警链路 / 接入向导 / 噪声静默 / 节假日批量 / 并发组与重试 / 调度状态
python scripts/demo_flow.py    # 故事线演练：接入 → 降噪 → 并发编排（--keep 保留数据）
```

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
