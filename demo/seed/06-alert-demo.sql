-- 演示栈：告警中心的最小可信数据
--
-- 为什么单独一个文件：alert 的表由 demo-alert 启动时建（AUTOINIT），
-- 而 seed 容器比 alert 先跑，所以这份 SQL 由 seed-alert 在 alert healthy 之后再灌。
--
-- 幂等：所有演示行都带 demo: 前缀，每次先删自己再插，重复跑不会堆垃圾，
-- 也不会碰手工造的告警。
--
-- 时间全部相对 now()：演示栈停几天再起来，首页的「近 24 小时」仍然有形状。

BEGIN;

-- ── 清理上一次的演示数据（顺序按外键） ─────────────────────────────
DELETE FROM alert_events WHERE alert_id IN (SELECT id FROM alerts WHERE dedupe_key LIKE 'demo:%');
DELETE FROM alert_notifications WHERE alert_id IN (SELECT id FROM alerts WHERE dedupe_key LIKE 'demo:%');
DELETE FROM alerts WHERE dedupe_key LIKE 'demo:%';
DELETE FROM alert_incidents WHERE incident_key LIKE 'demo:%';
DELETE FROM probe_runs WHERE target_id IN (SELECT id FROM probe_targets WHERE name LIKE 'demo:%');
DELETE FROM probe_targets WHERE name LIKE 'demo:%';
DELETE FROM oncall_rotations WHERE name LIKE 'demo:%';
DELETE FROM alert_routes WHERE name LIKE 'demo:%';
DELETE FROM alert_channels WHERE name LIKE 'demo:%';
DELETE FROM alert_silences WHERE reason LIKE 'demo:%';
DELETE FROM alert_source WHERE name LIKE 'demo:%';

-- ── 告警源 ────────────────────────────────────────────────────────
INSERT INTO alert_source (name, kind, enabled) VALUES
  ('demo-alertmanager', 'alertmanager', true),
  ('demo-zabbix',       'zabbix',       true),
  ('demo-generic',      'generic',      true),
  ('demo-probe',        'probe',        true);

-- ── 告警 ──────────────────────────────────────────────────────────
-- 14 条：7 条未确认（firing + ack_at 为空）、2 条已确认、1 条静默、4 条已恢复。
-- 恢复的那几条落在 12~22 小时前，正好把「近 24 小时趋势」撑出一条曲线。
INSERT INTO alerts
  (source_id, dedupe_key, name, severity, status, service, environment, summary, description,
   labels, starts_at, ends_at, last_seen_at, repeat_count, ack_at, ack_by, silenced_until,
   created_at, updated_at, signal_kind)
