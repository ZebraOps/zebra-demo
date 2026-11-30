# 升级 / 迁移指南

升级 ZebraOps 前**务必先备份**（见 [备份与恢复](./backup-restore.md)）。本文按「先备份 → 迁移 → 重建前端 → 重生成工具目录 → 验收 → 回滚」的顺序说明。

## 1. 版本与兼容

- 版本遵循[语义化版本](https://semver.org/lang/zh-CN/)；破坏性变更在对应仓库 `CHANGELOG.md` 的 `Breaking` / `### Changed` 中标明。
- 10 个仓库独立发版，但建议**同批升级**（接口/契约可能联动），避免网关与 RBAC、工具面与后端错位。

## 2. 各服务的数据库迁移方式（各不相同，必须分别处理）

| 服务 | 迁移方式 | 升级命令 |
|---|---|---|
| zebra-rbac | Alembic（迁移链 17 步） | `uv run alembic upgrade head` |
| zebra-rag | Alembic（1 步 + 后续版本） | `uv run alembic upgrade head` |
| zebra-alert | Alembic（已从裸 SQL 转换为基线迁移） | `uv run alembic upgrade head` |
| zebra-job | Alembic | `uv run alembic upgrade head` |
| zebra-gateway | GORM AutoMigrate（启动时自动建表/加列） | 启动即迁移；**无版本化回滚**，升级前必须备份 |
| zebra-cicd | GORM AutoMigrate（19 张表） | 同上 |
| zebra-agent | `db/*.sql` 片段（启动/初始化时执行，幂等） | 按仓 README 执行初始化脚本 |

> Gateway/CICD 用 AutoMigrate，只增不减、无法自动回退。**生产升级前务必全量备份** `zebra_gateway` / `zebra_cicd`。

## 3. 升级步骤

```text
1) 备份所有数据库 + 配置 + 密钥（见 backup-restore.md）
2) 停服务（或逐服务蓝绿）
3) 拉取新版本代码 / 镜像
4) 跑各服务数据库迁移（上表命令）
5) 重启服务；确认 /health
6) 若后端接口有变更：
    python scripts/extract_routes.py ...        # 重新抽取路由契约
    python tools/gen_catalog.py                 # 重生成 tools/catalog.yaml
    curl -X POST localhost:4126/assistant/capabilities/sync   # 同步工具面
7) 前端：重新构建 admin（pnpm build → dist）与 web，替换 nginx 静态产物
8) 验收（见 deploy.md 验收清单）
```

## 4. 接口变更的连带影响（最易漏）

改了后端接口/权限点，必须同步三处，否则出现「模型调不到 / 网关 403」：

1. **工具目录** `zebra-agent/tools/catalog.yaml`（由契约生成，见 zebra-agent README「改了接口之后」）。
2. **RBAC 功能点**：新接口须登记 `method + uri`；无权限点 = 网关按「拒绝」处理（403）。
3. **文档**：API / 配置 / 术语相关文档同步更新（见 CONTRIBUTING 自检清单）。

## 5. 回滚

- **数据库**：用升级前的备份恢复对应库（见 backup-restore.md）。Alembic 服务可 `uv run alembic downgrade -1` 回退一步（alert/job 的基线 downgrade 为空，慎用）。
- **代码/镜像**：切回上一个 tag / 镜像。
- **前端**：替换回旧 `dist`。
- 回滚后同样要确认 `/health`、登录、关键链路。

## 6. 兼容性提示

- **RAG 换 embedding 模型**：必须全量重建向量（`deploy/scripts/rebuild-embeddings.py`），且维度变化要改 `vector(N)` 列——属于破坏性变更。
- **网关路由/白名单**：存 DB，升级后以 DB 为准；首次启动仅在表为空时从 `configs.yaml` 导入。
- **字段加密密钥** `ZEBRA_FIELD_KEY`：更换会导致已存凭据无法解密，必须保持稳定。
