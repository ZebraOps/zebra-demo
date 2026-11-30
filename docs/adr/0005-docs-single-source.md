# ADR-0005：平台文档统一在 zebra-ops

- 状态：Accepted
- 日期：2026-11

## 背景
10 个仓库文档曾各自为政：编号混乱、信息过时、跨仓内容重复漂移。

## 决策
- 全平台**文档规划与跨仓通用文档**放 `zebra-ops/docs/`（单一真源）。
- 各仓放**本仓** README / schema / configuration / SECURITY / CONTRIBUTING（短版，指回总纲）。
- 对外核心文档中英双语。

## 备选方案
- 各仓各自维护全部文档：重复、易漂移。否决。

## 后果
- 有索引（DOCS-PLAN）、易维护、对外有统一入口。
- 代价：新增/移动文档要同步 DOCS-PLAN 索引与 README 导航。
