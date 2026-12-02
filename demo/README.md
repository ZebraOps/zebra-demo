# ZebraOps 演示栈（一条命令起全套）

一套**与你本机开发栈完全隔离**的 ZebraOps 演示环境：网关 + RBAC + 发布中心 + 知识库 +
AI 控制面 + 小马助手 + 桩模型 + 前端 + PG + Redis，全部在容器里，端口统一 5xxx，
不需要任何模型 API key。

```bash
bash demo/up.sh            # 构建 + 起（等价于 build 全部镜像 + up -d）
```

打开 <http://127.0.0.1:8080> ，用 **admin / demo-admin-2026** 登录。

> 所有口令、JWT secret、内部令牌都是**演示专用假值**（`.env.demo.example` 里可覆盖），
> 仅用于本地演示；文件里出现的每一个值都不对应任何真实环境。

## 端口与容器

| 服务 | 宿主端口 | 容器名 | 说明 |
|---|---|---|---|
| 前端（nginx + ZebraAdmin 产物） | 8080 | demo-web | 登录入口 |
| ZebraGateway | 5121 | demo-gateway | 唯一 API 入口，JWT 校验 + 动态路由 |
| ZebraRBAC | 5122 | demo-rbac | 首次启动自建表 + 灌演示权限 + 建 admin |
| ZebraCICD | 5123 | demo-cicd | 发布中心（asynq 队列跑在 demo-redis 上） |
| ZebraRAG | 5124 | demo-rag | 知识库（embedding/LLM 都指向桩） |
| agent_api（AI 控制面） | 5125 | demo-agent-api | 事件 / 审批 / 审计 / 平台设置 |
| 小马助手 | 5126 | demo-xiaoma | SSE 对话 |
| 桩模型 | 5199 | demo-stub | OpenAI 兼容桩，无需 key |
| PostgreSQL（pgvector） | 55432 | demo-postgres | 四个库：rbac/gateway/cicd/rag |
| Redis 7 | 56379 | demo-redis | CICD 队列 |

一次性任务：`demo-seed` 容器在 CICD 建完表后灌演示数据并退出（`Exited (0)`），
这是**设计如此**，不是崩溃。

## 隔离性

* compose project 名 `zebrademo`，容器前缀 `demo-`，网络 `zebrademo-net`，
  卷 `zebrademo-pgdata` / `zebrademo-redisdata`。
* 端口只用 8080 / 5121-5126 / 5199 / 55432 / 56379，且全部绑在 `127.0.0.1`。
* 不会碰开发栈的 `zebra-*` 容器和 4121-4126 / 15432 / 9080 / 5000 / 18080。

## 没有模型 key 怎么跑

`demo-stub` 是一个 OpenAI 兼容桩（`tools/stub_model_server.py`）：

* `/v1/embeddings` → 确定性「字面重合」向量（1536 维），知识库入库/检索链路真跑；
* `/v1/chat/completions` → 带 tools 时先吐一个 `cicd_k8s.get_pods` 的 tool_call，
  再按工具结果作答；纯文本请求直接摘一段输入当答案。

`04-agent-model.sql` 把 `agent_model` 的默认模型设成 `http://stub:5199/v1`，
RAG 的 `OPENAI_API_BASE` / `LLM_API_ENDPOINT` 也指向它。

`demo/stub_serve.py` 是演示专用的启动壳，只做两件事：把监听地址从 127.0.0.1
改成 0.0.0.0；默认**关掉**桩里写死的那个工具调用（`DEMO_STUB_TOOLCALL=1` 可打开）。
原因是桩的剧本是「先吐一个固定工具调用，再按工具结果作答」，而小马现在按页面域裁剪
工具面（业务域超过 12000 字符会退到最小集，靠 `load_tools` 按需加挂），单步桩完不成
「load → 再调」两步链路，只会先报一个 unknown_tool 事件；关掉之后小马直接给一句
桩的回答，演示看起来是干净的。工具链路本身在 `verify.sh` 第 5 条里用带 token 的
`/cicd/api/applications` 验证。


两个必须知道的限制：

