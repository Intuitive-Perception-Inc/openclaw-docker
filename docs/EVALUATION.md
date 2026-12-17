# Evaluation of the current Mac OpenClaw install

Evaluated 2026-12-14 from the live machine at `/Users/seancorder/.openclaw`.

This is the reference system the Docker project is designed to reproduce.
Earlier evaluations described OpenClaw `2026.7.1-2` with QMD (2026-08-13)
and OpenClaw `2026.9.7` on Node `24.21.0` (2026-09-30). The running install
is now OpenClaw `2026.12.10`.

## Running processes

| Process | How it is started | Port |
| --- | --- | --- |
| OpenClaw gateway `2026.12.10` (`0f68edc`) | LaunchAgent `ai.openclaw.gateway` | `127.0.0.1:18789` |
| `proxy2.py` (local-broker-proxy) | Manual / `launch.sh` in a terminal | `127.0.0.1:18790` |

The CLI package is installed under nvm Node `v24.21.0` and re-executes on
the nvm default, Node `v24.24.0`. Python for the proxy is 3.12.
`~/.openclaw/package.json` still lists leftover `mcporter`.

`@openclaw/discord` is installed under `~/.openclaw/extensions/discord` at
`2026.12.9`. The official catalog for CLI `2026.12.10` publishes
`@openclaw/discord@2026.12.10`. This image installs the catalog build that
matches the CLI. DuckDuckGo search is the external plugin
`@openclaw/duckduckgo-plugin` (also `2026.12.10`). The reference config
enables that plugin id. Upwork is enabled on the Mac and is not part of
this image.

## Why the runtime moved

Engines are still `>=24.16.0 <25 || >=26.1.0`. Node `24.15.0` truncates
`node:sqlite` TEXT at embedded NUL bytes. OpenClaw 2026.12 also warns unless
Node is at least `24.22.1` or `26.12.1`, the releases that reject certificate
keys compromised in the October 2026 eMudhra incident. The reference process
runs `24.24.0`. The rootless installer provisions `24.22.1` by default. This
image pins `24.24.0`. Node 26 remains upstream's recommended major.

OpenClaw 2026.9 removed the QMD memory backend. Builtin memory is the only
engine. `openclaw doctor --fix` deletes `memory.backend`, `memory.qmd`, and
`agents.defaults.memorySearch`, and keeps extra collections as
`memory.search.extraPaths`. Canonical notes stay in Markdown. The SQLite
index is rebuilt from those files.

## Architecture (as it actually works)

```
Discord / MS Teams / Control UI
              │
              ▼
   OpenClaw Gateway :18789
   ~/.openclaw/openclaw.json
        │           │            │
        ▼           ▼            ▼
  broker-proxy   builtin memory  WorkStack plugin
     :18790      (SQLite index   (JWT → hosted API)
        │         over Markdown)
        ▼           ▼
  IdentityAccess   workspace memory files
  + IntuitiveAI    + Obsidian vault
  Broker (hosted)  ~/obsidian
```

OpenClaw does not embed a chat model. Primary inference on the Mac is
`local-broker/DO-gpt6-luna` with fallback `local-broker/AzureGPT5.4-mini`.
Compaction no longer has its own model field. It uses the session model.
`COMPACTION_MODEL` is only an optional allowlist entry for an automation
override. GitHub Copilot stays off unless `GITHUB_COPILOT_ENABLED=true`.

## OpenClaw home layout

Important paths under `~/.openclaw`:

| Path | Role | Replicate in Docker? |
| --- | --- | --- |
| `openclaw.json` | Master config (contains live secrets today) | Yes, generated from env |
| `workspace/` | Bootstrap files + daily memory | Yes, templates |
| `plugin-skills/workstack/` | Task backend CLI + skill | Yes |
| `agents/main/agent/openclaw-agent.sqlite` | Sessions, transcripts, and the memory index | Volume only, created at runtime |
| `extensions/discord/` | `@openclaw/discord@2026.12.10` | Installed on first boot from the image tarball or npm |
| `extensions/` DuckDuckGo | `@openclaw/duckduckgo-plugin@2026.12.10` | Installed on first boot. Web search stays unwired without it |
| `memory/` | Older daily notes plus a migrated `main.sqlite` | Do not bake. Not the builtin index |
| `state/openclaw.sqlite` | Shared state, including monitor scratch | Volume only |
| `service-env/` | LaunchAgent env wrapper | Replaced by Compose env |
| `credentials/` | Copilot token, etc. | Volume, optional |
| `agents/main/qmd/` | Leftover QMD cache from the old backend | No. Doctor leaves nonempty QMD dirs in place |
| `skills/obsidian-openclaw-memory/` | Docs-only skill, disabled | No |

