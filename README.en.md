# ZebraOps — Intelligent Operations Platform

English | [中文](./README.md)

This repository is the **front door of ZebraOps**: a project overview plus a demo stack that brings the whole platform up with one command.

- Want to see the platform or demo it to a colleague? Jump to [Quick start](#-quick-start). No model API key is required.
- Want to change the code? See the [repository map](#-repository-map); this repository implements no service logic.

> Business code is **not here**. This repo holds only orchestration (Compose / Dockerfile / seed data / verification script) and docs; images build from the sibling service repositories.

<!-- zebra-platform-map: identical in all 10 repos; change one, change them all -->
> **One service of the ZebraOps platform.** Website <https://zops.org.cn> · Docs <https://zops.org.cn/docs> · One-command full demo: [ZebraDemo](https://github.com/ZebraOps/zebra-demo)

| Service | Responsibility | Port |
| --- | --- | --- |
| [ZebraGateway](https://github.com/ZebraOps/zebra-gateway) | Single entry: JWT auth, dynamic routes, allowlist, access log | 4121 |
| [ZebraRBAC](https://github.com/ZebraOps/zebra-rbac) | Users, departments, roles, permission points, menu tree | 4122 |
| [ZebraCICD](https://github.com/ZebraOps/zebra-cicd) | Applications, builds, releases, K8s clusters and hosts | 4123 |
| [ZebraRAG](https://github.com/ZebraOps/zebra-rag) | Knowledge base, chunking, retrieval, evaluation | 4124 |
| [ZebraAgent](https://github.com/ZebraOps/zebra-agent) | Agent, MCP tool surface, XiaoMa assistant | 4125 |
| [ZebraAlert](https://github.com/ZebraOps/zebra-alert) | Alert ingest, normalize, noise control, on-call, incidents | 4127 |
| [ZebraJob](https://github.com/ZebraOps/zebra-job) | Scheduler kernel, multi-step orchestration, approvals, retries | 4128 |
| [ZebraAdmin](https://github.com/ZebraOps/zebra-admin) | Web console (React, the only frontend) | 4120 |
| [ZebraWeb](https://github.com/ZebraOps/zebra-web) | Website (static single page, bilingual) | 5173 |
| [**ZebraDemo**](https://github.com/ZebraOps/zebra-demo) | Demo stack orchestration + project overview | 8080 |

[![ci](https://github.com/ZebraOps/zebra-demo/actions/workflows/ci.yml/badge.svg)](https://github.com/ZebraOps/zebra-demo/actions/workflows/ci.yml)

## 🧭 What ZebraOps is

ZebraOps is an integrated operations platform for DevOps and SRE teams. It puts permissions, release and deployment, infrastructure, the knowledge base, the AI assistant and audit behind a single entry point, and constrains every AI-initiated action with RBAC, human approval, post-write verification and rollback.

| Capability | In one sentence | Service |
|---|---|---|
| Permissions | Organizations, positions, roles, menus, function points (authorized by `method + uri`), project- and collection-scoped data permissions | ZebraRBAC |
| Single entry | Dynamic routing, JWT validation, allow-lists, per-request access logs (30 days read / 180 days write, archived before deletion) | ZebraGateway |
| Release center | Repository → application → templates → environment → release task, with preflight, DryRun, snapshots and diff, rollback and a production approval gate | ZebraCICD |
| Infrastructure | Kubernetes cluster/workload workbench, Linux nodes, container terminal, image registries, Git servers | ZebraCICD |
| Knowledge base | Ingestion → structured chunking → hybrid vector + keyword retrieval → rerank → cited answers, versions and rollback | ZebraRAG |
| AI tool surface | 253 routes → 237 actions / 43 tools graded read/write/destructive; writes need approval, verification and a rollback path | ZebraAgent (MCP) |
| Xiaoma assistant | Built-in chat assistant that reads real data, calls tools and returns a confirmation card for writes | ZebraAgent (assistant) |
| Governance | Global logs, hot-reloaded platform settings, audit replay, incident and approval centers | ZebraAgent (agent_api) + ZebraAdmin |
| Alerting | Alert intake/normalization/dedup/suppression/routing/on-call/aggregation — triggers, never executes remediation | ZebraAlert |
| Scheduling | Thin scheduler kernel: cron/interval, multi-step orchestration, approval and risk grading | ZebraJob |
| Console | React + antd admin UI with an RBAC-driven menu | ZebraAdmin |
| Website | React + Vite, bilingual, black-and-white design | ZebraWeb |

**On "AI"**: the model-backed parts are the knowledge-base LLM (RAG) and the Xiaoma assistant. The tool surface is deterministic code invoked over MCP by an external harness; the platform makes no autonomous judgments. The demo stub proves the wiring, not model quality.

## 📦 What the demo stack contains

Twelve long-running containers plus one one-shot seed job, every port bound to `127.0.0.1`, ports in the 5xxx range, fully isolated from the development stack:

| Container | Port | Role |
|---|---|---|
| demo-web | 8080 | Frontend (prebuilt bundle + nginx) |
| demo-gateway | 5121 | The only API entry |
| demo-rbac / demo-cicd / demo-rag / demo-agent-api / demo-xiaoma / demo-stub | 5122–5126 / 5199 | Six services + model stub |
| demo-alert | 5127 | Alert intake / governance / correlation / notification / runbook triggering |
| demo-job | 5128 | Scheduler: conditions, verification, human approval (seeds three jobs on boot) |
| demo-postgres / demo-redis | 55432 / 56379 | PostgreSQL (seven databases) + Redis |

`verify.sh` covers: service `/health` (5121–5128 all 200), frontend (8080/login 200), the alert pipeline (ingest → id=N, severity P1), and the scheduler (jobs=3: probe tick / escalation scan / daily digest).

> Two fixed pitfalls: ① the gateway strips its prefix — `/alert/health` is forwarded as `/health`, so ZebraAlert/ZebraJob `rewrite` is the prefix itself (`/alert`, `/job`), otherwise every proxied call is a 404; ② on Windows/MSYS, curl with Chinese JSON returns 400, so the verification script uses ASCII summaries.

## 🏗️ Topology

```
                   browser
                     │  http://127.0.0.1:8080
              ┌──────▼──────┐
              │ demo-web    │ nginx: serves frontend + proxies API prefixes
              └──────┬──────┘
                     │ /rbac /cicd /rag /agent/api /assistant /alert /job
              ┌──────▼──────┐
              │ demo-gateway│ JWT validation + dynamic routes (DB-stored, 30s hot reload)
              └──┬───┬───┬──┘
       ┌─────────┘   │   └───────────┐
  ┌────▼────┐  ┌─────▼─────┐  ┌──────▼──────┐
  │demo-rbac│  │ demo-cicd │  │  demo-rag   │
  │  5122   │  │   5123    │  │    5124     │
  └────┬────┘  └──┬─────┬──┘  └──────┬──────┘
       │          │     │            │
       │     ┌────▼──┐  │      ┌─────▼─────┐
       │     │ redis │  │      │demo-stub  │ stub model (no key)
       │     └───────┘  │      │  5199     │
       │                │      └───────────┘
       │        ┌───────▼────────┐
       │        │ demo-agent-api │ 5125 (incidents/approval/audit/settings)
       │        │ demo-xiaoma    │ 5126 (Xiaoma chat, SSE)
       │        └───────┬────────┘
       └────────────────▼──────────┐
                  ┌────────────────┴─┐
                  │ demo-postgres     │ pgvector: rbac/gateway/cicd/rag databases
                  └───────────────────┘
```

## 🚀 Quick start

Prerequisites: the service source repositories on the same machine (the demo builds from them).
Default layout = the service repos are siblings of this repo (the sibling directory holds `zebra-gateway` / `zebra-cicd` / `zebra-rbac` / `zebra-rag` / `zebra-admin` / `zebra-agent` / `zebraalert` / `zebrajob` …).

If your layout differs, point at it:

```bash
export ZEBRA_SRC_ROOT=..          # directory holding the service repos (default: sibling of this repo)
export ZEBRA_AGENT_ROOT=../zebra-agent
```

Bring the stack up (about 1 minute to all-healthy; first run builds images):

```bash
bash demo/up.sh
```

Open <http://127.0.0.1:8080> and log in as **admin / demo-admin-2026**.

Verify (runs end to end: health / login / permissions / release-center data / control plane / Xiaoma / frontend):

```bash
bash demo/verify.sh
```

Tear down (also drops the demo database volumes):

```bash
docker compose -p zebrademo -f demo/docker-compose.demo.yml down -v
```

Ports and isolation: `8080` (frontend), `5121-5126` (gateway/RBAC/CICD/RAG/control-plane/Xiaoma), `5127-5128` (alert/scheduler), `5199` (stub model), `55432` (PG), `56379` (Redis), all bound to `127.0.0.1`; containers `demo-*`, network `zebrademo-net`, volumes `zebrademo-*` — **never touching** the development stack on 4121-4126 / 15432 / 9080 / 5000 / 18080.

Details in [`demo/README.md`](demo/README.md): port table, what the demo data is, how to run without a model key, how to rebuild the frontend. What was done and pitfalls are in [`demo/MAKING-OF.md`](demo/MAKING-OF.md); verification output and screenshots are in `evidence/`.

## 🌐 Website

The public website is a separate repository, **ZebraWeb** (`https://github.com/ZebraOps/zebra-web`): React + Vite, bilingual, black-and-white, with product screenshots from this demo environment. Brand direction and design notes live in ZebraWeb's `docs/`.

## 🗺️ Repository map

Ten repositories. Read in order — understand first, run next, detail last:

| # | Repository | Responsibility | Start here |
|---|---|---|---|
| 1 | **zebra-ops** (this repo) | Project front door + one-command demo stack (orchestration / seed / verification) | `bash demo/up.sh` |
| 2 | [zebra-agent](https://github.com/ZebraOps/zebra-agent) | Tool surface (43 MCP tools), control-plane API, Xiaoma assistant, architecture docs | "What does the AI actually do" |
| 3 | [zebraalert](https://github.com/ZebraOps/zebra-alert) | Alert intake and response: normalization / dedup / suppression / routing / on-call / aggregation | The alert line |
| 4 | [zebrajob](https://github.com/ZebraOps/zebra-job) | Thin scheduler: cron / interval, multi-step orchestration, approval and risk grading | The execution surface for scheduled tasks and self-healing |
| 5 | [zebra-rbac](https://github.com/ZebraOps/zebra-rbac) | Unified permissions: organizations / roles / function points / data scopes | Everything "can I click it" goes through here |
| 6 | [zebra-cicd](https://github.com/ZebraOps/zebra-cicd) | Release center and infrastructure (Go): pipelines, K8s workloads, audit | Where changes come from |
| 7 | [zebra-rag](https://github.com/ZebraOps/zebra-rag) | Knowledge base (FastAPI + pgvector): ingestion, chunking, hybrid retrieval | The Q&A and SOP foundation |
| 8 | [zebra-gateway](https://github.com/ZebraOps/zebra-gateway) | Gateway (Go): dynamic routes, JWT validation, access logs | The door all traffic goes through |
| 9 | [zebra-admin](https://github.com/ZebraOps/zebra-admin) | Operations console (React + antd), black-and-white design system, RBAC-driven menus | The UI |
| 10 | [zebraweb](https://github.com/ZebraOps/zebra-web) | Public website and system docs (React + Vite) | The public face |

The primary remote is a private GitLab group (`zebra-ops`); GitHub is a **mirror** — an extra remote only, origin is not changed, history is not rewritten:

```bash
export GITHUB_OWNER=<user-or-org>
export GITHUB_TOKEN=...            # or: echo <token> > ~/.github_token
bash scripts/push-to-github.sh     # all; or just one: bash scripts/push-to-github.sh zebraalert
```

The script creates the repo if missing (with a description), reuses it otherwise, then pushes `main`, the current branch and tags. The token is interpolated into the push URL for that invocation only; it is never written to `.git/config`.

## 📚 Documentation map

| Topic | Where |
|---|---|
| Architecture and technology choices | `zebra-agent/docs/ARCHITECTURE.md` |
| AI capabilities and their boundary | `zebra-agent/docs/AI-NATIVE.md` |
| Running, troubleshooting, operations | `zebra-agent/docs/OPERATIONS.md` |
| Roadmap and rebuild baseline | `zebra-agent/docs/ROADMAP.md` |
| Using and extending the demo stack | `demo/README.md` |
| How the demo stack was built, and its pitfalls | `demo/MAKING-OF.md` |
| Mirroring to GitHub / what was cleaned before push | `docs/GITHUB.md` |

## ⚠️ Boundaries (not for production)

- The demo stack does **not** connect to a real Jenkins, Harbor or Kubernetes cluster; release actions fail explicitly instead of silently succeeding.
- The model is a stub: embeddings reflect only literal overlap, not retrieval quality.
- Demo data (projects / applications / tasks) is fabricated and points at no real repository.
- Every password, JWT secret and internal token is a demo-only value, in Compose defaults and `.env.demo.example`.

## 📄 License

[Apache-2.0](./LICENSE) — attribution notices in [NOTICE](./NOTICE).
