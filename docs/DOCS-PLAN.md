# ZebraOps 文档规划

> 全平台文档的**总纲**，统一在 `zebra-ops` 仓库维护。其他仓库的文档以本规划为索引，避免散、缺、过时。
> 最后更新：2026-11-30 · 适用范围：全部 10 个仓库
> **里程碑：M1（开源就绪）已完成**：SECURITY / CONTRIBUTING（总纲+各仓短版）/ CODE_OF_CONDUCT / CHANGELOG（10 仓）/ API 索引 / 快速开始。
> **里程碑：M2（可交付）已完成**：用户手册 / 部署 / 升级迁移 / 备份恢复 / 排障 / 配置参考 / 数据模型。
> **里程碑：M3（商业化）已完成**：SLO / 服务目录 / 报价 / SLA+交付清单 / 隐私 / DPA / 商标政策。
> **文档规划全部完成**：42 项清单已全部覆盖（Release Notes 为按发版填充的流程+模板）。

## 0. 为什么需要这份规划

ZebraOps 是「开源核心 + 商业服务」的专业系统。一套专业系统的文档要同时服务四类读者，缺任何一类都会在某个阶段卡住：

- **最终用户**看不懂怎么用 → 用户手册
- **运维/SRE**不知道怎么装、怎么救 → 部署/运维/升级/备份
- **外部开发者**不知道怎么参与 → CONTRIBUTING / ARCHITECTURE
- **企业客户/采购**不敢用 → SECURITY / 隐私 / SLA / 服务目录

当前已有一批高质量文档（架构、运维、RAG、测试、设计等），但**开源与商业化两端的"入口型文档"仍缺**（SECURITY、CONTRIBUTING、CHANGELOG、用户手册、SLA 等）。本规划给出全量清单、优先级、放置位置和模板骨架。

## 1. 文档分层（按读者）

| 层 | 读者 | 代表文档 | 主要目录 |
|---|---|---|---|
| L1 产品/用户 | 最终用户 | 快速开始、用户手册、FAQ、术语表 | `zebra-ops/docs/user-guide/` |
| L2 部署/运维 | SRE、交付工程师 | 部署、配置参考、Runbook、升级、备份、排障 | `zebra-ops/docs/operations/`、各仓 `docs/` |
| L3 开发 | 内部/外部开发者 | 架构、API、数据模型、开发指南、依赖拓扑 | `zebra-agent/docs/`、各仓 `docs/` |
| L4 开源协作 | 社区贡献者 | CONTRIBUTING、CODE_OF_CONDUCT、SECURITY、CHANGELOG | 各仓根 + `zebra-ops/docs/` |
| L5 商业/法务 | 客户、采购、法务 | 服务目录、SLA、隐私/DPA、商标政策 | `zebra-ops/docs/commercial/`、`legal/` |

## 2. 全量清单与现状

状态：✅ 已有 · 🟡 部分/待完善 · ❌ 缺

### L1 产品 / 用户
| # | 文档 | 位置 | 优先级 | 状态 |
|---|---|---|---|---|
| 1 | README（各仓门面） | 各仓根 | P0 | ✅ |
| 2 | 快速开始 / Quickstart | `zebra-ops/docs/user-guide/quickstart.md` | P0 | ✅ |
| 3 | 用户手册 / User Guide（按模块：告警/发布/知识库/小马…） | `zebra-ops/docs/user-guide/` | P1 | ✅（docs/user-guide/） |
| 4 | FAQ | `zebra-ops/docs/user-guide/faq.md` | P2 | ✅ |
| 5 | 术语表 Glossary | `zebra-ops/docs/glossary.md` | P2 | ✅（docs/glossary.md） |
| 6 | 错误码手册 | 各仓 `docs/errors.md`（gateway 已有表） | P2 | ✅（zebra-ops/docs/errors.md + 各仓 docs/errors.md） |

