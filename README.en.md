# ZebraDemo — ZebraOps tour and one-command demo stack

English | [中文](./README.md)

**Part of [ZebraOps](https://github.com/ZebraOps/zebraops).**

This repository is the front door of ZebraOps: a project overview plus a demo stack that brings the whole platform up with one command. It holds orchestration only — Compose file, Dockerfiles, seed SQL, verification script and docs. Business logic lives in the service repositories; images build from checkouts next to this one.

- Want to see the platform or demo it to a colleague? Jump to [Quick start](#quick-start). No model API key is required.
- Want to change the code? See the [repository map](#the-ten-repositories); this repository implements no service logic.

## What ZebraOps is

ZebraOps is an AI-native intelligent operations platform for DevOps and SRE teams. It puts permissions, release and deployment, infrastructure, the knowledge base, the AI assistant and audit behind a single entry point, and constrains every AI-initiated action with RBAC, human approval, post-write verification and rollback.

> Distinctive Clarity, Masterful Operations.

| Capability | What it does | Service |
|---|---|---|
| Permissions | Organizations, positions, roles, menus, function points (authorized by `method + uri`), project- and collection-scoped data permissions | ZebraRBAC |
| Single entry | Dynamic routing, JWT validation, allow-lists, per-request access logs (30 days read / 180 days write, archived before deletion) | ZebraGateway |
| Release center | Repository → application → templates → environment → release task, with preflight, DryRun, snapshots and diff, rollback and a production approval gate | ZebraCICD |
| Infrastructure | Kubernetes cluster/workload workbench, Linux nodes, container terminal, image registries, Git servers | ZebraCICD |
| Knowledge base | Ingestion → structured chunking → hybrid vector + keyword retrieval → rerank → cited answers, versions and rollback | ZebraRAG |
| AI tool surface | 253 routes → 237 actions / 42 tools graded read/write/destructive; writes need approval, verification and a rollback path | ZebraAgent (MCP) |
| Xiaoma assistant | Built-in chat assistant that reads real data, calls tools and returns a confirmation card for writes | ZebraAgent |
| Governance | Global logs, hot-reloaded platform settings, audit replay, incident and approval centers | ZebraAgent + ZebraAdmin |
| Console | React + antd admin UI with an RBAC-driven menu | ZebraAdmin |

**On "AI"**: the model-backed parts are the knowledge-base LLM (RAG) and the Xiaoma assistant. The tool surface is deterministic code invoked over MCP by an external harness (for example Hermes); the platform makes no autonomous judgments. The demo stub proves the wiring, not model quality.

## The ten repositories

| # | Repository | Responsibility |
|---|---|---|
| 1 | [zebraops](https://github.com/ZebraOps/zebraops) (this one) | Project front door + one-command demo stack (orchestration, seed, verification) |
| 2 | [zebra-agent](https://github.com/ZebraOps/zebra-agent) | Tool surface (37 tools exposed over MCP), control-plane API, Xiaoma assistant, architecture docs |
| 3 | [zebraalert](https://github.com/ZebraOps/zebraalert) | Alert ingestion and response: normalization, dedup, inhibition, routing, on-call, aggregation |
| 4 | [zebrajob](https://github.com/ZebraOps/zebrajob) | Scheduling kernel: cron/interval, multi-step orchestration, approval, risk grading |
| 5 | [zebra-rbac](https://github.com/ZebraOps/zebra-rbac) | Unified permissions: organizations, roles, function points, data scopes |
| 6 | [zebra-cicd](https://github.com/ZebraOps/zebra-cicd) | Release center and infrastructure (Go): pipelines, Kubernetes workloads, audit |
| 7 | [zebra-rag](https://github.com/ZebraOps/zebra-rag) | Knowledge base (FastAPI + pgvector): ingestion, chunking, hybrid retrieval |
| 8 | [zebra-gateway](https://github.com/ZebraOps/zebra-gateway) | Gateway (Go): dynamic routes, JWT injection, rate limiting, access logs |
| 9 | [zebra-admin](https://github.com/ZebraOps/zebra-admin) | Operations console (React + antd), black-and-white design system, RBAC-driven menus |
| 10 | [zebraweb](https://github.com/ZebraOps/zebraweb) | Public website and system documentation (React + Vite) |

The primary remote is a private GitLab group. GitHub is a mirror; see [Mirroring to GitHub](#mirroring-to-github).

## Quick start

Prerequisites: Docker with Compose v2, `bash`, and the source repositories on the same machine. The default layout is:

```
<parent>/ZebraGateway  ZebraCICD  ZebraRBAC  ZebraRAG  zebraops
<grandparent>/ZebraAgent
```

If your layout differs, export `ZEBRA_SRC_ROOT` (the directory holding the four service repos) and `ZEBRA_AGENT_ROOT` (the ZebraAgent checkout) before starting.

Three commands, default layout:

```bash
git clone https://github.com/ZebraOps/zebraops.git && cd zebraops
bash demo/up.sh
bash demo/verify.sh
```

`up.sh` builds seven images (gateway, CICD, RBAC, RAG, agent, stub, nginx front end) and starts the stack. The first run takes a few minutes; later runs reach `healthy` in about a minute. Open <http://127.0.0.1:8080> and log in as **admin / demo-admin-2026**.

`verify.sh` runs the acceptance checks end to end and exits non-zero on failure. Tear down with:

```bash
docker compose -p zebrademo -f demo/docker-compose.demo.yml down -v
```

`-v` also drops the demo database volumes.

## What the demo stack contains

Twelve long-running containers plus one one-shot seed job. Every published port is bound to `127.0.0.1`.

| Container | Host port | Role |
|---|---|---|
| demo-web | 8080 | nginx: prebuilt console bundle + API prefix proxy |
| demo-gateway | 5121 | The only API entry: JWT validation, dynamic routes |
| demo-rbac | 5122 | Bootstraps its schema, demo permissions and the `admin` user |
| demo-cicd | 5123 | Release center; asynq queue on demo-redis |
| demo-rag | 5124 | Knowledge base; embeddings and LLM point at the stub |
| demo-agent-api | 5125 | AI control plane: incidents, approvals, audit, platform settings |
| demo-xiaoma | 5126 | Xiaoma assistant over SSE |
| demo-alert | 5127 | Alert ingestion, governance, correlation, notification, runbook triggering |
| demo-job | 5128 | Scheduler: conditions, verification, human approval; seeds three jobs on boot |
| demo-stub | 5199 | OpenAI-compatible stub model, no key |
| demo-postgres | 55432 | PostgreSQL 16 + pgvector; six databases (rbac, gateway, cicd, rag, alert, job) |
| demo-redis | 56379 | Redis 7, CICD task queue |

`demo-seed` runs once after the CICD schema exists, loads demo data and exits. Seeing `Exited (0)` is by design, not a crash.

## Verified output

Abridged output of `bash demo/verify.sh` on a healthy stack:

```
== 1) service health ==
   5121/health -> 200  ...  5128/health -> 200
== 2) gateway auth (no token must be 401) ==
   /cicd/api/applications without token -> 401
== 3) login ==                      token length = 119
== 4) /rbac/authorization ==        permissions.all = True
== 5) /cicd/api/applications ==     HTTP 200
   {"code":200,"message":"success","data":[{"id":3,...}]}
== 6) one assistant reply ==        got an `answer` event
== 7) front end ==                  http://127.0.0.1:8080/login -> 200
== alert pipeline ==                ingested alert -> id=1, severity=P1
== scheduler ==                     jobs=3
```

IDs and timings vary; raw output and screenshots are in [`evidence/`](evidence/).

## Topology

```
browser ──▶ demo-web (8080, nginx + API prefix proxy)
              └─▶ demo-gateway (5121, JWT + dynamic routes)
                    ├─▶ demo-rbac   5122 ─┐
                    ├─▶ demo-cicd   5123 ─┼─▶ demo-postgres 55432 (pgvector)
                    ├─▶ demo-rag    5124 ─┘   demo-redis    56379 (CICD queue)
                    │     └─▶ demo-stub 5199 (embeddings/LLM)
                    ├─▶ demo-alert  5127
                    ├─▶ demo-job    5128
                    └─▶ demo-agent-api 5125 + demo-xiaoma 5126
```

## Isolation

- Compose project `zebrademo`, containers `demo-*`, network `zebrademo-net`, volumes `zebrademo-pgdata` and `zebrademo-redisdata`.
- Ports 8080, 5121–5128, 5199, 55432 and 56379, all bound to `127.0.0.1`.
- It never touches a `zebra-*` development stack on 4121–4126 / 15432 / 9080 / 5000 / 18080.

The gateway strips its prefix, so `/alert/health` is forwarded as `/health`; ZebraAlert and ZebraJob routes already carry `/alert` and `/job`, so the demo `rewrite` is the prefix itself. Otherwise every proxied call is a 404.

## Running without a model API key

`demo-stub` is an OpenAI-compatible stub from ZebraAgent (`tools/stub_model_server.py`). `/v1/embeddings` returns deterministic 1536-dimension "literal overlap" vectors, so ingestion and retrieval run for real. `/v1/chat/completions` emits a fixed tool call when tools are offered, then answers from the tool result; plain text requests echo an excerpt. `seed/04-agent-model.sql` points the agent model and RAG endpoints at `http://stub:5199/v1`.

Because stub scores are low, the demo sets `MIN_SCORE` to 0.2 (0.45 with a real model). Stub embeddings say nothing about retrieval quality, and the first assistant turn reports an `unknown_tool` event before falling back to a direct answer.

## What the demo data is

- RBAC menus, function points, components and roles are a read-only export of a development database (`seed/01-rbac-metadata.sql`), with no users or passwords.
- CICD environments, projects, applications, templates and three release tasks are fabricated (`seed/02-cicd-demo.sql`) and point at repositories and registries that do not exist.
- The `admin` account is created at container start from `ZEBRA_ADMIN_PASSWORD` using bcrypt; no password appears in SQL.
- The knowledge base starts empty: with stub embeddings, a pre-seeded corpus would give misleading similarity scores. Upload a document to exercise retrieval.

## Repository layout

```text
zebraops/
├── demo/                       # compose, up.sh, verify.sh, build-web.sh, Dockerfiles, seed/, web/
├── docs/GITHUB.md              # mirror publishing
├── evidence/                   # verification output and screenshots
└── scripts/push-to-github.sh
```

`demo/web/dist/` is committed on purpose: it lets `up.sh` start the full demo without Node or npm. After changing ZebraAdmin, run `bash demo/build-web.sh` and commit the new bundle.

## Mirroring to GitHub

```bash
export GITHUB_OWNER=<user-or-org>
export GITHUB_TOKEN=...                     # or: echo <token> > ~/.github_token
bash scripts/push-to-github.sh              # all ten repositories
bash scripts/push-to-github.sh zebraalert   # or just one
```

The script creates the repository if missing (with a description), reuses it otherwise, then pushes `main`, the current branch and tags. The token is interpolated into the push URL for that invocation only; it is never written to `.git/config`. Setup details are in [`docs/GITHUB.md`](docs/GITHUB.md).

## Documentation map

| Topic | Where |
|---|---|
| Architecture and technology choices | `zebra-agent/docs/ARCHITECTURE.md` |
| AI capabilities and their boundary | `zebra-agent/docs/AI-NATIVE.md` |
| Running, troubleshooting, operations | `zebra-agent/docs/OPERATIONS.md` |
| Using and extending the demo stack | [`demo/README.md`](demo/README.md) |
| How the demo stack was built, and its pitfalls | [`demo/MAKING-OF.md`](demo/MAKING-OF.md) |

## Boundaries

- The stack does **not** connect to a real Jenkins, Harbor or Kubernetes cluster; release actions fail explicitly instead of silently succeeding.
- Topology impact is empty: no service account calls `/api/topology`, so alerts show no related node.
- The model is a stub; it verifies wiring only.
- Demo projects, applications and jobs are invented; every password, JWT secret and internal token is a demo-only value (Compose defaults and `demo/.env.demo.example`).

## Known limitations

- **Blast radius is empty inside the demo**: no service account in the demo stack calls `agent_api /api/topology`, so alert details show an empty impact list.
- **There is no real Jenkins, Harbor or Kubernetes**: release-related actions fail loudly instead of pretending to succeed.
- **`demo/web/dist/` is committed on purpose** (a prebuilt frontend snapshot) so `up.sh` needs no npm. Do not delete it as build output.
- **Demo data is synthetic.** Alerts, jobs and approvals in the demo database are seeds, not production traffic.

## License

Apache License 2.0. See [`LICENSE`](LICENSE); attribution notices are in [`NOTICE`](NOTICE).

---

Part of [ZebraOps](https://github.com/ZebraOps/zebraops).
