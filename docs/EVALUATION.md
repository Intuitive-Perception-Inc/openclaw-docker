# Evaluation of the current Mac OpenClaw install

Evaluated 2026-08-13 from the live machine at `/Users/seancorder/.openclaw`.

This is the reference system the Docker project is designed to reproduce.

## Running processes

| Process | How it is started | Port |
| --- | --- | --- |
| OpenClaw gateway `2026.7.1-2` | LaunchAgent `ai.openclaw.gateway` | `127.0.0.1:18789` |
| QMD MCP daemon `2.5.1` | Started by OpenClaw / mcporter keep-alive | (stdio MCP) |
| `proxy2.py` (local-broker-proxy) | Manual / `launch.sh` in a terminal | `127.0.0.1:18790` |

Node is `v24.15.0` via nvm. Global packages: `openclaw@2026.7.1-2`, `@tobilu/qmd@2.5.1`, `mcporter@0.11.3`. Python for the proxy is 3.12.

## Architecture (as it actually works)

```
Discord / MS Teams / Control UI
              │
              ▼
   OpenClaw Gateway :18789
   ~/.openclaw/openclaw.json
        │           │            │
        ▼           ▼            ▼
  broker-proxy   QMD+mcporter  WorkStack plugin
     :18790      (markdown     (JWT → hosted API)
        │         search)
        ▼           ▼
  IdentityAccess   Obsidian vault
  + IntuitiveAI    ~/obsidian  (plain markdown)
  Broker (hosted)
```

OpenClaw does **not** embed a model. Primary inference is `local-broker/DO-DeepSeek-V4-Flash` with fallback `local-broker/AzureGPT5.4-mini`. Compaction on the Mac uses GitHub Copilot Haiku; that is optional and should not be required in Docker.

## OpenClaw home layout

Important paths under `~/.openclaw`:

| Path | Role | Replicate in Docker? |
| --- | --- | --- |
| `openclaw.json` | Master config (contains live secrets today) | Yes, generated from env |
| `workspace/` | Injected bootstrap + daily memory | Yes, templates |
| `plugin-skills/workstack/` | Task backend CLI + skill | Yes |
| `agents/main/qmd/` | QMD XDG config + embedding cache | Yes, generated |
| `agents/main/sessions/` | Transcripts (thousands of files) | Volume only, do not bake |
| `extensions/discord/` | `@openclaw/discord@2026.7.1` | Install in image |
| `service-env/` | LaunchAgent env wrapper | Replaced by Compose env |
| `credentials/` | Copilot token, etc. | Volume, optional |
| `skills/obsidian-openclaw-memory/` | Docs-only skill, **disabled** | No (docs captured here) |
| `state/`, `logs/`, `media/` | Runtime | Volume only |

Gateway LaunchAgent command:

```
node .../openclaw/dist/index.js gateway --port 18789
```

Env wrapper injects `DISCORD_BOT_TOKEN` and `FAL_KEY`. `gateway.bind` is `loopback` on the Mac.

## Obsidian / memory

**The Obsidian desktop app is not part of the runtime.**

What OpenClaw actually depends on:

1. A markdown directory at `/Users/seancorder/obsidian` (same inode as `~/Obsidian` — macOS is case-insensitive).
2. QMD collections over that directory plus workspace `MEMORY.md` and `memory/*.md`.
3. Workspace files injected into the system prompt (`AGENTS.md`, `SOUL.md`, `IDENTITY.md`, `USER.md`, `MEMORY.md`, `HEARTBEAT.md`, `TOOLS.md`, …).

`.obsidian/` on the vault has community plugins **Dataview** and **Templater**. Those are for a human using the Obsidian GUI. OpenClaw never loads them. The `obsidian` and `obsidian-openclaw-memory` skills are both **disabled**.

Memory search config (live):

- `memory.backend = qmd`
- extra path: `/Users/seancorder/obsidian`
- `qmd` binary: nvm path
- mcporter keep-alive at `~/.mcporter/mcporter.json`
- update every 30m, embed every 60m

QMD models (GGUF, downloaded on first embed):

- embed: `embeddinggemma-300M-Q8_0`
- generate: `qmd-query-expansion-1.7B-q4_k_m`
- rerank: `qwen3-reranker-0.6b-q8_0`

## Discord

Configured in `openclaw.json` → `channels.discord` **and** via `DISCORD_BOT_TOKEN` in the LaunchAgent env.

Live policy:

- enabled
- `dmPolicy: allowlist` with one user snowflake
- one guild, `requireMention: true`
- streaming mode `progress`
- owner commands: `discord:<same user id>`

