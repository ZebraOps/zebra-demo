"""演示剧本：一条命令跑完「接入 → 降噪 → 编排」的故事线。

为什么要有它：
  「这平台能干什么」每次靠人现场讲，讲的人不同、版本就不同；跑一遍脚本，
  屏幕上出现的每个数字都是从活服务里长出来的，没法美化。

用法（演示栈要起着：demo/up.sh）：
    python scripts/demo_flow.py                    # 默认打 5121 网关
    python scripts/demo_flow.py --base http://127.0.0.1:8081

它会做这些事，每步都能单独读：
  1. 贴一条真实的 Alertmanager 告警样例 → 让后端推断字段映射（不落库）
  2. 保存成模板 story-am → 用模板地址接入 firing + resolved 两条
  3. 看它进没进告警列表、级别对不对
  4. 噪声榜 → 静默草案（会命中几条）→ 真发一条 60 分钟的规则级静默
  5. 建两条编排（串行 / 并发组）打同一个慢端点 → 比耗时 → 读执行明细
  6. 清理掉本轮建的模板、任务、静默

注意：脚本对「已经存在」是幂等的（同名模板/任务会覆盖或重建），可以反复跑。
"""
from __future__ import annotations

import argparse
import json
import sys
import time
import urllib.error
import urllib.request

ADMIN = "admin"
ADMIN_PASS = "demo-admin-2026"