Gateway LaunchAgent command:

```
node .../openclaw/dist/index.js gateway --port 18789
```

Env wrapper injects `DISCORD_BOT_TOKEN` and `FAL_KEY`. `gateway.bind` is
`loopback` on the Mac.

`openclaw.json` records `meta.lastTouchedVersion` = `2026.12.10`. Migrations
recorded on the reference file are `modelPolicyAllowlist`,
`utilityModelSeparation`, `skillWorkshopPlugin`, and `skillLibraryToolSplit`.
`agents.defaults.heartbeat` is gone. The 30-minute check is automation job
`heartbeat-main`. `compaction` keeps transcript limits and memory flush, and
no longer accepts `mode` or `model`.

## Memory

**The Obsidian desktop app is not part of the runtime.**

What OpenClaw actually depends on:

1. Workspace Markdown: `MEMORY.md`, `USER.md`, and `memory/YYYY-MM-DD.md`.
2. Extra paths in `memory.search.extraPaths`. The Mac lists
   `/Users/seancorder/obsidian` (same inode as `~/Obsidian`).
3. A derived SQLite index at
   `~/.openclaw/agents/main/agent/openclaw-agent.sqlite`.
   That file also holds sessions and transcripts. Deleting it to "reset
   memory" destroys conversation history.
4. Bootstrap files injected into the system prompt: `AGENTS.md`, `SOUL.md`,
   `IDENTITY.md`, `USER.md`, `MEMORY.md`.

Live memory config:

```json
{
  "citations": "auto",
  "search": {
    "provider": "none",
    "extraPaths": ["/Users/seancorder/obsidian"]
  }
}
```

`provider: "none"` is deliberate keyword (FTS5) search. There is no embedding
provider and no QMD reranker. Vector search needs an embedding provider.
The supported zero-key replacement for QMD's local GGUF embeddings is the
llama.cpp provider with `memory.search.provider` = `"local"`. That is not
enabled on the reference machine, so new agents default to keyword search.
Set `MEMORY_SEARCH_PROVIDER` to opt in later.

Dreaming (bundled `memory-core`) is on by default. It promotes qualified
short-term signals into `MEMORY.md` and can write `DREAMS.md`. The default
heartbeat does not maintain memory files.

`USER.md` is a directive user model: current lines start with `Always`,
`Never`, or `Prefer`, with no date or status metadata. Replace a changed
directive in place and keep history in daily notes. The file has its own
4,000-character budget.

`.obsidian/` on the vault still has Dataview and Templater for a human using
the Obsidian GUI. OpenClaw never loads them. The `obsidian` and
`obsidian-openclaw-memory` skills stay disabled.

## Workspace files OpenClaw creates now

Current creation templates (package `docs/reference/templates/`):

| File | Status in 2026.12 |
| --- | --- |
| `AGENTS.md` | Required. Operating instructions. Local tool notes go in `## Tools`. |
| `SOUL.md` | Required. Persona. |
| `USER.md` | Optional, directive format. Loaded every session. |
| `IDENTITY.md` | Name, creature, vibe, emoji, avatar. |
| `MEMORY.md` | Optional curated memory. Main session only. |
| `memory/YYYY-MM-DD.md` | Daily log. Today's and yesterday's load on `/new` and `/reset`. |
| `DREAMS.md` | Written by dreaming when there is something to review. |
| `HEARTBEAT.md` | Retired. Doctor imports it into monitor scratch and removes the file. |
| `TOOLS.md` | Retired. Doctor merges customized notes into `AGENTS.md` and removes the file. |

The reference workspace still contains `HEARTBEAT.md` and `TOOLS.md` because
doctor has not archived them yet. `AGENTS.md` and `MEMORY.md` already describe
builtin memory. `TOOLS.md` still mentions QMD and `imageGenerationModel`;
those lines are stale. New agents seeded by this repo follow the 2026.12
templates and keep the tenant conventions (WorkStack, vault placement,
assignment rules, portrait routing) inside `AGENTS.md`.

This repo also keeps project files OpenClaw does not special-case:
`POLICIES.md`, `ARCHIVE.md`, `DECISIONS.md`, `TEAM.md`, `TEAM-SUMMARY.md`.

