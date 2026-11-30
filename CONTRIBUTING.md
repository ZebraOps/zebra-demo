# Contributing to ZebraOps

感谢你有兴趣参与。ZebraOps 由 10 个仓库组成（见 [README 仓库地图](./README.md#-仓库地图)），本仓库（zebra-ops）是门面与演示编排，业务代码在各服务仓库。

## 先读这些

- [行为准则](./CODE_OF_CONDUCT.md) —— 参与即视为同意。
- [文档规划](./docs/DOCS-PLAN.md) —— 每类文档放哪、现状与缺口。
- 整体架构：`zebra-agent/docs/ARCHITECTURE.md`；AI 安全模型：`zebra-agent/docs/AI-NATIVE.md`。

## 报告问题

提 issue 时请说明：**哪个仓库/服务、版本或 commit、复现步骤、期望与实际、日志或截图**。安全问题**不要**提公开 issue，走 [SECURITY.md](./SECURITY.md)。

## 提交改动（PR）

1. **从最新 `main` 开分支**，取一个描述性名字（如 `fix/gateway-prefix-match`）。
2. **提交信息**遵循 Conventional Commits：`type(scope): 简述`
   - type：`feat` / `fix` / `docs` / `refactor` / `test` / `chore` / `perf` / `build`
   - 例：`fix(gateway): 前缀按分段边界匹配，避免 /rbac 吃掉 /rbacx`
3. **必须通过的检查**（按仓库）：
   | 仓库 | 检查命令 |
   |---|---|
   | zebra-admin | `pnpm typecheck`（`tsc -b` 为准）、`pnpm test` |
   | zebra-web | `npm run build` |
   | zebra-cicd / zebra-gateway（Go） | `go build ./...`、`go test ./...` |
   | zebra-rbac / rag / alert / job / agent（Python） | `uv sync` 后 `uv run pytest` |
4. **提交前自检清单**：
   - [ ] 测试 / 构建通过
   - [ ] 改了行为就在对应仓库 `CHANGELOG.md` 的 `[Unreleased]` 里加一条
   - [ ] 改了接口 / 配置 / 端口 / 权限点，同步更新相关文档（API、配置、术语）

## 多仓协作约定（重要）

ZebraOps 是微服务体系，改动常常跨仓：

- **改后端接口**：需同步 `zebra-agent` 的工具目录（`tools/catalog.yaml` 由契约生成）与 RBAC 功能点，否则模型看不到新能力、网关会按「无权限点=拒绝」处理。见 `zebra-agent` README「改了接口之后」。
- **改权限点**：新接口必须登记功能点（method + uri）。
- **改配置项**：平台级开关走 `platform_config`，并在代码读取处与文档同步。

## 开源许可与署名

本项目以 Apache-2.0 开源（见 [LICENSE](./LICENSE)、[NOTICE](./NOTICE)）。提交代码即表示你同意以该许可证授权你的贡献。商标与品牌使用规则见 [TRADEMARK.md](./TRADEMARK.md)（如有）。
