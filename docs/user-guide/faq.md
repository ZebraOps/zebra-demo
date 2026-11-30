# 常见问题 FAQ

## 定位与许可

**Q：ZebraOps 是什么？**
A：面向 DevOps/SRE 的一体化运维平台：权限、网关、发布、基础设施、知识库、告警、调度与受治理的 AI 工具面，放在一个入口里。

**Q：开源吗？怎么商业化？**
A：核心能力 Apache-2.0 开源（Open Core）。企业落地通过专业服务（架构咨询、定制开发、私有化部署、年度支持）。见 `../commercial/services.md`。

**Q：能商用吗？**
A：代码按 Apache-2.0 可商用；但 **"ZebraOps" 名称与 Logo 的使用**另受商标政策约束（见 `../../TRADEMARK.md`）。以 ZebraOps 名义提供商业服务/再分发需授权。

## 部署与运行

**Q：没有模型 key 能跑吗？**
A：能。演示栈用桩模型（`demo-stub`），只证明链路通，不代表模型效果。生产接真实模型。

**Q：最少需要哪些东西？**
A：主机 + PostgreSQL（含 pgvector）+ Redis + 反向代理；生产再配模型额度与外部系统（GitLab/Jenkins/Harbor/K8s）。

**Q：端口冲突怎么办？**
A：各服务端口见 `../operations/deploy.md`；演示栈用 5xxx，与开发栈（4121–4128）隔离。

## 使用

**Q：为什么看不到某个菜单/按钮？**
A：菜单与按钮由 RBAC 驱动，**无权限就不渲染**（不是置灰）。找管理员在「组织/菜单权限」授权。

**Q：改了权限为什么不立即生效？**
A：网关授权缓存 TTL 默认 300 秒；等一会儿或重启网关。

**Q：小马能自己改生产吗？**
A：不能。写操作必须**人工审批**，且授权用**发起人**的权限（on-behalf-of），模型永不比操作它的人权限大。

**Q：为什么「文档录进去搜不到」？**
A：多为嵌入失败被吞、或 `min_score` 阈值过高（演示桩需降到 0.2）；换 embedding 模型要全量重建。

## 开发

**Q：想贡献代码从哪开始？**
A：见 `../../CONTRIBUTING.md` 与 `../DOCS-PLAN.md`；先读 `zebra-agent/docs/ARCHITECTURE.md`。

**Q：改了后端接口，还要做什么？**
A：要同步工具目录（`catalog.yaml` 重生成）与 RBAC 功能点，否则模型看不到、网关按无权限点拒绝。

## 安全

**Q：发现漏洞怎么报？**
A：**不要**提公开 issue，按 `../../SECURITY.md` 私密报告。

## 更多

排障见 `../operations/troubleshooting.md`；文档总览见 `../DOCS-PLAN.md`。
