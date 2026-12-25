# 架构决策记录（ADR）

记录影响面较大的技术与产品决策：**为什么这样做**，以及代价。新决策复制 `template.md`，编号递增。

## 索引
| # | 决策 | 状态 |
|---|---|---|
| 0001 | 单入口网关 + on-behalf-of 授权 | Accepted |
| 0002 | AI 工具面由路由契约生成 | Accepted |
| 0003 | 写操作五步闭环（dry-run→审批→执行→验证→回滚） | Accepted |
| 0004 | 数据库迁移策略（Alembic vs AutoMigrate） | Accepted |
| 0005 | 平台文档统一在 `zebraops`（单一真源 + 各仓短版） | Accepted |

## 何时写 ADR
- 架构选型、接口契约、许可证/商标、迁移策略、安全模型等影响长期或跨仓的决策。
- 一次决策一个文件；被推翻时标注 Superseded by ADR-xxxx，不删历史。