### L2 部署 / 运维
| # | 文档 | 位置 | 优先级 | 状态 |
|---|---|---|---|---|
| 7 | 部署指南（开发栈 / 演示栈 / 生产） | `zebra-ops/docs/operations/deploy.md` | P0 | ✅（operations/deploy.md） |
| 8 | 配置参考 Reference | 各仓 `docs/configuration.md` + `zebra-ops/docs/operations/config.md` | P1 | ✅（operations/config.md + 各仓 docs/configuration.md） |
| 9 | 运维 Runbook / 巡检 SOP | `zebra-ops/docs/operations/runbook.md` | P1 | ✅ |
| 10 | 升级 / 迁移指南 | `zebra-ops/docs/operations/upgrade.md` | P1 | ✅（operations/upgrade.md） |
| 11 | 备份与恢复 / 灾备 | `zebra-ops/docs/operations/backup-restore.md` | P1 | ✅（operations/backup-restore.md） |
| 12 | 故障排查 Troubleshooting | `zebra-ops/docs/operations/troubleshooting.md` | P1 | ✅（operations/troubleshooting.md） |
| 13 | 容量规划 / 性能调优 | `zebra-ops/docs/operations/capacity.md` | P2 | ✅（operations/capacity.md） |
| 14 | SLA / SLO | `zebra-ops/docs/operations/slo.md` | P1 | ✅（operations/slo.md；合同级见 commercial/sla.md） |

### L3 开发
| # | 文档 | 位置 | 优先级 | 状态 |
|---|---|---|---|---|
| 15 | 架构设计 Architecture | `zebra-agent/docs/ARCHITECTURE.md` | P0 | ✅ |
| 16 | AI Native 设计 | `zebra-agent/docs/AI-NATIVE.md` | P0 | ✅ |
| 17 | 系统地图 / 服务拓扑 | `zebra-agent/docs/SYSTEM-MAP.md` | P1 | ✅ |
| 18 | API 参考（统一索引 + 各服务 OpenAPI） | `zebra-ops/docs/api/README.md` + 各仓 swag | P0 | ✅（索引已建，各服务 swag 按需生成） |
| 19 | 数据模型 / Schema | 各仓 `docs/schema.md`（cicd 19 表、rbac 19 模型…） | P1 | ✅（data-model.md 汇总 + 各仓 docs/schema.md） |
| 20 | 开发指南 / 本地环境 | `zebra-ops/docs/development.md` | P1 | ✅（docs/development.md） |
| 21 | ADR 架构决策记录 | `zebra-agent/docs/adr/` | P2 | ✅（docs/adr/ 索引+模板+5 条） |
| 22 | 代码规范 | `zebra-ops/docs/coding-standards.md` | P2 | ✅（docs/coding-standards.md） |
| 23 | RAG 架构 | `zebra-agent/docs/RAG-ARCHITECTURE.md` | P1 | ✅ |
| 24 | 测试策略 | `zebra-agent/docs/TESTING.md` | P1 | ✅ |
| 25 | 问题登记 KNOWN-ISSUES | `zebra-agent/docs/known-issues/` | P1 | ✅ |
| 26 | 路线图 ROADMAP | `zebra-agent/docs/ROADMAP.md` | P1 | ✅ |

### L4 开源协作（**最缺**）
| # | 文档 | 位置 | 优先级 | 状态 |
|---|---|---|---|---|
| 27 | LICENSE | 各仓根（Apache-2.0） | P0 | ✅ |
| 28 | **SECURITY / 漏洞披露** | `zebra-ops/SECURITY.md` + 各仓 `SECURITY.md`（短，指总纲） | **P0** | ✅（总纲 + 各仓短版） |
| 29 | **CONTRIBUTING** | `zebra-ops/CONTRIBUTING.md` + 各仓 `CONTRIBUTING.md`（短） | **P0** | ✅（总纲 + 各仓短版） |
| 30 | **CODE_OF_CONDUCT** | `zebra-ops/CODE_OF_CONDUCT.md` | **P0** | ✅ |
| 31 | **CHANGELOG** | 各仓 `CHANGELOG.md`（Keep a Changelog 格式） | **P0** | ✅（10 仓起始版已建） |
| 32 | Release Notes | 各仓 Release 页 / `zebra-ops/docs/release-notes/` | P1 | ✅（docs/release-notes/ 流程+模板，按发版填） |
| 33 | 商标 / 品牌使用政策 TRADEMARK | `zebra-ops/TRADEMARK.md` | P1 | ✅（TRADEMARK.md） |
| 34 | 版本约定（SemVer） | `zebra-ops/docs/versioning.md` | P2 | ✅（docs/versioning.md） |
| 35 | 治理 GOVERNANCE（可选） | `zebra-ops/GOVERNANCE.md` | P2 | ✅（GOVERNANCE.md） |
| 36 | 镜像到 GitHub 说明 | `zebra-ops/docs/GITHUB.md` | P1 | ✅ |

