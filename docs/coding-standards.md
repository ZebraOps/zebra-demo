# 代码规范

各仓库技术栈不同，规范按语言分。总原则：**读起来像一个人写的**——命名一致、格式一致、错误处理一致。

## 1. 通用

- 提交信息用 Conventional Commits：`type(scope): 简述`（见 CONTRIBUTING）。
- 每个 PR 聚焦一件事；不夹带无关重构。
- 改了行为就补测试；改了对外接口就补文档 + CHANGELOG。
- 不提交密钥、`.env`、构建产物；日志脱敏（口令/token 不落明文）。

## 2. Go（zebra-gateway / zebra-cicd）

- 格式：`gofmt` / `goimports`；`go vet ./...` 通过。
- 错误：显式返回并包装（`fmt.Errorf("...: %w", err)`），不吞错；对外用统一 `{code,message}` 响应。
- 并发：共享状态用锁或 channel，注意竞态（`go test -race`）。
- 资源：DB/连接/文件用 `defer` 释放；长连接注意超时。
- 命名：包名短而清晰，不用 `util`/`common` 大杂烩。

## 3. Python（zebra-rbac / rag / alert / job / agent）

- 格式：`ruff` / `black`（行宽一致）；类型标注（`from __future__ import annotations`）。
- 依赖：用 `pyproject.toml` + `uv.lock`（本平台已统一）；不在代码里硬编码版本。
- 数据库：有 ORM 的（rbac/rag）用 SQLAlchemy + Alembic；alert/job 的裸 SQL 也走 Alembic 迁移，不新增裸建表。
- 错误：不 `except: pass`；需要吞错的必须记日志并说明原因（如"嵌入失败绝不零向量兜底"）。
- 配置：环境变量/`platform_config` 读取集中，不在业务代码里散落 `os.getenv`。

## 4. TypeScript / 前端（zebra-admin / zebra-web）

- 格式：ESLint + Prettier；**类型检查以 `tsc -b` 为准**（`--noEmit` 会漏）。
- React：函数组件 + hooks；状态用 zustand（admin）；不滥用 `any`。
- 请求层：统一走 `service/request`（信封/token 刷新/错误处理），不要各处裸 axios。
- 样式：admin 用设计 token（`zo-tokens.css`），web 用黑白灰体系；不散写魔法色值。
- 提交前：`typecheck` + `test`（admin）/ `build`（web）。

## 5. 文档

- Markdown；对外文档中英双语，内部文档中文为主。
- 单一真源：通用内容放 `zebra-ops/docs/`，各仓短文件引用。
- 见 `DOCS-PLAN.md` 与 `CONTRIBUTING.md` 的自检清单。

## 6. 安全红线

- 凭据只写不读；接口不回显明文（掩码/`has_credential`）。
- 危险操作必须走审批 + 验证 + 可回滚，不允许绕过。
- 新接口必须登记 RBAC 功能点，否则默认拒绝。