def call(base: str, path: str, method: str = "GET", body=None, token: str | None = None):
    data = json.dumps(body).encode() if body is not None else None
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(base + path, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            raw = resp.read().decode()
            return resp.status, (json.loads(raw) if raw.strip() else {})
    except urllib.error.HTTPError as exc:
        return exc.code, {"error": exc.read().decode()[:300]}


def say(step: str, text: str = "") -> None:
    print(f"\n\033[1m{step}\033[0m {text}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", default="http://127.0.0.1:5121", help="网关地址")
    ap.add_argument("--keep", action="store_true", help="不清理（演示完留着看页面）")
    args = ap.parse_args()
    base = args.base.rstrip("/")

    st, login = call(base, "/rbac/login/access-token", "POST",
                     {"username": ADMIN, "password": ADMIN_PASS})
    tok = (login.get("data") or {}).get("token") or ""
    if not tok:
        print(f"登录失败（{st}）：{login}")
        return 1
    print(f"已登录 {base}")

    # ---------------------------------------------------------------- 1. 接入
    say("① 接一个新告警源", "贴一条真实样例，让后端推断字段（规则引擎，不是模型）")
    sample = {
        "status": "firing",
        "alerts": [
            {
                "status": "firing",
                "labels": {
                    "alertname": "StoryHighErrorRate",
                    "severity": "critical",
                    "service": "story-api",
                    "env": "prod",
                    "instance": "10.9.0.1:9100",
                },
                "annotations": {"summary": "5xx 占比 12%"},
            }
        ],
    }
    st, inf = call(base, "/alert/api/mappings/infer", "POST",
                   {"source_kind": "alertmanager", "sample": sample}, tok)
    if st != 200:
        print(f"   推断失败：{inf}")
        return 1
    fields = inf["draft"]["fields"]
    for k in ("name", "severity", "service", "environment", "entity_id"):
        if k in fields:
            print(f"   {k:12s} ← {fields[k]}")
    print(f"   级别对照        {inf['draft'].get('severity_map') or '（样例已是 P 档）'}")
    for w in inf.get("warnings", []):
        print(f"   ! {w}")

    say("② 保存模板并接入两条", "firing + resolved 走同一条模板")
    st, _ = call(base, "/alert/api/mappings", "PUT", {
        "name": "story-am",
        "description": "演示剧本用（可随时删除）",
        "source_kind": "alertmanager",
        "mapping": inf["draft"],
        "enabled": True,
    }, tok)
    if st != 200:
        print(f"   保存模板失败：{st}")
        return 1
    st, res = call(base, "/alert/api/ingest/map/story-am", "POST", sample, tok)
    ing = (res.get("results") or [{}])[0]
    print(f"   接入结果 id={ing.get('id')} 级别={ing.get('severity')} 服务={ing.get('service')}")

    sample_done = json.loads(json.dumps(sample))
    sample_done["alerts"][0]["status"] = "resolved"
    st, res2 = call(base, "/alert/api/ingest/map/story-am", "POST", sample_done, tok)
    ing2 = (res2.get("results") or [{}])[0]
    print(f"   恢复结果 action={ing2.get('action')}（同一条被关掉，不是新建）")

    # ---------------------------------------------------------------- 2. 降噪
    say("③ 它进了噪声榜", "按翻转/重复排序，找的是「该去修的规则」不是「该逐条确认的告警」")
    st, noise = call(base, "/alert/api/noise?hours=24&limit=10", token=tok)
    rows = noise.get("items") or []
    hit = next((r for r in rows if r["name"] == "StoryHighErrorRate"), None)
    if hit:
        print(f"   命中：{hit['name']} · 服务 {hit['service']} · 翻转 {hit['total_flips']} 重复 {hit['total_signals']}")
    else:
        print(f"   榜单前 {len(rows)} 条里没有它（数据太少时正常，静默草案仍可单独看）")

    say("④ 一键静默", "先算命中数，再发静默——不数就发等于闭眼按静默")
    st, draft = call(base, "/alert/api/noise/silence-draft", "POST", {
        "service": "story-api", "name": "StoryHighErrorRate", "hours": 24, "scope": "alert",
    }, tok)
    if st != 200:
        print(f"   草案失败：{draft}")
        return 1
    if draft.get("matchers"):
        print(f"   matcher：{draft['matchers']}")
        print(f"   会命中 {draft['matched']} 条（窗口内共 {draft['bucket']} 条）")
        if draft["matched"] > 0:
            st, sil = call(base, "/alert/api/silences", "POST", {
                "matchers": draft["matchers"], "minutes": 60,
                "reason": "demo_flow：演示规则级静默", "actor": ADMIN,
            }, tok)
            until = sil.get("ends_at", "")
            try:
                from datetime import datetime
                until = datetime.fromisoformat(until.replace("Z", "+00:00")).astimezone().strftime("%m-%d %H:%M")
            except Exception:  # noqa: BLE001
                until = until[:19]
            print(f"   静默已下发 id={sil.get('id')} 到期 {until}")
        else:
            print("   命中 0 条，按设计不发静默")
    else:
        print(f"   无法按规则静默：{draft.get('note')}")

    # ---------------------------------------------------------------- 3. 编排
    say("⑤ 并发编排", "3 步打同一个慢端点（各 1s）：串行 ≈3s，并发组 ≈1s")

    def job_id(name: str):
        _, data = call(base, "/job/api/jobs", token=tok)
        for it in (data.get("items") or []):
            if it.get("name") == name:
                return it.get("id")
        return None

    def drop_job(name: str):
        jid = job_id(name)
        if jid:
            call(base, f"/job/api/jobs/{jid}", "DELETE", token=tok)

    def mk_job(name: str, group: str | None):
        steps = []
        for i in range(1, 4):
            step = {"name": f"s{i}", "target": "http://slow:5133/hook", "method": "GET"}
            if group:
                step["group"] = group
            steps.append(step)
        drop_job(name)
        st, job = call(base, "/job/api/jobs", "POST", {
            "name": name, "kind": "interval", "interval_s": 86400,
            "target_type": "http", "steps": steps, "timeout_s": 30,
            "notify_alert": False,
        }, tok)
        return job if st == 201 else None

    serial = mk_job("story-serial", None)
    parallel = mk_job("story-parallel", "fan")
    if not serial or not parallel:
        print("   建任务失败（演示栈里 job 是否正常？）")
        return 1

    st, run1 = call(base, "/job/api/jobs/by-name/story-serial/run", "POST", {}, tok)
    st, run2 = call(base, "/job/api/jobs/by-name/story-parallel/run", "POST", {}, tok)
    d1, d2 = run1.get("duration_ms"), run2.get("duration_ms")
    print(f"   串行 {d1}ms / 并发 {d2}ms" + (f"（快 {d1 / d2:.1f}×）" if d1 and d2 else ""))

    st, runs = call(base, "/job/api/runs?limit=20", token=tok)
    for it in (runs.get("items") or []):
        if it.get("job_name") == "story-parallel":
            for s in ((it.get("detail") or {}).get("steps") or []):
                print(f"   第{s['index']}步 {s['step']} 组={s.get('group')} 尝试={s.get('attempts')} 耗时={s.get('duration_ms')}ms")
            break

    # ---------------------------------------------------------------- 4. 收尾
    if not args.keep:
        say("⑥ 清理", "演示数据不留在库里")
        for name in ("story-serial", "story-parallel"):
            drop_job(name)
        call(base, "/alert/api/mappings/story-am", "DELETE", token=tok)
        print("   已删除两个任务 + 模板 story-am（静默 60 分钟后自动失效）")
    else:
        print("\n--keep：模板 story-am 与两个任务留在演示栈里，页面可直接看")

    print("\n\033[32m剧本跑完。\033[0m 对应页面：/alerts 噪声 Top、/mappings 接入向导、/jobs 执行记录")
    return 0


if __name__ == "__main__":
    sys.exit(main())
