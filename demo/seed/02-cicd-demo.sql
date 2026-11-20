-- =====================================================================
-- ZebraOps 演示数据（CICD 库）｜仅用于本地演示
-- 这些是**造的元数据**，不指向真实仓库/集群，跑不了真发布。
-- 幂等：全部 ON CONFLICT DO NOTHING，可重复执行。
-- =====================================================================
BEGIN;

-- ---------------------------------------------------------------- 环境
INSERT INTO environments (id, name, description, type, status, created_at, updated_at) VALUES
  (1, '开发环境', '演示用：开发环境', 'dev',  'active', now(), now()),
  (2, '测试环境', '演示用：测试环境', 'test', 'active', now(), now()),
  (3, '生产环境', '演示用：生产环境（审批闸门只认 type=prod）', 'prod', 'active', now(), now())
ON CONFLICT (name) DO NOTHING;

-- ------------------------------------------------------------- 开发语言
INSERT INTO languages (id, name, display_name, status, sort_order, description, created_at, updated_at) VALUES
  (1, 'go',         'Go',          'active', 1, 'Go 服务', now(), now()),
  (2, 'python',     'Python',      'active', 2, 'FastAPI / uvicorn', now(), now()),
  (3, 'node',       'Node.js',     'active', 3, 'React / Vite', now(), now()),
  (4, 'java',       'Java',        'active', 4, 'Spring Boot', now(), now())
ON CONFLICT (name) DO NOTHING;

-- ------------------------------------------------------------- 云服务商
INSERT INTO cloud_providers (id, name, display_name, description, provider, region, status, created_at, updated_at) VALUES
  (1, 'demo-aliyun',  '演示阿里云', '演示用云服务商（无凭据）', 'aliyun',  'cn-hangzhou', 'active', now(), now()),
  (2, 'demo-tencent', '演示腾讯云', '演示用云服务商（无凭据）', 'tencent', 'ap-guangzhou', 'active', now(), now())
ON CONFLICT (name) DO NOTHING;

-- ------------------------------------------------------------- 镜像仓库
INSERT INTO image_repositories (id, name, url, username, password, description, pull_url, push_url, created_at, updated_at) VALUES
  (1, 'demo-registry', 'registry.demo.invalid', 'demo', NULL,
   '演示用镜像仓库占位（无凭据，推拉会失败）',
   'registry.demo.invalid', 'registry.demo.invalid', now(), now())
ON CONFLICT (name) DO NOTHING;

-- ------------------------------------------------------------- 构建模板
INSERT INTO build_templates (id, name, language, creator, dockerfile, pipeline, created_at, updated_at) VALUES
  (1, 'demo-go-build', 'go', 'admin',
   E'FROM golang:1.24 AS build\nWORKDIR /src\nCOPY . .\nRUN go build -o /out/app .\n\nFROM alpine:3.20\nCOPY --from=build /out/app /app\nENTRYPOINT ["/app"]\n',
   E'pipeline {\n  agent any\n  stages {\n    stage("Build") { steps { sh "echo demo build" } }\n  }\n}\n', now(), now()),
  (2, 'demo-python-build', 'python', 'admin',
   E'FROM python:3.11-slim\nWORKDIR /app\nCOPY requirements.txt .\nRUN pip install -r requirements.txt\nCOPY . .\nCMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]\n',
   E'pipeline {\n  agent any\n  stages {\n    stage("Build") { steps { sh "echo demo build" } }\n  }\n}\n', now(), now())
ON CONFLICT (name) DO NOTHING;

-- ------------------------------------------------------------- 部署模板
INSERT INTO deployment_templates (id, name, display_name, description, template_type, content, version, status, creator, created_at, updated_at) VALUES
  (1, 'demo-k8s-deploy', '演示 K8s 部署模板', '演示用 Deployment 模板',
   'k8s',
   E'apiVersion: apps/v1\nkind: Deployment\nmetadata:\n  name: {{ .name }}\n  namespace: {{ .namespace }}\nspec:\n  replicas: {{ .replicas | default 1 }}\n  selector:\n    matchLabels:\n      app: {{ .name }}\n  template:\n    metadata:\n      labels:\n        app: {{ .name }}\n    spec:\n      containers:\n        - name: {{ .name }}\n          image: {{ .image }}\n          ports:\n            - containerPort: {{ .port | default 8080 }}\n',
   '1.0', 'active', 'admin', now(), now())
ON CONFLICT (name) DO NOTHING;

-- ------------------------------------------------------------- 项目（仓库）
INSERT INTO repos (id, repo_number, c_name, e_name, repo_url, repo_ssh_url, repo_manager, repo_department,
                   repo_language, repo_desc, repo_deploy_type, repo_build_path, platform,
                   default_branch, created_at, updated_at) VALUES
  (1, 'DEMO-001', '演示网关服务', 'demo-gateway',  'https://gitlab.com/zebra-ops/zebra-gateway.git', NULL, 'admin', '平台组', 'go',     '演示用：网关', 'k8s', '/', 'k8s', 'main', now(), now()),
  (2, 'DEMO-002', '演示发布中心', 'demo-cicd',     'https://gitlab.com/zebra-ops/zebra-cicd.git',    NULL, 'admin', '平台组', 'go',     '演示用：发布中心', 'k8s', '/', 'k8s', 'main', now(), now()),
  (3, 'DEMO-003', '演示知识库',   'demo-rag',      'https://gitlab.com/zebra-ops/zebra-rag.git',     NULL, 'admin', '平台组', 'python', '演示用：知识库', 'k8s', '/', 'k8s', 'main', now(), now())
