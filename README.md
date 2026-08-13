# OpenClaw Docker (Ubuntu)

Reproducible Ubuntu 24.04 Compose stack for the working Mac OpenClaw
install: gateway + Discord + QMD/Obsidian memory + local-broker-proxy.

This repo is the start of a tenant-ready runtime. Secrets stay in `.env`.
Identity files (`AGENTS.md`, `IDENTITY.md`, …) are templates that seed a
host volume a later master program can manage.

| Doc | Contents |
| --- | --- |
| [docs/EVALUATION.md](docs/EVALUATION.md) | What the current Mac install actually is |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Service / volume / injection design |
| [docs/TENANT.md](docs/TENANT.md) | What to change per tenant |
| [deploy/digitalocean.md](deploy/digitalocean.md) | Droplet runbook (later) |
| [deploy/azure.md](deploy/azure.md) | Azure VM runbook (later) |

## What runs

| Service | Image base | Listens | Purpose |
| --- | --- | --- | --- |
| `openclaw` | Ubuntu 24.04 + Node 24 | `:18789` | Gateway, Discord, QMD, workspace |
| `broker-proxy` | Ubuntu 24.04 + Python 3.12 | `:18790` (host loopback) | Mints IdentityAccess JWTs, forwards to IntuitiveAIBroker |

The remote broker / IdentityAccess stay hosted. Same as the Mac.

**Obsidian desktop is not installed.** Memory is a markdown vault at
`/data/obsidian`, indexed by QMD — that is how the Mac already works.

## Quick start (local Docker)

Prerequisites: Docker Engine or Docker Desktop with Compose v2, ~4 GB RAM
for a comfortable first QMD embed.

```bash
cd /Users/seancorder/Projects/openclaw-docker   # or wherever you cloned this

./scripts/new-env.sh          # creates .env + gateway token
# edit .env: AGENT_ID, AGENT_SECRET, DISCORD_* at minimum

make up                       # prepare data/ , build, start
make logs                     # watch first-boot QMD / Discord connect
make verify                   # /health + /healthz
```

Control UI: http://127.0.0.1:18789/  
Paste `OPENCLAW_GATEWAY_TOKEN` from `.env` into Settings.

First boot downloads QMD GGUF models into `data/openclaw/agents/main/qmd/xdg-cache`
(needs outbound HTTPS to Hugging Face, on the order of 2 GB).

## Project layout

```
openclaw-docker/
  docker-compose.yml
  .env.example
  docker/
    openclaw/           Dockerfile, entrypoint, render-config.py
    broker-proxy/       Dockerfile, proxy2.py (vendored, hardened)
  templates/
    workspace/          AGENTS.md, IDENTITY.md, … ({{PLACEHOLDERS}})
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

## Security

- Never commit `.env` or `data/`.
- Do not publish `:18790` on a public interface.
- The Mac install currently stores Discord / Teams / agent secrets in
  plaintext JSON. This project does not copy those files.
- Rotate any secret that has lived in `openclaw.json` or `launch.sh` if
  this repo will be shared.

## Versions (pinned to the reference Mac)

- Ubuntu 24.04 LTS
- Node 24.x
- OpenClaw `2026.7.1-2`
- `@tobilu/qmd` `2.5.1`
- `mcporter` `0.11.3`
- `@openclaw/discord` `2026.7.1`
