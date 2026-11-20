# 这套演示栈是怎么做出来的（过程与踩坑记录）

> 记录「从 0 到验收通过」的真实过程：每一步做了什么、失败时的原始现象、以及为什么这么修。
> 用途：下次要改这套栈、或者要把它迁到别的机器时，先看这份，别重新踩一遍。
> 验收输出原文见 `evidence/verify-output.txt`，页面证据见 `evidence/*.png`。

## 0. 起点与目标

- 起点：`F:/code/zebraops` 五个服务只能按「本机 venv + 容器混跑」的方式起来
  （见 `docs`/skill `zebraops-local-stack`），换台机器或想演示时要先理解一堆本机环境。
- 目标：`F:/code/ZebraAgent/demo/` 下**一条命令起全套**，全部容器化，
  端口 5xxx 与开发栈（4121-4126 / 15432 / 9080 / 5000 / 18080）零冲突，
  且**不需要任何模型 key**。
- 非目标：不是生产部署方案；不连接真实 Jenkins / Harbor / K8s。

## 1. 结构决策（为什么长这样）

| 决策 | 原因 |
|---|---|
| 一个 `docker-compose.demo.yml` + 8 个 Dockerfile | 服务只有两类运行形态（Go 二进制、Python uvicorn），RBAC/RAG 共用一个 `Dockerfile.python`，靠 `REQ_FILE` 区分依赖清单 |
| `demo-seed` 一次性容器 | CICD 的表由 Go 进程 `AutoMigrate` 建，Python 侧的表由 `db/*.sql` 建，**顺序**要求「表先存在、再灌数据」，用 `service_completed_successfully` 把顺序写成依赖而不是 sleep |
| 种子数据分四份 | RBAC 元数据（菜单/功能点/角色）从开发库**只读导出**；CICD 演示数据自己造；网关路由是固定 5 条；agent schema 直接挂 `../../db` 的只读卷 |
| 模型全部指向 `demo-stub` | 没有 key 也要能验证链路，且 `agent_model` 默认模型必须来自库（小马是从表里读配置的） |
| 前端镜像放预构建 `web/dist` | ZebraAdmin 的 `node_modules` 几百 MB，当 docker 上下文会把构建拖到不可接受；`build-web.sh` 负责重新出包 |
| 所有容器绑 `127.0.0.1` | 演示不需要对外，减少暴露面 |

## 2. 真实踩坑（按撞上的顺序）

### 2.1 RBAC 起不来：`relation "public.groups" does not exist`
- 现象：`python -m app.db.init_db` 退出码 0、日志只有「正在创建数据库表…」，
  紧接着灌 `01-rbac-metadata.sql` 报 `UndefinedTable`。
- 根因：`app/db/init_db.py` 只 `import engine/Base`，**没有 import 任何 model**，
  SQLAlchemy 的 metadata 是空的 → `create_all` 一条表都不建，而且不报错。
- 修法：`seed/rbac_bootstrap.py` 先 `import app.models` 再 `create_all`，并打印建表数量作为证据。

### 2.2 RBAC 起来就退：`ModuleNotFoundError: No module named 'httpx'`
- 根因：`app/core/platform_config.py` 在 **import 期**就用 httpx，但上游 `requirements.txt` 里没有
  （本机 venv 手工装过，所以本地永远不暴露）。
- 修法：`Dockerfile.python` 加 `ARG EXTRA_PKGS`，RBAC 传 `httpx==0.28.1`。上游仓库不动。

### 2.3 pip 直接 `ResolutionImpossible`（nacos-sdk-python / a2a-sdk / pydantic）
- 现象：`nacos-sdk-python 3.2.0 depends on pydantic>=2.10.4`，它拉起来的 `a2a-sdk` 又要 `pydantic>=2.11.3`，
  而 RBAC 钉死 `pydantic==2.11.1` → 无解。
- 修法：演示栈不跑 Nacos（代码里是懒加载）：
  RBAC 用仓库自带的 `requirements.local.txt`；RAG 用 `SKIP_PKGS=nacos-sdk-python` 把清单里那行剔掉。

### 2.4 RAG 容器「Up 然后 Restarting (0)」
- 根因：compose 里没写 `command`，跑的是镜像里的占位 `CMD`，进程正常退出。
- 修法：显式 `command: uvicorn app.main:app --host 0.0.0.0 --port 5124`。
  教训：**任何服务都要显式写启动命令**，别依赖镜像 CMD。

### 2.5 桩模型容器内连不上
- 根因：`tools/stub_model_server.py` 硬编码 `ThreadingHTTPServer(("127.0.0.1", 4199))`。
- 修法：`demo/stub_serve.py` 启动壳在加载时把监听地址换成 `0.0.0.0:5199`，不改上游文件。

