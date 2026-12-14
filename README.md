# OpenClaw Docker (Ubuntu)

Reproducible Ubuntu 24.04 Compose stack for the working Mac OpenClaw
install: gateway + Discord + builtin memory + local-broker-proxy.

This repo is the start of a tenant-ready runtime. Secrets stay in `.env`.
Identity files (`AGENTS.md`, `IDENTITY.md`, `USER.md`, …) are templates that
seed a host volume a later master program can manage.

| Doc | Contents |
| --- | --- |
| [docs/EVALUATION.md](docs/EVALUATION.md) | What the current Mac install actually is |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Service / volume / injection design |
| [docs/TENANT.md](docs/TENANT.md) | What to change per tenant |
| [deploy/digitalocean.md](deploy/digitalocean.md) | Droplet runbook |
| [deploy/azure.md](deploy/azure.md) | Azure VM runbook |

## What runs

| Service | Image base | Listens | Purpose |
| --- | --- | --- | --- |
| `openclaw` | Ubuntu 24.04 + Node 24.24.0 | `:18789` | Gateway, Discord, builtin memory, workspace |
| `broker-proxy` | Ubuntu 24.04 + Python 3.12 | `:18790` (host loopback) | Mints IdentityAccess JWTs, forwards to IntuitiveAIBroker |

The remote broker and IdentityAccess stay hosted. Same as the Mac.

**Obsidian desktop is not installed.** Memory is Markdown in the workspace
plus a vault at `/data/obsidian`. OpenClaw's builtin engine indexes those
files into a per-agent SQLite database. The reference install uses keyword
search (`memory.search.provider` = `none`). QMD is not part of this runtime.

## Quick start (local Docker)

Prerequisites: Docker Engine or Docker Desktop with Compose v2. The image
build needs outbound HTTPS to nodejs.org and the npm registry.

```bash
cd /Users/seancorder/Projects/openclaw-docker   # or wherever you cloned this

./scripts/new-env.sh          # creates .env + gateway token
# edit .env: AGENT_ID, AGENT_SECRET, DISCORD_* at minimum

make up                       # prepare data/ , build, start
make logs                     # watch Discord plugin install and gateway start
make verify                   # /health + /healthz
```

Control UI: http://127.0.0.1:18789/
Paste `OPENCLAW_GATEWAY_TOKEN` from `.env` into Settings.

First boot installs `@openclaw/discord` and `@openclaw/duckduckgo-plugin`
into the state volume. Later boots reuse those installs. DuckDuckGo is the
web search provider. Without that plugin the gateway ignores `tools.web.search`.

## Project layout

```
openclaw-docker/
  docker-compose.yml
  .env.example
  docker/
    openclaw/           Dockerfile, entrypoint, render-config.py
    broker-proxy/       Dockerfile, proxy2.py (vendored, hardened)
  templates/
    workspace/          AGENTS.md, IDENTITY.md, USER.md, … ({{PLACEHOLDERS}})
    vault/              headless Obsidian skeleton + .obsidian config
  plugins/workstack/    skill + CLI (no tenant secrets)
  scripts/              new-env, prepare-data-dir, verify
  data/                 gitignored runtime state (bind-mounted)
  docs/  deploy/
```

## Make targets

| Target | Action |
| --- | --- |
| `make init` | `.env` + `data/` directories |
| `make up` | build + start |
| `make logs` | follow both services |
| `make verify` | health checks |
| `make down` | stop |

## Adapting a tenant

See [docs/TENANT.md](docs/TENANT.md). After first start, edit files under
`data/openclaw/workspace/` and `data/obsidian/` directly. Restart only if
you change `openclaw.json` or `.env`.

To re-seed templates (overwrites tenant markdown):

```bash
FORCE_SEED=1 docker compose up -d
```

Heartbeat is automation job `heartbeat-main` (every 30 minutes). The
entrypoint creates it after the gateway is healthy and loads
`data/obsidian/Operations/heartbeat-scratch.md` the first time. Reload scratch
after editing that file:

```bash
docker compose exec openclaw openclaw automations list --all
docker compose exec openclaw openclaw automations scratch <jobId> \
  --file /data/obsidian/Operations/heartbeat-scratch.md
```

## Security

- Never commit `.env` or `data/`.
- Do not publish `:18790` on a public interface.
- The Mac install currently stores Discord / Teams / agent secrets in
  plaintext JSON. This project does not copy those files.
- Rotate any secret that has lived in `openclaw.json` or `launch.sh` if
  this repo will be shared.

## Versions (pinned to the reference Mac, 2026-12-14)

- Ubuntu 24.04 LTS
- Node `24.24.0` (engines `>=24.16.0 <25 || >=26.1.0`; security floor `24.22.1`)
- OpenClaw `2026.12.10`
- `@openclaw/discord` `2026.12.10`
- `@openclaw/duckduckgo-plugin` `2026.12.10`

Builtin memory ships inside OpenClaw. `@tobilu/qmd` and `mcporter` are not
part of this runtime.
