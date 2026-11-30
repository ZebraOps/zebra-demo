# 版本与发布约定

## 1. 语义化版本（SemVer）

各仓库独立版本，遵循 [SemVer](https://semver.org/lang/zh-CN/)：`MAJOR.MINOR.PATCH`

- **MAJOR**：不兼容的接口/行为变更（Breaking）。
- **MINOR**：向后兼容的新功能。
- **PATCH**：向后兼容的修复。

`0.y.z` 阶段 API 可能变动，但仍应在 CHANGELOG 标注 Breaking。

## 2. 变更日志（CHANGELOG）

每个仓库维护 `CHANGELOG.md`（[Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 格式）：

- 开发中的改动进 `## [Unreleased]` 的 `Added / Changed / Deprecated / Removed / Fixed / Security`。
- 发版时把 `[Unreleased]` 归档到 `## [x.y.z] - YYYY-MM-DD`，并留新的空 `[Unreleased]`。
- **接口/行为破坏性变更必须单独醒目标注**（Breaking）。

## 3. 发布流程

```text
1) 确认 CHANGELOG 的 [Unreleased] 已整理
2) 版本号提升（按 SemVer）+ 更新 CHANGELOG（Unreleased → x.y.z）
3) 打 tag：vX.Y.Z（Annotated tag）
4) 通过 CI 检查（构建/测试，见各仓 .gitlab-ci.yml）
5) 产出 Release（GitLab/GitHub Release + Release Notes）
6) 通知：更新 ROADMAP / 相关文档
```

## 4. Release Notes

面向**用户**总结（不是 git log 堆砌）：新增了什么、怎么用、升级注意事项、已知问题、以及 Breaking 变更的迁移指引。

## 5. 兼容性与联动

- 平台由 10 仓组成，接口/契约联动时建议**同批发布**，避免网关/RBAC/工具面/后端错位。
- 改了接口 → 重生成 `catalog.yaml` + 登记 RBAC 功能点（见 CONTRIBUTING）。
- RAG 换 embedding 模型属**破坏性**（需全量重建 + 可能改 `vector(N)`）。

## 6. 镜像与分发

- 私有 GitLab 为主仓（CI/Runner），GitHub 为镜像（见 `GITHUB.md`）。
- 镜像只多一个 remote，不改 origin、不重写历史。