### L5 商业 / 法务
| # | 文档 | 位置 | 优先级 | 状态 |
|---|---|---|---|---|
| 37 | 服务目录（咨询/定制/部署/支持） | `zebra-ops/docs/commercial/services.md` | P1 | ✅（commercial/services.md） |
| 38 | 报价 / 计费说明 | `zebra-ops/docs/commercial/pricing.md`（可私有） | P1 | ✅（commercial/pricing.md，建议不公开） |
| 39 | SLA 合同模板 / 交付清单 | `zebra-ops/docs/commercial/sla.md` | P2 | ✅（commercial/sla.md，模板） |
| 40 | 隐私政策 Privacy | `zebra-ops/docs/legal/privacy.md` | P1 | ✅（legal/privacy.md，模板） |
| 41 | 数据处理协议 DPA | `zebra-ops/docs/legal/dpa.md` | P2 | ✅（legal/dpa.md，模板） |
| 42 | 品牌规范 | `zebra-web/logo/README-品牌规范.md`、`zebra-admin/docs/DESIGN-v3.md` | P1 | ✅ |

## 3. 优先级定义

- **P0（开源发布前必须）**：没有它们别人不敢用 / 不会用 / 没法贡献。→ SECURITY、CONTRIBUTING、CODE_OF_CONDUCT、CHANGELOG、API 参考索引、部署指南、快速开始。
- **P1（商业化 / 上规模前）**：企业客户与交付会直接要。→ 用户手册、升级迁移、备份恢复、排障、SLO、配置参考、数据模型、服务目录、隐私政策、商标政策。
- **P2（完善）**：FAQ、术语表、ADR、代码规范、治理、DPA、容量规划。

## 4. 优先级 P0 模板骨架

### 4.1 SECURITY.md（放 `zebra-ops/SECURITY.md`，各仓放短版指向它）
```
# Security Policy
- 支持的版本（Supported Versions 表）
- 如何报告漏洞（邮箱 / 私密 issue；不要公开提 issue）
- 响应流程与时限（收到→确认→修复→披露 的时间预期）
- 范围（Scope：哪些属于安全范围）
- 安全最佳实践（部署方必读：改默认口令、密钥管理、网络隔离）
- 已知安全设计（引用 AI-NATIVE 的 on-behalf-of / 审批闸门）
```

### 4.2 CONTRIBUTING.md（放 `zebra-ops/CONTRIBUTING.md`）
```
# Contributing
- 行为准则链接
- 如何提问 / 报 bug（issue 模板要点）
- 如何提 PR：分支、commit 规范、必须过的检查（tsc -b / pytest / go test）
- 开发环境：见 docs/development.md
- 代码风格：见 docs/coding-standards.md
- 提交前自检清单（测试、文档、CHANGELOG 条目）
- 多仓协作约定（改接口要同步 catalog / 权限点）
```

### 4.3 CODE_OF_CONDUCT.md（`zebra-ops/CODE_OF_CONDUCT.md`）
```
- 采用 Contributor Covenant v2.1（直接引用/嵌入）
- 适用范围、期望行为、不可接受行为
- 举报渠道与处理
```

