# 错误约定与错误码

## 1. 统一约定

- 响应体（信封服务）：`{ "code": <string|number>, "message": <string>, "data": ... }`
- HTTP 状态码语义为主，`code` 用于业务细分。
- 错误信息面向使用者：说清"哪里错、怎么修"，不抛堆栈。

| HTTP | 含义 | 常见原因 |
|---|---|---|
| 400 | 参数错误 | 缺字段、类型不对、DSN/参数格式错 |
| 401 | 未认证 | 无/失效 token、`SECRET_KEY` 不一致、ingest 缺 `X-Alert-Token` |
| 403 | 无权限 | 功能点未登记 / 角色无权限；或 **CORS 白名单**不含该 Origin（响应体可能为空） |
| 404 | 不存在 | 路由未配置、rewrite 写错（多/少剥前缀） |
| 409 | 冲突 | 并发互斥（同应用×环境已在发布）、换班时段重叠 |
| 422 | 校验失败 | FastAPI 请求体校验（含 `params[hours]` 这类误包） |
| 429 | 限流 | RAG 查询/入库限流、告警批量超限 |
| 500 | 内部错误 | 未捕获异常、脏数据导致序列化失败 |
| 502/504 | 上游问题 | 反代目标不可达/超时 |

## 2. 网关特有的"空 body 403"

浏览器换端口后非 GET 请求 403 且响应体为空 —— 是 **CORS** 不是权限。网关 CORS 白名单在 `main.go` 硬编码，把端口加进白名单或换回白名单端口。

## 3. 各服务错误码

各服务详细错误码见本仓 `docs/errors.md`：

- [ZebraGateway](../../zebra-gateway/docs/errors.md)（含 `/admin/*` 管理接口错误表）
- [ZebraCICD](../../zebra-cicd/docs/errors.md)
- [ZebraRBAC](../../zebra-rbac/docs/errors.md)
- [ZebraRAG](../../zebra-rag/docs/errors.md)
- [ZebraAlert](../../zebra-alert/docs/errors.md)
- [ZebraJob](../../zebra-job/docs/errors.md)
- [ZebraAgent](../../zebra-agent/docs/errors.md)

## 4. AI 工具面的"业务性拒绝"

工具调用可能返回非 HTTP 层面的"拒绝"，需与错误区分：

| 返回 | 含义 |
|---|---|
| `pending_approval` + `approval_id` | 写操作已建审批单，等待人工批准后携 id 重调 |
| `refused`（RAG 问答） | 知识库无相关内容，拒答而非报错 |
| `skipped`（告警/渠道） | 策略生效（静默/冷却/抖动），不是失败 |
| `unverifiable` | 动作无法回查验证，已登记原因 |