VALUES
  -- P0 未确认
  ((SELECT id FROM alert_source WHERE name='demo-alertmanager'), 'demo:gw-5xx', 'APIGateway 5xx 比例超阈值', 'P0', 'firing',
   'gateway', 'prod', '网关 5xx 占比 8.4%，持续 12 分钟', '上游 pos-localserver 返回 502，错误集中在 /pos/order',
   '{"alertname":"APIGateway5xx","job":"gateway"}'::jsonb,
   now() - interval '2 hours', NULL, now() - interval '2 minutes', 12, NULL, NULL, NULL,
   now() - interval '2 hours', now() - interval '2 minutes', 'metric'),
  ((SELECT id FROM alert_source WHERE name='demo-alertmanager'), 'demo:db-pool', 'RBAC 连接池耗尽', 'P0', 'firing',
   'rbac', 'prod', '连接池使用 100%，等待队列 37', 'pool_size=20，等待超时开始出现在登录接口',
   '{"alertname":"DBPoolExhausted"}'::jsonb,
   now() - interval '41 minutes', NULL, now() - interval '1 minute', 4, NULL, NULL, NULL,
   now() - interval '41 minutes', now() - interval '1 minute', 'metric'),

  -- P1 未确认
  ((SELECT id FROM alert_source WHERE name='demo-alertmanager'), 'demo:rag-p99', 'RAG 检索 P99 升高', 'P1', 'firing',
   'rag', 'prod', 'P99 1.9s（基线 0.6s）', '向量检索走全表扫描，疑似索引未命中',
   '{"alertname":"RagLatency"}'::jsonb,
   now() - interval '33 minutes', NULL, now() - interval '3 minutes', 6, NULL, NULL, NULL,
   now() - interval '33 minutes', now() - interval '3 minutes', 'metric'),
  ((SELECT id FROM alert_source WHERE name='demo-zabbix'), 'demo:alert-lag', '告警消费延迟', 'P1', 'firing',
   'alert', 'prod', '消费队列积压 2.1 万条', 'ingest 吞吐下降，重复告警合并未生效',
   '{"alertname":"AlertLag","host":"alert-1"}'::jsonb,
   now() - interval '1 hour 5 minutes', NULL, now() - interval '4 minutes', 9, NULL, NULL, NULL,
   now() - interval '1 hour 5 minutes', now() - interval '4 minutes', 'metric'),
  ((SELECT id FROM alert_source WHERE name='demo-generic'), 'demo:job-delay', '调度任务延迟触发', 'P1', 'firing',
   'job', 'prod', 'alert.probe.tick 延迟 42s', 'Leader 选举抖动，租约续期失败一次',
   '{"alertname":"JobDelay"}'::jsonb,
   now() - interval '3 hours', NULL, now() - interval '6 minutes', 3, NULL, NULL, NULL,
   now() - interval '3 hours', now() - interval '6 minutes', 'event'),
  ((SELECT id FROM alert_source WHERE name='demo-zabbix'), 'demo:disk', '节点磁盘使用率 85%', 'P1', 'firing',
   'infra', 'prod', 'node-3 /data 85.2%', '近 7 天增长 12%，按当前速率 9 天打满',
   '{"alertname":"DiskUsage","host":"node-3"}'::jsonb,
   now() - interval '4 hours', NULL, now() - interval '9 minutes', 2, NULL, NULL, NULL,
   now() - interval '4 hours', now() - interval '9 minutes', 'metric'),
  ((SELECT id FROM alert_source WHERE name='demo-alertmanager'), 'demo:agent-timeout', 'Agent 工具调用超时率上升', 'P1', 'firing',
   'agent', 'prod', '超时率 6.3%（基线 0.4%）', 'cicd 工具面下游 5s 未返回，集中在 list 类调用',
   '{"alertname":"AgentToolTimeout"}'::jsonb,
   now() - interval '21 minutes', NULL, now() - interval '2 minutes', 5, NULL, NULL, NULL,
   now() - interval '21 minutes', now() - interval '2 minutes', 'metric'),

  -- 已确认
  ((SELECT id FROM alert_source WHERE name='demo-generic'), 'demo:cicd-queue', '发布队列堆积', 'P0', 'firing',
   'cicd', 'prod', '等待执行的发布任务 14 个', 'Jenkins 执行器被打满，已扩容 2 个节点',
   '{"alertname":"CicdQueue"}'::jsonb,
   now() - interval '5 hours', NULL, now() - interval '12 minutes', 7, now() - interval '4 hours 40 minutes', 'zhangsan', NULL,
   now() - interval '5 hours', now() - interval '12 minutes', 'event'),
  ((SELECT id FROM alert_source WHERE name='demo-zabbix'), 'demo:redis-mem', 'Redis 内存使用率 80%', 'P1', 'firing',
   'gateway', 'prod', 'used_memory 12.8G / 16G', '缓存键未设置 TTL，热点 key 膨胀',
   '{"alertname":"RedisMemory","host":"redis-1"}'::jsonb,
   now() - interval '6 hours', NULL, now() - interval '15 minutes', 3, now() - interval '5 hours', 'lisi', NULL,
   now() - interval '6 hours', now() - interval '15 minutes', 'metric'),

  -- 静默中（抖动）
  ((SELECT id FROM alert_source WHERE name='demo-probe'), 'demo:flap-slow', '慢端点响应抖动', 'P1', 'firing',
   'demo-slow', 'dev', '响应时间在 1.8s~5.2s 之间翻转', '演示用的慢端点，抖动期间已静默，避免刷屏',
   '{"alertname":"ProbeFlap"}'::jsonb,
   now() - interval '3 hours', NULL, now() - interval '5 minutes', 18, NULL, NULL, now() + interval '2 hours',
   now() - interval '3 hours', now() - interval '5 minutes', 'probe'),

  -- P2
  ((SELECT id FROM alert_source WHERE name='demo-generic'), 'demo:cert', '证书 30 天内到期', 'P2', 'firing',
   'gateway', 'prod', '*.zops.org.cn 剩余 27 天', '自动续期任务未开启',
   '{"alertname":"CertExpiry"}'::jsonb,
   now() - interval '8 hours', NULL, now() - interval '20 minutes', 1, NULL, NULL, NULL,
   now() - interval '8 hours', now() - interval '20 minutes', 'event'),
  ((SELECT id FROM alert_source WHERE name='demo-zabbix'), 'demo:inode', 'inode 使用率 70%', 'P2', 'firing',
   'infra', 'prod', 'node-3 inode 70%', '日志文件碎片多',
   '{"alertname":"InodeUsage","host":"node-3"}'::jsonb,
   now() - interval '12 hours', NULL, now() - interval '25 minutes', 1, NULL, NULL, NULL,
   now() - interval '12 hours', now() - interval '25 minutes', 'metric'),

  -- 已恢复：撑趋势
  ((SELECT id FROM alert_source WHERE name='demo-alertmanager'), 'demo:slow-query', 'MySQL 慢查询突增', 'P2', 'resolved',
   'rbac', 'prod', '慢查询 120 条/分钟', '缺索引的权限查询，已补索引',
   '{"alertname":"SlowQuery"}'::jsonb,
   now() - interval '18 hours', now() - interval '16 hours', now() - interval '16 hours', 22, NULL, NULL, NULL,
   now() - interval '18 hours', now() - interval '16 hours', 'metric'),
  ((SELECT id FROM alert_source WHERE name='demo-generic'), 'demo:release-err', '发布后错误率回升', 'P1', 'resolved',
   'cicd', 'prod', '发布 v1.4.2 后 5xx 上升', '回滚后恢复',
   '{"alertname":"PostReleaseError"}'::jsonb,
   now() - interval '22 hours', now() - interval '21 hours', now() - interval '21 hours', 2, NULL, NULL, NULL,
   now() - interval '22 hours', now() - interval '21 hours', 'event');

