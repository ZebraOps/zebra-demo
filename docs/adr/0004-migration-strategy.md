# ADR-0004：数据库迁移策略

- 状态：Accepted
- 日期：2026-11

## 背景
各服务历史迁移方式不一：有 ORM + Alembic，也有裸 SQL 启动建表、GORM AutoMigrate。生产升级难审计。

## 决策
- 有 SQLAlchemy 的（rbac/rag）：Alembic。
- alert/job（原裸 SQL）：转换为 Alembic 基线迁移，`alembic upgrade head` 取代启动建表。
- gateway/cicd（GORM）：沿用 AutoMigrate，但**升级前强制备份**（只增不减、无版本化回滚）。

## 备选方案
- 全部统一 Alembic：Go 侧要额外接工具，成本高；先保留 AutoMigrate + 严格备份。

## 后果
- Python 侧迁移可审计、可回退一步。
- 代价：Go 侧迁移仍是"启动即改表"，生产升级必须备好回滚。
