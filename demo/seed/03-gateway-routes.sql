-- =====================================================================
-- ZebraOps 演示栈：网关路由 + 白名单（zebra_gateway 库）｜仅用于本地演示
-- 目标地址用 compose 里的服务名（容器内 DNS），端口是各服务的 5xxx 端口。
-- 幂等：prefix 上有唯一索引，冲突就更新。
-- =====================================================================
BEGIN;

INSERT INTO service_routes (created_at, updated_at, prefix, target, rewrite, description, enabled) VALUES
  (now(), now(), '/rbac',      'http://rbac:5122',      '/api', 'RBAC（演示）',              true),
  (now(), now(), '/cicd',      'http://cicd:5123',      '',     '发布中心（演示）',          true),
  (now(), now(), '/rag',       'http://rag:5124',       '/api', '知识库（演示）',            true),
  (now(), now(), '/agent/api', 'http://agent-api:5125', '/api', 'AI 控制面（演示）',         true),
  (now(), now(), '/assistant', 'http://xiaoma:5126',    '',     '小马助手（演示）',          true),
  -- rewrite 写回前缀本身：ZebraAlert / ZebraJob 的路由自带 /alert、/job 前缀，
  -- 网关默认会把前缀剥掉（/alert/health -> /health），必须显式写回，否则全是 404。
  (now(), now(), '/alert',     'http://alert:5127',     '/alert', '告警平台（演示）',        true),
  (now(), now(), '/job',       'http://job:5128',       '/job',   '任务调度（演示）',        true)
ON CONFLICT (prefix) DO UPDATE
  SET target = EXCLUDED.target,
      rewrite = EXCLUDED.rewrite,
      description = EXCLUDED.description,
      enabled = EXCLUDED.enabled,
      updated_at = now();

-- 白名单：登录、健康检查、Swagger 资源不需要 JWT。
-- /rbac/authorization 与 /rbac/route/getUserRoutes 在网关侧放行，
-- 但 RBAC 侧仍然校验 JWT（前端登录后带 token 取权限）。
INSERT INTO whitelist_routes (created_at, updated_at, method, path, description) VALUES
  (now(), now(), 'GET',  '/health',                    '健康检查'),
  (now(), now(), 'GET',  '/alert/health',              '告警平台健康检查'),
  (now(), now(), 'POST', '/rbac/login/access-token',   '登录'),
  (now(), now(), 'POST', '/rbac/login/swagger-token',  'Swagger 登录'),
  (now(), now(), 'GET',  '/rbac/authorization',        '取当前用户权限（RBAC 侧校验 JWT）'),
  (now(), now(), 'GET',  '/rbac/route/getUserRoutes',  '取用户路由'),
  (now(), now(), 'GET',  '/swagger/*',                 'Swagger UI')
ON CONFLICT DO NOTHING;

COMMIT;
