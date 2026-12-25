# API 参考索引

ZebraOps 所有外部请求经网关（ZebraGateway）统一入口，网关做 JWT 校验与功能点鉴权后反代到各服务。本文件汇总各服务的 API 文档入口、鉴权与错误约定。

## 统一入口

| 前缀 | 转发到 | 服务 |
|---|---|---|
| `/rbac` | ZebraRBAC :4122 | 身份与权限 |
| `/cicd` | ZebraCICD :4123 | 发布 / K8s |
| `/rag` | ZebraRAG :4124 | 知识库 |
| `/agent/api` | agent_api :4125 | AI 控制面（事件/审批/审计/设置） |
| `/assistant` | 小马 :4126 | 对话（SSE） |
| `/alert` | ZebraAlert :4127 | 告警 |
| `/job` | ZebraJob :4128 | 调度 |

> 网关会剥掉前缀后转发（详见各服务路由自带的前缀，如 ZebraAlert/ZebraJob 路由含 `/alert`、`/job`）。

## 各服务 API 文档

| 服务 | 文档形式 | 入口 |
|---|---|---|
| ZebraRBAC | OpenAPI（FastAPI） | 启动后 `http://<rbac>/docs`（或经网关 `/rbac/...`） |
| ZebraRAG | OpenAPI（FastAPI） | `http://<rag>/openapi.json`、`/docs` |
| ZebraAlert | OpenAPI（FastAPI） | `http://<alert>/docs` |
| ZebraJob | OpenAPI（FastAPI） | `http://<job>/docs` |
| agent_api / 小马 | OpenAPI（FastAPI） | `http://<agent>:4125/docs` |
| ZebraGateway | Swagger（swaggo） | `http://<gateway>:4121/swagger/index.html` |
| ZebraCICD | Swagger（swaggo，`swag init` 生成） | `http://<cicd>:4123/docs` |

各 Go 服务改接口注释后需 `swag init --parseDependency --parseInternal` 重新生成。

## 鉴权

- 登录 `POST /rbac/login/access-token` 获取 JWT，请求带 `Authorization: Bearer <token>`。
- 网关按「功能点（method + uri）」判定；无权限点 = 拒绝（403），不是置灰。
- AI 工具面的调用走 **on-behalf-of JWT**（发起人身份），权限 = 发起人权限 ∩ 工具上限。见 [`zebra-agent/docs/AI-NATIVE.md`](https://github.com/ZebraOps/zebra-agent/blob/main/docs/AI-NATIVE.md)。

## 错误约定

| HTTP | 含义 |
|---|---|
| 400 | 请求参数错误 |
| 401 | 未认证（无/失效 token） |
| 403 | 已认证但无权限（或功能点未登记） |
| 404 | 路由/资源不存在 |
| 500 | 服务内部错误 |
| 502/504 | 上游不可用/超时 |

网关自身的错误码约定见 [`zebra-gateway/README.md`](https://github.com/ZebraOps/zebra-gateway/blob/main/README.md)「错误码」。

## 与 AI 工具面的关系

AI 可调用的动作不是手写的，而是从网关路由契约（[`contracts/routes_actual.yaml`](https://github.com/ZebraOps/zebra-agent/blob/main/contracts/routes_actual.yaml)，共 287 条业务路由）生成的 [`tools/catalog.yaml`](https://github.com/ZebraOps/zebra-agent/blob/main/tools/catalog.yaml)（当前 **46 个契约工具 / 270 个动作**；MCP Server 另注册 4 个控制面工具与 1 个 `rag_query`，共 **51 个 MCP 工具**）。**改了接口必须重生成 catalog 并同步**，否则模型看不到新能力——见 [`zebra-agent/README.md`](https://github.com/ZebraOps/zebra-agent/blob/main/README.md)「改了接口之后：工具目录要跟着更新」。