The plugin (`@openclaw/discord`) declares `DISCORD_BOT_TOKEN` as its channel env var and accepts token-from-env. The Mac config currently stores the bot token **in plaintext in `openclaw.json`**. Docker must not do that.

MS Teams is also configured and running on the Mac (app id / password / tenant / webhook `:3978`). It is **out of scope** for the first Docker cut unless we add it as an optional channel later.

## Local broker proxy

Source: `/Users/seancorder/Projects/IntuitiveAIBroker/tools/local-broker-proxy/`

| File | Role |
| --- | --- |
| `launch.sh` | **Contains live agent credentials.** Exports `IDENTITY_ACCESS_URL`, `TENANT_ID`, `AGENT_ID`, `AGENT_SECRET`, `BROKER_URL`, then runs `proxy2.py`. |
| `proxy2.py` | The process that is actually running. Better error handling than `proxy.py`. |
| `run.sh` | Older helper that runs `proxy.py` (not the live path). |
| `proxy.py` | v1, unused in the live session. |

OpenClaw connection:

```
models.providers.local-broker.baseUrl = http://127.0.0.1:18790
api = openai-completions
apiKey = local-dev-broker-key   # ignored; proxy strips Authorization
```

Proxy flow:

1. `POST {IDENTITY_ACCESS_URL}/platform/identity/agents/token` with tenant/agent/secret.
2. Cache JWT, refresh ~10 minutes before expiry.
3. Forward every other request to `{BROKER_URL}/{path}` with `Authorization: Bearer <jwt>`.

Live URLs:

- IdentityAccess: `https://ipdash.intuitiveperception.com/api/auth`
- Broker: `https://ipdash.intuitiveperception.com/api/broker`
- Tenant: `dev`

`proxy2.py` currently binds `127.0.0.1:18790` and has hardcoded default secrets. Docker copy binds `0.0.0.0` and **requires** env vars. `/health` is registered *after* the catch-all in the live file (so it never hits); the Docker copy fixes that.

WorkStack uses the **same** agent id/secret against IdentityAccess.

## Workspace identity files

Lean set of 12 root markdown files, as documented in `Operations/openclaw-workspace-structure.md`:

`AGENTS.md`, `SOUL.md`, `POLICIES.md`, `IDENTITY.md`, `USER.md`, `MEMORY.md`, `HEARTBEAT.md`, `TOOLS.md`, `ARCHIVE.md`, `DECISIONS.md`, `TEAM.md`, `TEAM-SUMMARY.md`

Plus `memory/YYYY-MM-DD.md` daily logs.

These files are full of **absolute Mac paths** (`/Users/seancorder/...`, `~/.openclaw/...`). They must be rewritten for Linux container paths. They are the files a later master program will template per tenant.

## macOS-specific pieces that must change

| Mac | Docker / Ubuntu |
| --- | --- |
| LaunchAgent plist | Compose `restart: unless-stopped` |
| nvm + Homebrew Node paths | NodeSource Node 24 on Ubuntu 24.04 |
| `gateway.bind = loopback` | `lan` (container port publish) |
| `127.0.0.1:18790` broker | Compose DNS `http://broker-proxy:18790` |
| `proxy2.py` bind 127.0.0.1 | bind `0.0.0.0` |
| `HOME=/Users/seancorder` | `/home/openclaw` |
| `NODE_EXTRA_CA_CERTS=/etc/ssl/cert.pem` | distro CA bundle |
| Case-insensitive `obsidian` / `Obsidian` | One lowercase path: `/data/obsidian` |
| Apple skills (already disabled) | Stay disabled |
| GitHub Copilot compaction | Default compaction to broker model |
| QMD models on first run | Persist `xdg-cache` volume; needs outbound HTTPS to Hugging Face |

## Secrets currently stored in plaintext on the Mac

Do **not** copy these into the image or this repo. They live in:

- `~/.openclaw/openclaw.json` — Discord token, Teams password, gateway token
- `~/.openclaw/service-env/ai.openclaw.gateway.env` — Discord token, FAL key
- `~/Projects/IntuitiveAIBroker/tools/local-broker-proxy/launch.sh` — agent secret
- `~/.openclaw/plugin-skills/workstack/.workstack-config.json` — same agent secret

Docker injects them from `.env` / the environment only.

## What is intentionally not in the first Docker cut

- MS Teams channel
- Canvas host (`:18793`)
- GitHub Copilot
- FAL image generation (wired, off unless `FAL_KEY` is set)
- Live session transcripts, media, and Sean's personal daily notes
- The Obsidian Electron app
- GoalTaskManager (deprecated)
- The 2026.6.5 `tools-DFHwOCoP.js` memory_search patch (install is now 2026.7.1-2)