* 桩 embedding 只反映**字面重合**，不能用来评估检索质量；
* 因为分数普遍偏低，演示栈把 `MIN_SCORE` 调到 0.2（真模型时是 0.45），否则知识库问答会被拒答。

## 数据是什么

* RBAC 的菜单 / 功能点 / 组件 / 角色：从本机开发库**只读导出**（`seed/01-rbac-metadata.sql`），
  不含任何用户与口令，所以页面菜单是完整的。
* CICD 的环境 / 语言 / 云商 / 镜像仓库 / 项目 / 应用 / 模板 / 三条发布任务：**造的演示数据**
  （`seed/02-cicd-demo.sql`），指向不存在的仓库与 registry，跑不了真发布。
* admin 账号由容器启动时用 `ZEBRA_ADMIN_PASSWORD` 现建（bcrypt），口令不出现在 SQL 里。

## 验收

```bash
bash demo/verify.sh            # 13 段：health / 登录 / 权限 / 发布中心 / 小马 / 前端 /
                               #       告警链路 / 接入向导 / 噪声静默 / 节假日批量 / 并发组 / 调度状态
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

镜像里的 `web/dist` 是**预构建产物**（不把几百 MB 的 node_modules 当 docker 上下文）。
改了前端代码就重新出包再重建 web：

```bash
bash demo/build-web.sh
bash demo/up.sh            # 构建 + 起（等价于 build 全部镜像 + up -d） web
```

`build-web.sh` 用 `VITE_API_BASE=/` 构建（同源），否则 axios 会把请求打到构建期的绝对地址。

## 清理

```bash
docker compose -p zebrademo -f demo/docker-compose.demo.yml down -v
```

`-v` 会删演示库的数据卷；文件都保留，下次 `up` 是一条全新环境。

## 已知限制（实测确认，不是推测）

* 演示栈**连不真 Jenkins / Harbor / K8s 集群**（地址是占位值），发布任务里的「重新发布」
  会明确报错，不会静默成功。
* 桩模型只验证链路，不体现模型能力。
* `demo-seed` 是一次性容器，`docker ps` 里看不到它（`docker ps -a` 里状态是 `Exited (0)`）。
* **小马的工具轮次会先报一次 `unknown_tool`**：`tools/stub_model_server.py` 里写死的工具名是
  `cicd_k8s`，而当前 catalog 已把它拆成 `cicd_k8s_pods` / `cicd_k8s_workloads`。
  桩会退化成「直接给答案」，所以对话仍然有 `answer` 事件；这是桩与 catalog 的漂移，不在演示栈里改。
* **前端镜像里放的是预构建的 `web/dist`**（ZebraAdmin 的 node_modules 有几百 MB，当 docker
  上下文会把构建拖死）。改了前端要跑 `build-web.sh` 再重建 web。
* **网关用 `golang:1.25` 而不是 `golang:1.24`**：本机镜像源上 1.24 这个 tag 拉取速度只有
  0.1–0.5 MB/s（实测 8 分钟只下了两个层），演示优先可用性；Dockerfile 默认值仍是 1.24，
  镜像源正常时删掉 compose 里的 `GO_IMAGE` 覆盖即可。CICD 则**必须** 1.25（go.mod 要求 1.25.0）。
* 上游依赖清单有两处缺口，镜像里用 build args 补的，没改上游仓库：
  `nacos-sdk-python` 会拉 `a2a-sdk`（要求 pydantic>=2.11.3，与钉死的 2.11.1 冲突）→ 演示栈不装它；
  RBAC 的 `app/core/platform_config.py` 在 import 期就用 `httpx`，但 requirements 里没有 → 用 `EXTRA_PKGS` 补。
* 开发库里有几列是直接 `ALTER` 加的、没留迁移文件（例如 `agent_message.usage`），
  干净库缺这些列会让小马在落消息时 500 → `seed/05-schema-patches.sql` 补齐（幂等）。
* 知识库初始是空的（0 篇文档）：桩 embedding 只反映字面重合，塞评测语料会给出误导性的相似度，
  所以没有预置文档；要看看检索链路就在页面上传一篇。