-- ── 事件流（时间线里能看到「谁确认、谁静默」） ────────────────────
INSERT INTO alert_events (alert_id, kind, actor, payload, at)
SELECT a.id, 'ingested', 'alertmanager', '{"demo":true}'::jsonb, a.starts_at
FROM alerts a WHERE a.dedupe_key LIKE 'demo:%';

INSERT INTO alert_events (alert_id, kind, actor, payload, at)
SELECT a.id, 'acked', a.ack_by, '{"note":"已确认，处理中"}'::jsonb, a.ack_at
FROM alerts a WHERE a.dedupe_key LIKE 'demo:%' AND a.ack_at IS NOT NULL;

INSERT INTO alert_events (alert_id, kind, actor, payload, at)
SELECT a.id, 'silenced', 'admin', '{"minutes":120,"reason":"演示抖动"}'::jsonb, now() - interval '25 minutes'
FROM alerts a WHERE a.dedupe_key = 'demo:flap-slow';

INSERT INTO alert_events (alert_id, kind, actor, payload, at)
SELECT a.id, 'resolved', 'alertmanager', '{"demo":true}'::jsonb, a.ends_at
FROM alerts a WHERE a.dedupe_key LIKE 'demo:%' AND a.ends_at IS NOT NULL;

-- ── 事件聚合：两条（一条开着、一条已收）──────────────────────────
INSERT INTO alert_incidents
  (incident_key, title, service, environment, severity, status, alert_count, open_count,
   first_seen_at, last_seen_at, closed_at, closed_by, created_at, updated_at)
VALUES
  ('demo:gateway', 'gateway 相关告警', 'gateway', 'prod', 'P0', 'open', 3, 2,
   now() - interval '6 hours', now() - interval '2 minutes', NULL, '', now() - interval '6 hours', now() - interval '2 minutes'),
  ('demo:cicd', 'cicd 相关告警', 'cicd', 'prod', 'P0', 'closed', 2, 0,
   now() - interval '23 hours', now() - interval '3 hours', now() - interval '3 hours', 'auto',
   now() - interval '23 hours', now() - interval '3 hours');

UPDATE alerts SET incident_id = (SELECT id FROM alert_incidents WHERE incident_key='demo:gateway')
WHERE dedupe_key IN ('demo:gw-5xx', 'demo:redis-mem', 'demo:cert');
UPDATE alerts SET incident_id = (SELECT id FROM alert_incidents WHERE incident_key='demo:cicd')
WHERE dedupe_key IN ('demo:cicd-queue', 'demo:release-err');

-- ── 通道与路由（只写配置，不发消息）──────────────────────────────
INSERT INTO alert_channels (name, kind, config, description, enabled) VALUES
  ('demo-feishu', 'feishu', '{"webhook":"http://stub:5199/feishu"}'::jsonb, '演示用群机器人（指向本地桩）', true),
  ('demo-log',    'log',    '{}'::jsonb, '只写日志，不打扰任何人', true);

INSERT INTO alert_routes (name, priority, matcher, channel_names, enabled) VALUES
  ('demo-p0', 10, '{"severity":"P0"}'::jsonb, '["demo-feishu"]'::jsonb, true),
  ('demo-rest', 100, '{}'::jsonb, '["demo-log"]'::jsonb, true);

-- ── 值班表（周轮换，三个人）──────────────────────────────────────
INSERT INTO oncall_rotations
  (name, members, timezone, start_date, enabled, period_hours, handoff_time, period_unit, period_count, workdays_only)
VALUES
  ('demo-oncall', '["张三","李四","王五"]'::jsonb, 'Asia/Shanghai', CURRENT_DATE - 14, true,
   168, '09:00', 'week', 1, false);

-- ── 探测目标：一个对桩服务，一个对本服务端口 ─────────────────────
INSERT INTO probe_targets
  (name, kind, config, interval_s, timeout_s, severity, consecutive_fail, consecutive_ok,
   entity_kind, entity_id, environment, enabled)
VALUES
  ('demo:stub-health', 'http', '{"url":"http://stub:5199/health"}'::jsonb, 60, 5, 'P1', 3, 2,
   'service', 'stub', 'demonstration', true),
  ('demo:alert-port', 'tcp', '{"host":"alert","port":5127}'::jsonb, 120, 3, 'P0', 2, 2,
   'service', 'alert', 'demonstration', true);

COMMIT;
