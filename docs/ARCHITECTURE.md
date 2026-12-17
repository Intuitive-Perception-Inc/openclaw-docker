# Docker architecture

## Goal

One Git repo that builds a reproducible Ubuntu 24.04 stack matching the
working Mac OpenClaw install, with secrets and per-tenant identity kept
out of the image. A later master program can write files on the host
volume without rebuilding.

Evaluated against OpenClaw `2026.12.10` on Node `24.24.0`. See
[EVALUATION.md](EVALUATION.md).

## Services

```
                 ┌─────────────────────────────────────┐
                 │  docker compose  (one tenant)       │
                 │                                     │
  Discord   ───► │  openclaw-gateway :18789            │
  Control UI ──► │    Ubuntu 24.04 + Node 24.24.0      │
                 │    openclaw + builtin memory        │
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

Two containers, one bridge network. The remote broker stays remote. The
Mac never ran IntuitiveAIBroker locally either. It only ran the auth proxy.

Why not one container? The proxy has a different lifecycle, language, and
secret surface. Compose keeps restarts independent and matches how the Mac
already runs two processes.

Why Ubuntu instead of the official `node:24-bookworm` OpenClaw image?
The product requirement is Ubuntu LTS so DigitalOcean and Azure VMs can
match the documented host image and any later host-level tooling.

## Volumes (master-program friendly)

Host tree (gitignored):

```
data/
  openclaw/     → /home/openclaw/.openclaw
    openclaw.json
    workspace/          AGENTS.md, IDENTITY.md, USER.md, MEMORY.md, …
    plugin-skills/workstack/
    extensions/discord/ installed on first boot
    agents/main/agent/  openclaw-agent.sqlite (sessions + memory index)
    state/              shared SQLite, including heartbeat scratch
  obsidian/     → /data/obsidian
```

A master program can:

- Read and write `data/openclaw/workspace/*.md` (identity, soul, memory)
- Read and write `data/obsidian/**` (vault)
- Read and write `data/openclaw/openclaw.json` (advanced config)
- Drop a new `.env` and recreate the stack for secret rotation

`render-config.py` seeds missing files only. If a file already exists it
is left alone, except for a small set of runtime patches every start:

- workspace path and vault path (`memory.search.extraPaths`)
- memory search provider (`MEMORY_SEARCH_PROVIDER`, default `none`)
- removal of retired QMD / `memorySearch` / `imageGenerationModel` keys
- `local-broker.baseUrl`
- gateway bind, port, and token
- WorkStack tenant and agent credentials (from env)

Set `FORCE_SEED=1` to re-copy templates. That overwrites tenant markdown
and rewrites `openclaw.json` from the template.

## Config injection

| Concern | Mechanism |
| --- | --- |
| Discord bot token | `DISCORD_BOT_TOKEN` env; `channels.discord.token.source=env` |
| Gateway token | `OPENCLAW_GATEWAY_TOKEN` env → patched into `openclaw.json` |
| Broker agent secret | `AGENT_ID` / `AGENT_SECRET` env into **broker-proxy only** |
| WorkStack secret | same agent, written to `.workstack-config.json` on the volume |
| Identity markdown | templates with `{{USER_NAME}}` etc., seeded once |
| Model list / memory | generated `openclaw.json` on first start |
| State directory | `OPENCLAW_STATE_DIR=/home/openclaw/.openclaw` |

Nothing secret is `COPY`ed into the image.

Do not set `OPENCLAW_HOME` to the state directory. OpenClaw uses
`OPENCLAW_HOME` as the account home. The entrypoint unsets that variable
when it equals `OPENCLAW_STATE_DIR`.

## Image contents

**openclaw-gateway**

- Ubuntu 24.04
- Node `24.24.0` from the official nodejs.org tarball (amd64 or arm64)
- `openclaw@2026.12.10`
- vendored `@openclaw/discord@2026.12.10` and
  `@openclaw/duckduckgo-plugin@2026.12.10` tarballs, installed into the
  volume on first boot (`openclaw plugins install`)
- `/opt/openclaw/templates` and `/opt/openclaw/plugins/workstack`
- `render-config.py` + entrypoint
- Runs as uid 1000 (`openclaw`) via tini + gosu

Builtin memory, dreaming, and `memory-core` ship inside the OpenClaw
package. The image does not install QMD, mcporter, or a GGUF embedding
runtime.

**broker-proxy**

- Ubuntu 24.04
- Python 3.12 + FastAPI / Uvicorn / httpx
- Vendored `proxy2.py` (no default secrets; listens on `0.0.0.0`)

## Memory

| Piece | Where it lives |
| --- | --- |
| Curated facts | `workspace/MEMORY.md` |
| User directives | `workspace/USER.md` |
| Daily notes | `workspace/memory/YYYY-MM-DD.md` |
| Vault | `/data/obsidian` via `memory.search.extraPaths` |
| Index | `agents/main/agent/openclaw-agent.sqlite` |

Search is keyword-only unless `MEMORY_SEARCH_PROVIDER` names an embedding
provider. The index is derived. Markdown is authoritative.

Heartbeat checklist text is seeded at
`/data/obsidian/Operations/heartbeat-scratch.md`. The entrypoint creates
automation `heartbeat-main` (every 30 minutes) and loads that file into the
job's scratch once. It is not injected as a bootstrap file. `openclaw.json`
does not contain `agents.defaults.heartbeat`.

## Network and bind modes

- Gateway `bind: lan` so Docker port publish works. The Mac used `loopback`.
- Broker published as `127.0.0.1:18790` on the host. Do not expose it
  publicly. It holds the agent secret and forwards to the real broker.
- On a droplet, put Caddy or nginx with TLS in front of `:18789` and keep
  `:18790` off the public interface.

## Resource notes

There is no multi-gigabyte embedding download on first boot. The memory
index grows with the Markdown corpus and session history inside SQLite.

Recommended VM: **2 vCPU / 4 GB RAM / 40 GB disk**. Image builds want more
than 1 GB. 2 GB is tight while `docker compose build` is running.

## Per-tenant later

Phase 1 (this repo): one compose project, one `.env`, one `data/` tree.

Phase 2 (master program, not built yet):

```
tenants/<tenant-id>/.env
tenants/<tenant-id>/data/{openclaw,obsidian}
```

and `docker compose -p openclaw-<tenant> --env-file ... up`. Isolation is
process + volume, not Kubernetes.

## What this does not containerize

The hosted IdentityAccess and IntuitiveAIBroker stay where they are
(`ipdash.intuitiveperception.com` today). The Docker stack is the
agent runtime, not the model platform.
