# API 参考索引

ZebraOps 所有外部请求经网关（ZebraGateway）统一入口，网关做 JWT 校验与功能点鉴权后，自身直接处理网关管理路由或按动态路由表重写前缀反代到各服务。本文件汇总各服务的 API 文档入口、前缀重写规则、鉴权与错误约定。

## 统一入口与前缀重写

| 前缀 | 转发到 | `rewrite` 映射 | 服务与职责 |
|---|---|---|---|
| `/admin` | ZebraGateway :4121（网关内置） | —（网关自身处理，不转发） | 网关动态路由、免登白名单、请求访问日志管理 API |
| `/rbac` | ZebraRBAC :4122 | `/rbac` → `/api` | 身份、组织、角色、菜单与权限点 |
| `/cicd` | ZebraCICD :4123 | `/cicd` → `""` | 发布中心、发版守卫、K8s 集群与主机 |
| `/rag` | ZebraRAG :4124 | `/rag` → `/api` | 知识库、切片、混合检索与质量评测 |
| `/agent/api` | agent_api :4125 | `/agent/api` → `/api` | AI 控制面（事件/三合一审批/审计/拓扑/设置/账单/爆炸半径/复盘/标准预案） |
| `/assistant` | 小马 :4126 | `/assistant` → `""` | 内置小马对话助手（SSE） |
| `/alert` | ZebraAlert :4127 | `/alert` → `/alert` | 告警接入、归一、降噪、值班与预案点火 |
| `/job` | ZebraJob :4128 | `/job` → `/job` | 定时调度、多步并发编排与审批 |

> 网关默认先剥掉匹配的 `prefix` 再拼接 `rewrite`：例如 `/rbac/users` 转发至 `ZebraRBAC` 的 `/api/users`；而 `ZebraAlert` / `ZebraJob` 自身路由已带 `/alert`、`/job` 前缀，因此 `rewrite` 必须显式写回 `/alert`、`/job`，否则经网关会 404。

## 各服务 API 文档

| 服务 | 文档形式 | 入口 |
|---|---|---|
| ZebraRBAC | OpenAPI（FastAPI） | 直连服务端口 `http://<rbac>:4122/docs`（注：`/rbac/*` 会被网关重写为 `/api/*`，不可经网关 `/rbac/docs` 访问） |
| ZebraRAG | OpenAPI（FastAPI） | `http://<rag>:4124/openapi.json`、`http://<rag>:4124/docs` |
| ZebraAlert | OpenAPI（FastAPI） | `http://<alert>:4127/docs` |
| ZebraJob | OpenAPI（FastAPI） | `http://<job>:4128/docs` |
| agent_api（AI 控制面） | OpenAPI（FastAPI） | `http://<agent>:4125/docs` |
| 小马助手（assistant） | OpenAPI（FastAPI） | `http://<xiaoma>:4126/docs` |
| ZebraGateway | Swagger（swaggo） | `http://<gateway>:4121/swagger/index.html` |
| ZebraCICD | Swagger（swaggo，`swag init` 生成） | `http://<cicd>:4123/docs` |

各 Go 服务改接口注释后需 `swag init --parseDependency --parseInternal` 重新生成。

## 鉴权

- 登录 `POST /rbac/login/access-token` 获取 JWT，请求带 `Authorization: Bearer <token>`。
- 网关按「功能点（method + uri）」判定；无权限点 = 拒绝（403），不是置灰。
- AI 工具面的调用走 **on-behalf-of JWT**（发起人身份），权限 = 发起人权限 ∩ 角色能力绑定 ∩ 工具上限。见 [`zebra-agent/docs/AI-NATIVE.md`](https://github.com/ZebraOps/zebra-agent/blob/main/docs/AI-NATIVE.md)。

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

AI 可调用的动作不是手写的，而是从网关路由契约（[`contracts/routes_actual.yaml`](https://github.com/ZebraOps/zebra-agent/blob/main/contracts/routes_actual.yaml)，共 **367 条业务路由**：`cicd 177 / rbac 93 / alert 63 / gateway 17 / job 17`）自动生成的 [`tools/catalog.yaml`](https://github.com/ZebraOps/zebra-agent/blob/main/tools/catalog.yaml)：

- **契约工具与动作**：**67 个契约工具**（按 `risk_max`：`read 21 / write 12 / destructive 34`）/ **338 个暴露动作**（`read 159 / write 131 / destructive 48` → **179 个非只读动作**；另有 29 条内部/高敏路由豁免排除）。
- **MCP Server 注册工具**：**72 个 MCP 工具**（`67` 个契约工具 + `4` 个控制面工具 + `1` 个 `rag_query`；只读熔断或只读模式下暴露 `65` 个契约工具 / `70` 个 MCP 工具）。
- **写操作后置验证规则**：**149 条自动生成基线规则**（`strong 112 / medium 15 / weak 22`，弱验证封顶 `<= 25`）+ **30 条显式声明不可验证** = **179 个非只读动作全覆盖**（未覆盖 `0`）；运行时三文件合并去重后生效规则共 **154 条**。

**改了接口必须重生成 catalog 并同步**，否则模型看不到新能力——见 [`zebra-agent/README.md`](https://github.com/ZebraOps/zebra-agent/blob/main/README.md)「改了接口之后：工具目录要跟着更新」。