### 2.6 小马每轮先报 `unknown_tool`
- 现象：`event: error {"reason":"unknown_tool","tool":"cicd_k8s"}`，然后才给答案。
- 两层根因：
  1. 桩里写死的工具名 `cicd_k8s` 已过期（catalog 现在拆成 `cicd_k8s_pods` / `cicd_k8s_workloads`）；
  2. 更关键：小马现在按**页面域**裁剪工具面，业务域 schema 超 12000 字符会退到最小集，
     靠 `load_tools` 按需加挂 —— 单步剧本的桩完不成「load → 再调」两步。
- 修法：演示壳默认关掉桩的固定工具调用（`DEMO_STUB_TOOLCALL=1` 可开回来看原始行为）。
  工具链路本身不靠桩证明，用带 token 的 `/cicd/api/applications` 直接验。

### 2.7 `seed` 卡在等 `zebra_gateway.service_routes`
- 现象：`[seed] 等待超时：zebra_gateway.service_routes 一直没出现`，随后 `demo-seed` 退出 1。
- 根因（自己写的死锁）：一开始给 `gateway` 加了 `depends_on: seed(completed)`，
  而 seed 又在等 gateway `AutoMigrate` 出来的表 → 互相等。
- 修法：gateway 只依赖 postgres + rbac；seed 等表出现后写路由；
  网关的 `RouteReloadInterval=30s` 会自动把新路由加载进来。这条是**设计缺陷**，不是环境问题。

### 2.8 `docker compose ... build` 偶发 `invalid output path: GetFileAttributesEx F:\f\code\...`
- 现象：镜像其实已经打完（日志里有 `naming to docker.io/library/...`），但 compose 在收尾时报这个错并中断，
  容器没被重建。
- 判据：`docker images --format '{{.CreatedAt}}'` 有新时间戳，但 `docker ps` 里还是旧容器。
- 稳定绕过：`docker build -f <Dockerfile> -t <tag> <context>` 直接打，再
  `docker compose ... up -d --no-build --force-recreate <svc>`。
- 这是本机 MSYS 路径拼接的已知毛病，别在它上面耗时间。

### 2.9 `golang:1.24` 拉不动
- 现象：`102MB` 的层约 `0.15MB/s`，8 分钟只下了两个层。
- 修法：`Dockerfile.gateway` 的 `FROM` 参数化成 `ARG GO_IMAGE`（默认仍是 1.24，满足约束），
  compose 里覆盖成同源的 `golang:1.25`（网关 `go.mod` 要求 1.24.6，1.25 满足）；
  CICD 因 `go.mod` 要求 `1.25.0`，必须用 1.25。

### 2.10 小马落消息 500：`column "usage" of relation "agent_message" does not exist`
- 根因：开发库里有些列是直接 `ALTER` 加的、没留迁移文件（`agent_message.usage` 就是一例）。
  容器是干净库，`db/*.sql` 建出来的表没有这列。
- 修法：`seed/05-schema-patches.sql`，全部 `ADD COLUMN IF NOT EXISTS`，可重复执行。

### 2.11 验证脚本自己骗人两次
- `curl -d '{"message":"中文…"}'` 在 git-bash 里按本地代码页编码 → 服务端 400 `error parsing the body`。
  改成用 Python `urllib` 发 UTF-8 JSON。
- 第 5 步先用「不带 token」的请求拿状态码 → 永远 401，看着像接口坏了。
  改成带 token 验 200，并单独用不带 token 的请求验「401 是预期的鉴权行为」。

## 3. 怎么从头复现一遍

```bash
# 0) 干净状态（会删演示库数据卷）
docker compose -p zebrademo -f demo/docker-compose.demo.yml down -v

# 1) 起全套（首次要拉基础镜像 + 构建 6 个镜像）
bash demo/up.sh            # 构建 + 起（等价于 build 全部镜像 + up -d）

# 2) 等 demo-seed 退出 0（它会自检 environments=3 / applications=3 / 模型=1 / 路由=5）
docker ps -a --filter name=demo-seed

# 3) 一条命令验收
bash demo/verify.sh
```

判据（缺一不可）：10 个容器 `Up (healthy)`、`demo-seed Exited (0)`、
`verify.sh` 输出 `验收全部通过`、`http://127.0.0.1:8080` 能用 admin 登录并看到 3 条演示应用。

## 4. 已知边界

- 不连真 Jenkins / Harbor / K8s：发布类操作会明确报错，不会静默成功。
- 桩 embedding 只反映字面重合（所以 `MIN_SCORE=0.2`），不能拿它评检索质量。
- 前端是预构建产物，改前端要 `build-web.sh` + 重建 web。
- `demo-seed` 是一次性容器，`docker ps` 里看不到它，这是设计。
- 演示数据是造的元数据，不指向真实仓库（README 里也写了「跑不了真发布」）。
