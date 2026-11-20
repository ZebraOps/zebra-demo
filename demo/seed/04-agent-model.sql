-- =====================================================================
-- 演示默认模型：指向容器里的桩模型（不需要任何 API key）
-- 仅用于本地演示。
-- =====================================================================
BEGIN;

INSERT INTO agent_model (provider, model, base_url, key_cipher, cost_in, cost_out, cost_cache_in,
                         max_tokens, enabled, is_default, peak_pricing)
VALUES ('stub', 'stub-model', 'http://stub:5199/v1', NULL, 0, 0, 0, 2048, true, true, false)
ON CONFLICT (provider, model) DO UPDATE
  SET base_url = EXCLUDED.base_url,
      enabled = true,
      is_default = true;

-- 只允许一个默认模型
UPDATE agent_model SET is_default = false
 WHERE provider <> 'stub' AND is_default;

COMMIT;
