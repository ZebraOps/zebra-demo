# ZebraDemo — ZebraOps One-Command Demo Stack (Source Repo)

English | [中文](./README.md)

This repository (`zebra-demo`) is the **orchestration source repository** for the ZebraOps one-command demo stack: Docker Compose definitions, Dockerfiles, seed data, and the 13-section acceptance suite. Its `demo/` directory is synced into the platform front-door repository [`zebraops`](https://github.com/ZebraOps/zebraops).

- Want to explore the platform or demo it to a colleague? Jump to [Quick start](#-quick-start). No model API key is required.
- Want to modify service logic? See the [repository map](#️-repository-map); this repository holds no business service code.

> Business code is **not here**. This repo holds only orchestration (Compose / Dockerfile / seed data / verification script) and demo documentation; images build from the sibling service repositories.

<!-- zebra-platform-map: identical in all 11 repos; change one, change them all -->
> **ZebraOps platform map (11 public repos, Apache-2.0).** Website <https://zops.org.cn> · Docs <https://zops.org.cn/docs> · One-command full demo: [zebraops](https://github.com/ZebraOps/zebraops) (source: [ZebraDemo](https://github.com/ZebraOps/zebra-demo))

| Repo / Service | Responsibility | Port |
| --- | --- | --- |
| [ZebraGateway](https://github.com/ZebraOps/zebra-gateway) | Single entry: JWT auth, dynamic routes, allowlist, access log | 4121 |
| [ZebraRBAC](https://github.com/ZebraOps/zebra-rbac) | Users, departments, roles, permission points, menu tree | 4122 |
| [ZebraCICD](https://github.com/ZebraOps/zebra-cicd) | Applications, builds, releases, K8s clusters and hosts | 4123 |
| [ZebraRAG](https://github.com/ZebraOps/zebra-rag) | Knowledge base, chunking, retrieval, evaluation | 4124 |
| [ZebraAgent](https://github.com/ZebraOps/zebra-agent) | Agent control plane, MCP tool surface, XiaoMa assistant | 4125 / 4126 |
| [ZebraAlert](https://github.com/ZebraOps/zebra-alert) | Alert ingest, normalize, noise control, on-call, incidents | 4127 |
| [ZebraJob](https://github.com/ZebraOps/zebra-job) | Scheduler kernel, multi-step orchestration, approvals, retries | 4128 |
| [ZebraAdmin](https://github.com/ZebraOps/zebra-admin) | Web console (React, the only frontend) | 4120 |
| [ZebraWeb](https://github.com/ZebraOps/zebra-web) | Public website & system docs (static multi-page, bilingual) | — |
| [**ZebraDemo**](https://github.com/ZebraOps/zebra-demo) | One-command demo stack source (13 containers, seed, acceptance) | 8080 (demo) |
| [zebraops](https://github.com/ZebraOps/zebraops) | Project front door, operations & governance docs, synced demo stack | — |

[![ci](https://github.com/ZebraOps/zebra-demo/actions/workflows/ci.yml/badge.svg)](https://github.com/ZebraOps/zebra-demo/actions/workflows/ci.yml)

## 🧭 What ZebraOps is

ZebraOps is an integrated operations platform for DevOps and SRE teams. It puts permissions, release and deployment, infrastructure, the knowledge base, alerting, scheduling, the AI assistant and audit behind a single entry point, and constrains every AI-initiated action with RBAC, human approval, post-write verification and rollback.

| Capability | In one sentence | Service |
|---|---|---|
| Permissions | Organizations, positions, roles, menus, function points (authorized by `method + uri`), project- and collection-scoped data permissions | ZebraRBAC |
| Single entry | Dynamic routing, JWT validation, allow-lists, per-request access logs (30 days read / 180 days write, archived before deletion) | ZebraGateway |
| Release center | Repository → application → templates → environment → release task, with preflight, DryRun, snapshots and diff, rollback and a production approval gate | ZebraCICD |
| Infrastructure | Kubernetes cluster/workload workbench, Linux nodes, container terminal, image registries, Git servers | ZebraCICD |
| Knowledge base | Ingestion → structured chunking → hybrid vector + keyword retrieval → rerank → cited answers, versions and rollback (28 business endpoints) | ZebraRAG |
| AI tool surface | 287 routes → 270 actions / 46 contract tools (`read 13 / write 8 / destructive 25`; MCP adds 4 control-plane + 1 `rag_query` = 51); writes require approval, verification and rollback | ZebraAgent (MCP) |
| Xiaoma assistant | Built-in chat assistant that reads real data, calls tools, returns confirmation cards for writes, and connects external MCP servers | ZebraAgent (assistant) |
| Governance | Global logs, hot-reloaded platform settings (`platform_config`, 30 items), audit replay, incident and approval centers | ZebraAgent (agent_api) + ZebraAdmin |
| Alerting | Alert intake/normalization/dedup/suppression/routing/on-call/aggregation — triggers, never executes remediation | ZebraAlert |
| Scheduling | Thin scheduler kernel: cron/interval, multi-step orchestration (with parallel groups), approval, risk grading and exponential backoff | ZebraJob |
| Console | React 19 + antd 5 admin UI (7 top-level menu groups / 46 page menu items (58 menu nodes total) / 52 page routes (76 route definitions total)) | ZebraAdmin |
| Website | React 18 + Vite 6, 4 standalone HTML entries, bilingual, hosted on Cloudflare Workers static assets | ZebraWeb |

**On "AI"**: the model-backed parts are the knowledge-base LLM (RAG) and the Xiaoma assistant. The tool surface is deterministic code invoked over MCP by an external harness; the platform makes no autonomous judgments. The demo stub proves the wiring, not model quality.

> Scale figures are the `2026-12` measured baseline (source `zebra-agent/docs/CAPABILITY-PLAN.md`):
> 287 business routes → 270 actions / 46 contract tools (51 MCP tools total) / 144 writes / 126 verification rules (`strong 47 / medium 13 / weak 66`) + 18 declared unverifiable = 144 (0 uncovered).

## 📦 What the demo stack contains

**Thirteen long-running containers plus one one-shot `demo-seed` container**, every host port bound to `127.0.0.1` in the `5xxx` range, fully isolated from the development stack:

| Container | Port | Role |
|---|---|---|
| `demo-web` | 8080 | Frontend (prebuilt bundle + nginx) |
| `demo-gateway` | 5121 | The only API entry |
| `demo-rbac` / `demo-cicd` / `demo-rag` / `demo-agent-api` / `demo-xiaoma` / `demo-stub` | 5122–5126 / 5199 | RBAC, release center, knowledge base, control plane, Xiaoma + model stub |
| `demo-alert` | 5127 | Alert intake / governance / correlation / notification / runbook triggering |
| `demo-job` | 5128 | Scheduler: conditions, verification, human approval (seeds standard platform jobs on boot) |
| `demo-slow` | — (container network only, 5133) | In-network slow endpoint target for step timeout, retry and exponential backoff verification |
| `demo-postgres` / `demo-redis` | 55432 / 56379 | PostgreSQL 16 (6 business databases + default `postgres`, 7 total) + Redis 7 |

```bash
bash demo/verify.sh          # 13 assertion sections; exits 0 only when all pass, cleans up test rows
python scripts/demo_flow.py  # 5-minute storyline: ingest → noise reduction → parallel orchestration (--keep to inspect UI)
```

`demo/verify.sh` runs **13 assertion sections** end to end: service `/health` (5121–5128 all 200), login & RBAC permissions, release-center data, Xiaoma SSE chat, frontend (`8080/login` 200), alert pipeline, field-mapping wizard, noise-to-silence drafts, holiday batch scheduling, parallel orchestration groups with slow-endpoint retries, and scheduler status.

> Two fixed pitfalls: ① the gateway strips its prefix — `/alert/health` is forwarded as `/health`, so ZebraAlert/ZebraJob `rewrite` is the prefix itself (`/alert`, `/job`), otherwise every proxied call is a 404; ② on Windows/MSYS, curl with Chinese JSON returns 400, so the verification script uses ASCII summaries.

## 🏗️ Topology

```text
                             browser
                               │  http://127.0.0.1:8080
                        ┌──────▼──────┐
                        │  demo-web   │ nginx: serves frontend + proxies API prefixes
                        └──────┬──────┘
                               │ /rbac /cicd /rag /agent/api /assistant /alert /job
                        ┌──────▼──────┐
                        │demo-gateway │ 5121 · JWT validation + dynamic routes (30s hot reload)
                        └──┬───┬───┬──┘
         ┌───────────┬─────┘   │   └─────┬─────────────┬────────────┐
    ┌────▼────┐ ┌────▼─────┐ ┌─▼────────┐│        ┌────▼─────┐ ┌────▼─────┐
    │demo-rbac│ │demo-cicd │ │ demo-rag ││        │demo-alert│ │ demo-job │
    │  5122   │ │   5123   │ │   5124   ││        │   5127   │ │   5128   │
    └────┬────┘ └──┬────┬──┘ └──┬────┬──┘│        └────┬─────┘ └──┬────┬──┘
         │         │    │       │    │   │             │          │    │
         │    ┌────▼─┐  │       │  ┌─▼───▼─────┐       │          │ ┌──▼──────┐
         │    │redis │  │       │  │ demo-stub │ 5199  │          │ │demo-slow│
         │    │56379 │  │       │  │model stub │       │          │ │in-net   │
         │    └──────┘  │       │  └─────▲─────┘       │          │ │  5133   │
         │              │       │        │             │          │ └─────────┘
         │              │   ┌───┴────────┴───┐         │          │
         │              │   │ demo-agent-api │ 5125    │          │
         │              │   │ demo-xiaoma    │ 5126    │          │
         │              │   └───────┬────────┘         │          │
         └──────────────┴───────────┼──────────────────┴──────────┘
                                    ▼
                     ┌──────────────────────────────┐
                     │ demo-postgres :55432 (PG 16) │
                     │ 6 business DBs: zebra_rbac / │
                     │ zebra_gateway / zebra_cicd / │
                     │ zebra_rag / zebra_alert /    │
                     │ zebra_job (+ postgres DB)    │
                     └──────────────────────────────┘
```

## 🚀 Quick start

Prerequisites: the service source repositories on the same machine (the demo builds from them).
Default layout = the service repos are siblings of this repo (`zebra-gateway` / `zebra-cicd` / `zebra-rbac` / `zebra-rag` / `zebra-admin` / `zebra-agent` / `zebra-alert` / `zebra-job` …).

If your layout differs, point at it with absolute paths (Compose resolves relative paths in `docker-compose.demo.yml` from `demo/`):

```bash
export ZEBRA_SRC_ROOT="$(cd .. && pwd)"          # directory holding the service repos (default: sibling of this repo)
export ZEBRA_AGENT_ROOT="$(cd ../zebra-agent && pwd)"
```

Bring the stack up (about 1 minute to all-healthy; first run builds images):

```bash
bash demo/up.sh
```

Open <http://127.0.0.1:8080> and log in as **admin / demo-admin-2026**.

Verify (**13 assertion sections**: health / login / permissions / release-center data / Xiaoma SSE / frontend / alert pipeline / mapping wizard / noise silence / holiday batch / parallel group & retry / scheduler status):

```bash
bash demo/verify.sh
```

Tear down (also drops the demo database volumes):

```bash
docker compose -p zebrademo -f demo/docker-compose.demo.yml down -v
```

Ports and isolation: `8080` (frontend), `5121-5126` (gateway/RBAC/CICD/RAG/control-plane/Xiaoma), `5127-5128` (alert/scheduler), `5199` (stub model), `55432` (PG 16), `56379` (Redis), in-network `5133` (`demo-slow`), all bound to `127.0.0.1`; containers `demo-*`, network `zebrademo-net`, volumes `zebrademo-*` — **never touching** the development stack on `4120-4128 / 4199 / 15432 / 9080 / 5000 / 18080`.

Details in [`demo/README.md`](demo/README.md): 13-container table, 6 business databases, running without a model key, and rebuilding the frontend. What was done and pitfalls are in [`demo/MAKING-OF.md`](demo/MAKING-OF.md); verification output and screenshots are in `evidence/`.

## 🌐 Website

The public website is a separate repository, **ZebraWeb** (`https://github.com/ZebraOps/zebra-web`): React 18 + Vite 6, 4 standalone HTML entries, bilingual, hosted on Cloudflare Workers static assets (`zops.org.cn`).

## 🗺️ Repository map

Eleven public repositories under the GitHub `ZebraOps` organization (Apache-2.0):

| # | Repository | Responsibility | Start here |
|---|---|---|---|
| 1 | [zebraops](https://github.com/ZebraOps/zebraops) | Project front door + synced demo stack + operations & governance docs | Platform entry point |
| 2 | **zebra-demo** (this repo) | One-command demo stack source (13 containers / seed / 13-section acceptance) | `bash demo/up.sh` |
| 3 | [zebra-agent](https://github.com/ZebraOps/zebra-agent) | Tool surface (46 contract / 51 MCP tools), control-plane API, Xiaoma assistant, architecture docs | "What does the AI actually do" |
| 4 | [zebra-alert](https://github.com/ZebraOps/zebra-alert) | Alert intake and response: normalization / dedup / suppression / routing / on-call / aggregation | The alert pipeline |
| 5 | [zebra-job](https://github.com/ZebraOps/zebra-job) | Thin scheduler: cron / interval, multi-step orchestration, approval and risk grading | Scheduled tasks & remediation execution |
| 6 | [zebra-rbac](https://github.com/ZebraOps/zebra-rbac) | Unified permissions: organizations / roles / function points / data scopes | Everything "can I click it" goes through here |
| 7 | [zebra-cicd](https://github.com/ZebraOps/zebra-cicd) | Release center and infrastructure (Go): pipelines, K8s workloads, audit | Where changes come from |
| 8 | [zebra-rag](https://github.com/ZebraOps/zebra-rag) | Knowledge base (FastAPI + pgvector): ingestion, chunking, hybrid retrieval | The Q&A and SOP foundation |
| 9 | [zebra-gateway](https://github.com/ZebraOps/zebra-gateway) | Gateway (Go): dynamic routes, JWT validation, access logs | The door all traffic goes through |
| 10 | [zebra-admin](https://github.com/ZebraOps/zebra-admin) | Operations console (React 19 + antd 5), black-and-white design system, RBAC-driven menus | The UI |
| 11 | [zebra-web](https://github.com/ZebraOps/zebra-web) | Public website and system docs (React 18 + Vite 6, 4 HTML entries) | The public face |

GitHub `ZebraOps` is the public home (Apache-2.0) with GitHub Actions CI; a private GitLab group (`zebra-ops`) retains a backup mirror. See [`zebraops/docs/GITHUB.md`](https://github.com/ZebraOps/zebraops/blob/main/docs/GITHUB.md) for mirroring details.

## ✅ Acceptance

One command runs all **13 assertion sections**, printing `OK` / `FAIL` line by line and evaluating the exit status only after every section finishes:

```bash
bash demo/verify.sh                   # default password: demo-admin-2026
bash demo/verify.sh '<admin-passwd>'  # or pass explicitly
```

The script cleans up any temporary jobs and holiday records it creates, so repeated runs stay idempotent.

## ⚠️ Boundaries (not for production)

- The demo stack does **not** connect to a real Jenkins, Harbor or Kubernetes cluster; release actions fail explicitly instead of silently succeeding.
- The model is a stub: embeddings reflect only literal overlap, not retrieval quality.
- Demo data (projects / applications / tasks) is fabricated and points at no real repository.
- Every password, JWT secret and internal token is a demo-only value, in Compose defaults and `demo/.env.demo.example`.

## 📄 License

[Apache-2.0](./LICENSE) — attribution notices in [NOTICE](./NOTICE).