### 4.4 CHANGELOG.md（**每个仓**一份，Keep a Changelog + SemVer）
```
# Changelog
## [Unreleased]
### Added / Changed / Fixed / Removed / Security
## [x.y.z] - YYYY-MM-DD
...
规则：只记用户可感知变化；接口变更必须单列 Breaking Changes
```

### 4.5 部署指南 / 快速开始（`zebra-ops/docs/operations/deploy.md` + `user-guide/quickstart.md`）
```
- 三种形态：一键演示栈(demo) / 本地开发栈 / 生产部署
- 前置依赖、端口、资源要求
- 分步：基础设施→服务→前端→初始化管理员
- 验收清单
- 常见部署问题
```

### 4.6 API 参考索引（`zebra-ops/docs/api/README.md`）
```
- 各服务 OpenAPI/Swagger 地址与生成方式（cicd/gateway swag，rag openapi，alert/job FastAPI /docs）
- 统一网关入口前缀（/rbac /cicd /rag /alert /job /agent/api）
- 鉴权：Bearer JWT + 权限点规则
- 错误码统一约定
- 与 AI 工具面的关系（catalog.yaml 由契约生成）
```

## 5. 优先级 P1 模板骨架（要点）

- **用户手册**：按菜单模块分章（总览/告警处置/智能运维/知识库/发布中心/基础设施/平台管理），每章「能做什么 + 操作步骤 + 截图」，面向非开发者。
- **升级/迁移**：版本兼容矩阵、升级步骤、数据迁移脚本、回滚方式、Breaking changes。
- **备份/恢复**：需备份什么（PG 各库 / 配置 / 密钥）、备份频率、恢复步骤、演练记录。
- **排障**：现象→可能原因→排查命令→处理；按服务分节。
- **SLO**：可用性/延迟目标、SLI 定义、度量口径、告警阈值。
- **配置参考**：每服务配置项表（默认值/作用/影响/是否热生效）。
- **数据模型**：各库表结构、ER 关系、迁移历史（rbac 17 步 alembic 等）。
- **服务目录**：咨询/定制/部署/支持四类的交付项、周期、报价区间（可与官网对齐）。
- **隐私政策 / 商标**：采集哪些数据、留存、共享；商标与品牌使用规则（已部分在品牌规范）。

## 6. 文档规范

- **格式**：全部 Markdown；每份顶部一句定位 + 最后更新时间。
- **中英**：核心对外文档（README、用户手册、SECURITY、快速开始）中英双语；内部/运维/商业文档以中文为主。
- **单一真源**：跨仓通用内容放 `zebra-ops/docs/`，各仓用短文件引用，避免多处重复后不一致。
- **与版本绑定**：CHANGELOG 随发版更新；升级指南标注适用版本。
- **更新触发点**：接口/配置/端口/权限点变更时，必须同步 API/配置/术语相关文档；发版必须补 CHANGELOG 与 Release Notes。

## 7. 落地里程碑

| 里程碑 | 内容 | 目标 |
|---|---|---|
| **M1 开源就绪** | SECURITY / CONTRIBUTING / CODE_OF_CONDUCT（zebra-ops）+ 各仓 CHANGELOG 起始版 + API 索引 + 统一快速开始 | 可以公开仓库、接受外部贡献 |
| **M2 可交付** | 用户手册 + 部署指南(生产) + 升级迁移 + 备份恢复 + 排障 + 配置参考 + 数据模型 | 可对外交付私有化部署 |
| **M3 商业化** | SLO + 服务目录/报价 + 隐私政策 + 商标政策 + 交付清单 | 可签企业合同、报价 |

建议顺序：先 M1（成本低、解锁开源），再滚动补 M2。M3 与商业节奏同步。

## 8. 维护

- 本文件是全平台文档索引，新增/移动文档时同步更新第 2 节表格。
- 各仓 PR 若涉及接口/配置/权限变更，需同时更新对应文档（见 CONTRIBUTING 的自检清单）。
- 每季度核对一次"状态"列，清理过时文档。
