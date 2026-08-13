# Docker architecture

## Goal

One Git repo that builds a reproducible Ubuntu 24.04 stack matching the
working Mac OpenClaw install, with secrets and per-tenant identity kept
**out of the image**. A later master program can write files on the host
volume without rebuilding.

## Services

```
                 ┌─────────────────────────────────────┐
                 │  docker compose  (one tenant)       │
                 │                                     │
  Discord   ───► │  openclaw-gateway :18789            │
  Control UI ──► │    Ubuntu 24.04 + Node 24           │
                 │    openclaw + qmd + mcporter        │
                 │         │                           │
                 │         │ http://broker-proxy:18790 │
                 │         ▼                           │
                 │  broker-proxy :18790                │
                 │    Ubuntu 24.04 + Python 3.12       │
                 │    proxy2.py  (JWT mint + forward)  │
                 └──────────┬──────────────────────────┘
                            │ HTTPS
                            ▼
              IdentityAccess + IntuitiveAIBroker
              (already hosted; not in this compose file)
```

Two containers, one bridge network. The remote broker stays remote — the
Mac never ran IntuitiveAIBroker locally either; it only ran the auth proxy.

Why not one container? The proxy has a different lifecycle, language, and
secret surface. Compose keeps restarts independent and matches how the Mac
already runs two processes.

Why Ubuntu instead of the official `node:24-bookworm` OpenClaw image?
The product requirement is Ubuntu LTS so DigitalOcean / Azure droplets can
match the documented host image and any later host-level tooling.

## Volumes (master-program friendly)

Host tree (gitignored):

```
data/
  openclaw/     → /home/openclaw/.openclaw
    openclaw.json
    workspace/          AGENTS.md, IDENTITY.md, MEMORY.md, …
    plugin-skills/workstack/
    agents/main/qmd/    index + embedding cache
    sessions/           created at runtime
  obsidian/     → /data/obsidian
  mcporter/     → /home/openclaw/.mcporter
```

A master program can:

- Read/write `data/openclaw/workspace/*.md` (identity / soul / memory)
- Read/write `data/obsidian/**` (vault)
- Read/write `data/openclaw/openclaw.json` (advanced config)
- Drop a new `.env` and recreate the stack for secret rotation

`render-config.py` **seeds missing files only**. If a file already exists
it is left alone, except for a small set of runtime patches every start:

- workspace path, vault path, qmd binary
- `local-broker.baseUrl`
- gateway bind/port/token
- WorkStack tenant + agent credentials (from env)

Set `FORCE_SEED=1` to re-copy templates (destructive).

## Config injection

| Concern | Mechanism |
| --- | --- |
| Discord bot token | `DISCORD_BOT_TOKEN` env; `channels.discord.token.source=env` |
| Gateway token | `OPENCLAW_GATEWAY_TOKEN` env → patched into `openclaw.json` |
| Broker agent secret | `AGENT_ID` / `AGENT_SECRET` env into **broker-proxy only** |
| WorkStack secret | same agent, written to `.workstack-config.json` on the volume |
| Identity markdown | templates with `{{USER_NAME}}` etc., seeded once |
| Model list / ports | generated `openclaw.json` on first start |

Nothing secret is `COPY`ed into the image.

## Image contents

**openclaw-gateway**

- Ubuntu 24.04
- Node 24 from NodeSource
- `openclaw@2026.7.1-2`
- `@tobilu/qmd@2.5.1` (native: better-sqlite3, node-llama-cpp, sqlite-vec)
- `mcporter@0.11.3`
- `@openclaw/discord@2026.7.1`
- `/opt/openclaw/templates` and `/opt/openclaw/plugins/workstack`
- `render-config.py` + entrypoint
- Runs as uid 1000 (`openclaw`) via tini + gosu

**broker-proxy**

- Ubuntu 24.04
- Python 3.12 + FastAPI / Uvicorn / httpx
- Vendored `proxy2.py` (no default secrets; listens on `0.0.0.0`)

## Network and bind modes

- Gateway `bind: lan` so Docker port publish works. The Mac used `loopback`.
- Broker published as `127.0.0.1:18790` on the host. Do not expose it
  publicly — it is an authenticated-to-the-real-broker hop that holds the
  agent secret.
- On a droplet, put Caddy/nginx + TLS in front of `:18789` and keep
  `:18790` off the public interface.

## Resource notes

QMD downloads three GGUF models on first embed (order of ~2 GB) into
`data/openclaw/agents/main/qmd/xdg-cache`. First `memory_search` after a
cold start can take ~15s.

Recommended VM: **2 vCPU / 4 GB RAM / 40 GB disk** minimum. 8 GB is
comfortable once embeddings are resident. Official OpenClaw docs warn that
1 GB hosts OOM during image builds.

## Per-tenant later

Phase 1 (this repo): one compose project, one `.env`, one `data/` tree.

Phase 2 (master program, not built yet):

```
tenants/<tenant-id>/.env
tenants/<tenant-id>/data/{openclaw,obsidian,mcporter}
```

and `docker compose -p openclaw-<tenant> --env-file ... up`. Isolation is
process + volume, not Kubernetes. That matches the existing Darling
research note (5–10 beta instances on one host).

## What this does not containerize

The hosted IdentityAccess and IntuitiveAIBroker stay where they are
(`ipdash.intuitiveperception.com` today). The Docker stack is the
**agent runtime**, not the model platform.