`agents.defaults.imageGenerationModel` was renamed to
`agents.defaults.mediaModels.image`. The Mac config already uses `mediaModels`.

## Discord

Configured in `openclaw.json` → `channels.discord` and via `DISCORD_BOT_TOKEN`
in the LaunchAgent env.

Live policy:

- enabled
- `dmPolicy: allowlist` with one user snowflake
- one guild, `requireMention: true`
- streaming mode `progress`
- owner commands: `discord:<same user id>`

The Mac config stores the bot token in plaintext in `openclaw.json`. Docker
keeps the documented env SecretRef:

```json
{ "source": "env", "provider": "default", "id": "DISCORD_BOT_TOKEN" }
```

MS Teams is configured and running on the Mac. It stays out of scope for
this Docker cut.

## Local broker proxy

Source: `/Users/seancorder/Projects/IntuitiveAIBroker/tools/local-broker-proxy/`

Unchanged from the August evaluation, except the model catalog now includes
`DO-gpt6-luna` (context window 1,000,000, max tokens 8192) and that model is
the primary.

```
models.providers.local-broker.baseUrl = http://127.0.0.1:18790
api = openai-completions
apiKey = local-dev-broker-key   # ignored; proxy strips Authorization
```

Live URLs:

- IdentityAccess: `https://ipdash.intuitiveperception.com/api/auth`
- Broker: `https://ipdash.intuitiveperception.com/api/broker`
- Tenant: `dev`

`proxy2.py` binds `127.0.0.1:18790` on the Mac. The Docker copy binds
`0.0.0.0` inside the container and requires env vars. Compose publishes it
on the host loopback only.

WorkStack uses the same agent id and secret against IdentityAccess.

## macOS-specific pieces that change in Docker

| Mac | Docker / Ubuntu |
| --- | --- |
| LaunchAgent plist | Compose `restart: unless-stopped` |
| CLI re-exec on Node `v24.24.0` | Official Node `24.24.0` tarball (amd64 and arm64) |
| `gateway.bind = loopback` | `lan` (container port publish) |
| `127.0.0.1:18790` broker | Compose DNS `http://broker-proxy:18790` |
| `proxy2.py` bind 127.0.0.1 | bind `0.0.0.0` |
| `HOME=/Users/seancorder` | `/home/openclaw` |
| State dir `~/.openclaw` | `OPENCLAW_STATE_DIR=/home/openclaw/.openclaw` |
| Case-insensitive `obsidian` / `Obsidian` | One path: `/data/obsidian` |
| Apple skills (already disabled) | Stay disabled |
| GitHub Copilot enabled on the Mac | Off unless `GITHUB_COPILOT_ENABLED=true` |
| QMD GGUF cache | Not used. Builtin index is created in the agent SQLite file |
| `HEARTBEAT.md` / `TOOLS.md` | Not seeded. Checklist is the `heartbeat-main` automation scratch |

### `OPENCLAW_HOME` means something else now

`OPENCLAW_HOME` replaces the account home. The state directory is
`$OPENCLAW_HOME/.openclaw` unless `OPENCLAW_STATE_DIR` is set. This repo used
to set `OPENCLAW_HOME=/home/openclaw/.openclaw`. That hides `openclaw.json`
at `/home/openclaw/.openclaw/.openclaw/openclaw.json`.
Compose sets `OPENCLAW_STATE_DIR` and the entrypoint drops a legacy
`OPENCLAW_HOME` that points at the state directory.

## Secrets currently stored in plaintext on the Mac

Do not copy these into the image or this repo. They live in:

- `~/.openclaw/openclaw.json` — Discord token, Teams password, gateway token
- `~/.openclaw/service-env/ai.openclaw.gateway.env` — Discord token, FAL key
- `~/Projects/IntuitiveAIBroker/tools/local-broker-proxy/launch.sh` — agent secret
- `~/.openclaw/plugin-skills/workstack/.workstack-config.json` — same agent secret

Docker injects them from `.env` / the environment only.

## Intentionally not in this Docker cut

- MS Teams channel
- Canvas host
- GitHub Copilot
- FAL image generation (wired, off unless `FAL_KEY` is set)
- llama.cpp local embeddings (keyword search matches the reference install)
- Live session transcripts, media, and personal daily notes
- The Obsidian Electron app
- GoalTaskManager (deprecated)
- QMD and mcporter