ON CONFLICT (c_name) DO NOTHING;

-- ------------------------------------------------------------- 应用
INSERT INTO applications (id, repo_id, c_name, e_name, listen_port, health_check_type, health_check_url,
                          description, image_name, harbor_project, created_at, updated_at) VALUES
  (1, 1, '演示网关服务', 'demo-gateway', 5121, 'http', '/health', '演示用：网关应用', 'demo-gateway', 'zebraops', now(), now()),
  (2, 2, '演示发布中心', 'demo-cicd',    5123, 'http', '/health', '演示用：发布中心', 'demo-cicd',    'zebraops', now(), now()),
  (3, 3, '演示知识库',   'demo-rag',     5124, 'http', '/health', '演示用：知识库',   'demo-rag',     'zebraops', now(), now())
ON CONFLICT DO NOTHING;

-- --------------------------------------------------- 部署配置（应用 × 环境）
INSERT INTO application_deployments (application_id, environment_id, description, build_source,
                                     build_template_id, deployment_template_id, k8s_namespace,
                                     created_at, updated_at) VALUES
  (1, 1, '演示用部署配置', 'tag', 1, 1, 'demo-dev',  now(), now()),
  (2, 1, '演示用部署配置', 'tag', 1, 1, 'demo-dev',  now(), now()),
  (3, 1, '演示用部署配置', 'tag', 2, 1, 'demo-dev',  now(), now()),
  (1, 2, '演示用部署配置', 'tag', 1, 1, 'demo-test', now(), now())
ON CONFLICT DO NOTHING;

-- ------------------------------------------------------------- 发布任务
INSERT INTO deploy_tasks (id, project_id, env_id, git_ref, image_tag, status, k8s_namespace,
                          jenkins_job_name, harbor_project, image_name, deployment_name,
                          message, operator, started_at, finished_at, created_at, updated_at) VALUES
  (1, 1, 1, 'main', 'demo-20261119-1', 'SUCCESS', 'demo-dev',
   'demo-go-build', 'zebraops', 'demo-gateway', 'demo-gateway',
   '发布成功（演示数据）', 'admin', now() - interval '40 minutes', now() - interval '37 minutes',
   now() - interval '41 minutes', now() - interval '37 minutes'),
  (2, 2, 1, 'main', 'demo-20261119-2', 'SUCCESS', 'demo-dev',
   'demo-go-build', 'zebraops', 'demo-cicd', 'demo-cicd',
   '发布成功（演示数据）', 'admin', now() - interval '25 minutes', now() - interval '22 minutes',
   now() - interval '26 minutes', now() - interval '22 minutes'),
  (3, 3, 1, 'main', 'demo-20261119-3', 'FAILED', 'demo-dev',
   'demo-python-build', 'zebraops', 'demo-rag', 'demo-rag',
   '构建失败：演示用的镜像仓库地址不可达（registry.demo.invalid）', 'admin',
   now() - interval '10 minutes', now() - interval '9 minutes',
   now() - interval '11 minutes', now() - interval '9 minutes')
ON CONFLICT (id) DO NOTHING;

-- 序列对齐（显式插了 id，不 setval 的话下一次插入会撞主键）
SELECT setval(pg_get_serial_sequence('environments', 'id'), COALESCE((SELECT MAX(id) FROM environments), 1));
SELECT setval(pg_get_serial_sequence('languages', 'id'), COALESCE((SELECT MAX(id) FROM languages), 1));
SELECT setval(pg_get_serial_sequence('cloud_providers', 'id'), COALESCE((SELECT MAX(id) FROM cloud_providers), 1));
SELECT setval(pg_get_serial_sequence('image_repositories', 'id'), COALESCE((SELECT MAX(id) FROM image_repositories), 1));
SELECT setval(pg_get_serial_sequence('build_templates', 'id'), COALESCE((SELECT MAX(id) FROM build_templates), 1));
SELECT setval(pg_get_serial_sequence('deployment_templates', 'id'), COALESCE((SELECT MAX(id) FROM deployment_templates), 1));
SELECT setval(pg_get_serial_sequence('repos', 'id'), COALESCE((SELECT MAX(id) FROM repos), 1));
SELECT setval(pg_get_serial_sequence('applications', 'id'), COALESCE((SELECT MAX(id) FROM applications), 1));
SELECT setval(pg_get_serial_sequence('deploy_tasks', 'id'), COALESCE((SELECT MAX(id) FROM deploy_tasks), 1));

COMMIT;
