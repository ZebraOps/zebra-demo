# 故障排查

按现象分类。每节：**现象 → 常见原因 → 处理**。先看 `/health` 与网关访问日志（`gateway_access_log` / `/admin/logs`），多数问题能从这两处定位。

## 一、认证与权限

**现象：登录后一会儿就 401 / 刷新 token 失败**
- `SECRET_KEY` 不一致（RBAC 签发、网关验签必须一致）。
- 网关权限缓存 TTL（默认 300s）：改了角色/权限后需等缓存过期或重启网关。
- RAG / 其他服务验签用的是同一把 `SECRET_KEY`。

**现象：改完权限不生效，最多 5 分钟才生效**
- 网关授权缓存 TTL 300s。要么等，要么重启网关。

**现象：明明登录了，接口 403**
- 该接口的功能点（method + uri）没登记 → 网关按「无权限点=拒绝」处理。到「权限管理 → 功能管理」登记并给角色授权。

## 二、网关与路由

**现象：经网关某服务全 404，直连服务却正常**
- `rewrite` 写错。ZebraAlert / ZebraJob 的路由**自带** `/alert`、`/job` 前缀，`rewrite` 要写成前缀本身（`/alert`、`/job`），否则前缀被剥两次 → 404。
- 反向：网关会剥掉前缀再转发（`/alert/health` → `/health`），确认目标服务实际路径。

**现象：本地换了前端 dev 端口，GET 正常、一保存就 403 且响应体为空**
- 网关 **CORS 白名单是硬编码的**（如 4120 / 18080 / `zebra.zops.org.cn`）。浏览器对非 GET 带 `Origin`，端口不在白名单 → gin-cors 返回 **403 空 body**。看起来像权限问题，其实是 CORS。
- 处理：换回白名单端口，或把端口加进网关白名单（`main.go`）。

**现象：加了下游但 404 / 502**
- 路由存 DB，热更新约 30s；确认 `service_routes` 有该前缀且 `enabled=true`，目标地址可达（容器内访问宿主用 `host.docker.internal`，别用 `127.0.0.1`）。

## 三、数据库与连接

**现象：服务起不来 / 报「PG 不可用」，连的是 5432**
- 本机 PG 发布在 **15432**（容器内 5432）。某些脚本（如 `daily-check.py`）会先加载 `stack.env` 再加载 `secrets.env`，缺前者会去连默认 5432。
- 处理：确认 DSN 指向 15432，且环境变量已注入。

**现象：改了平台配置没生效**
- `platform_config` 30s 热生效；确认改的是 L1 平台开关而非 L0 启动参数（后者要重启）。
- 容器读平台配置要走 `host.docker.internal:4125`，且 `ZEBRA_INTERNAL_TOKEN` 必须在 `deploy/.env`（没注入不报错，只会永远用默认值）。

## 四、模型与知识库（RAG）

**现象：小马/问答报模型错误**
- 没有模型 key 或 endpoint 填错：演示用桩（5199），生产配 `platform_config` 的 `rag.llm.*` / `rag.embedding.*`。
- RAG 与小马共用同一把模型 key（地址归一化去掉 `/v1` 后相等才统一读平台配置）。

**现象：「文档录进去了却搜不到」**
- 嵌入失败被吞（**绝不能零向量兜底**）；或阈值 `min_score`（默认 0.45）过高（演示桩要降到 0.2）。
- 换 embedding 模型后必须**全量重建向量**，维度变化要改 `vector(N)` 列。

**现象：流式问答前端报 `Unexpected token '<'`**
- 前端不能用 axios 读流，必须 `fetch + ReadableStream` 手工解 SSE；另外 dev 下 `/rag` 没配代理会被 SPA 回退成 index.html（HTTP 200）。

## 五、前端与构建

**现象：改完前端看不到效果**
- dev server（4120）是 HMR 源码，改完即生效；**`pnpm build` 只产出 dist，不影响 4120 上的页面**。验证以实际渲染为准，可 `curl http://127.0.0.1:4120/src/views/xxx.tsx` 看模块。

**现象：`tsc --noEmit` 通过但跑起来报类型错误 / 每日自检变红**
- 准绳是 **`tsc -b`**，不是 `tsc --noEmit`（项目引用模式下后者漏检查）。

**现象：`httpRaw` 用法报错 / 请求参数变成 `params[hours]`**
- 裸 JSON 服务是 `import { httpRaw as http }`；`http.get(url, params)` 的第二个参数**就是 query 本身**，再包 `{ params }` 会变成 `params[hours]=24` → 后端 422。多请求用 `Promise.allSettled`。

## 六、终端与 SSH

**现象：容器/主机 WebSocket 终端 60 秒断开**
- 转发器 `socket.create_connection(timeout=)` 的 timeout 会留在 socket 上，长连接必须 `settimeout(None)`；nginx 侧 `proxy_read_timeout`/`proxy_send_timeout` 要覆盖空闲时间（现设为 3600s）。

## 七、告警与调度

**现象：ingest 返回 401**
- 配置了 `ZEBRA_ALERT_INGEST_TOKEN` 后，所有 ingest 请求必须带 `X-Alert-Token` 头。

**现象：任务/告警重复推送或风暴**
- 告警：`repeat_minutes` 去重窗口、抖动抑制（30 分钟内翻转 ≥3 次降级）、父压子抑制。
- 调度：`misfire_policy`、`concurrency`（forbid/allow/replace）、任务级 vs 步骤级重试（步骤级只重瞬时故障）。

## 八、agent_api / 小马启动

**现象：`attempted relative import with no known parent package`**
- `agent_api` 必须**从仓库根**用 `-m uvicorn agent_api.app:app` 启动；在 `agent_api/` 目录里用 `app:app` 会失败。

## 九、文档里的数字从哪来

规模数字（工具/动作/写操作/验证规则等）以 `zebra-agent/tools/catalog.yaml` 与 `gen_verify_all.py --check` 为准；不要手改文档数字，改代码后重跑生成命令。
