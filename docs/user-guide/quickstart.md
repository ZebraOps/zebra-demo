# 快速开始（用户视角）

想先看看 ZebraOps 长什么样、跑通一次完整链路，**不需要任何模型 API key**——演示栈用容器内的桩模型代替真实大模型。

## 一条命令起整套

前置：Docker（含 Compose v2）、`bash`，以及各服务源码仓库在本机（演示栈从它们取代码构建；布局见 [`demo/README.md`](../../demo/README.md)）。

```bash
bash demo/up.sh        # 构建镜像 + 起栈 + 灌演示数据（首次约几分钟，之后约 1 分钟到全 healthy）
```

打开 <http://127.0.0.1:8080>，用 **admin / demo-admin-2026** 登录（假值，仅本地演示）。

## 验收

```bash
bash demo/verify.sh    # 逐条跑：各服务健康 / 登录 / 权限 / 发布中心数据 / 控制面 / 小马 / 前端
```

## 能看到什么

| 入口 | 你可以做什么 |
|---|---|
| 首页（值班视角） | 近 24h 告警趋势、待处理事件 |
| 告警处置 | 告警中心、处置预案、任务调度、接入映射、通知路由 |
| 智能运维 | 事件中心、审批中心、能力管理、模型配置、记忆、MCP |
| 知识库 | 文档入库、检索问答、召回调试 |
| 发布中心 | 项目/应用/环境/模板、发布任务与回滚 |
| 基础设施 | 容器集群、主机、代码仓库、镜像仓库、云厂商、操作审计 |
| 小马助手 | 右上角机器人图标，全局可召唤对话 |

## 停掉 / 清理

```bash
bash demo/stop.sh                                     # 停止
docker compose -p zebrademo -f demo/docker-compose.demo.yml down -v   # 停止并删演示库数据卷
```

## 重要边界

- 演示栈**不连**真实的 Jenkins / Harbor / K8s，发布类操作会明确报错而不是静默成功。
- 模型是**桩**：embedding 只反映字面重合，不能用来评估检索质量。
- 演示数据（项目/应用/任务）是造的；所有口令、密钥都是假值——**禁止对外暴露该栈**。

## 接下来

- 想改源码：见各仓库 README（[仓库地图](../../README.md#-仓库地图)）。
- 想部署到自己的环境：见 `docs/operations/deploy.md`、`zebra-agent/docs/OPERATIONS.md`。
- 想了解 AI 能力边界：见 `zebra-agent/docs/AI-NATIVE.md`。
