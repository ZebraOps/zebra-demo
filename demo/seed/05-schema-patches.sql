-- =====================================================================
-- 演示栈 schema 补丁（zebra_cicd）｜仅用于本地演示
--
-- 背景：db/*.sql 是历史增量脚本，开发库里有些列是直接 ALTER 加上去的，
-- 没有留下迁移文件（例如 agent_message.usage）。容器是干净库，
-- 缺这些列时小马会在「落一条 user 消息」处直接 500。
-- 这里把它们补齐，全部 IF NOT EXISTS，可重复执行。
-- =====================================================================
BEGIN;

-- 小马会话消息：界面要显示「↑输入 ↓输出 / 费用」，靠这一列
ALTER TABLE agent_message ADD COLUMN IF NOT EXISTS usage jsonb;

-- 会话/模型调用的计量列（assistant_cost.sql 已加，重复一次无害）
ALTER TABLE agent_model     ADD COLUMN IF NOT EXISTS cost_cache_in numeric(12,6) DEFAULT 0;
ALTER TABLE agent_model     ADD COLUMN IF NOT EXISTS peak_pricing  boolean DEFAULT false;
ALTER TABLE agent_llm_call  ADD COLUMN IF NOT EXISTS cache_hit_tokens  int DEFAULT 0;
ALTER TABLE agent_llm_call  ADD COLUMN IF NOT EXISTS cache_miss_tokens int DEFAULT 0;

COMMIT;
