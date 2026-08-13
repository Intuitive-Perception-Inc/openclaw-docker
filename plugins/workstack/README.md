# WorkStack OpenClaw Plugin

Service-scoped plugin for **IntuitiveAIServices.WorkStack.Service**.

## What it does

- Caches **markdown summary** (`GET /workstack/summary`) for instant OpenClaw overviews
- Uses **summary-first sync** by default to reduce payload size and broker pressure
- Fetches **work item details on demand** (`ws-get`, `ws-list`) instead of re-syncing full item JSON each write
- Supports optional full work-item cache via `cache.syncWorkItems=true`
- Issues and caches **agent JWTs** from IdentityAccess
- Exposes a stable CLI (`ws-summary`, `ws-create`, …)

## Install (recommended)

From the repo root:

```bash
bash IntuitiveAIServices.OpenClawIntegration/openclaw/install-workstack.sh \
  --tenant-id YOUR_TENANT \
  --agent-id YOUR_AGENT_ID \
  --agent-secret YOUR_ONE_TIME_SECRET
```

Optional flags:

| Flag | Default | Description |
|------|---------|-------------|
| `--workstack-url` | `http://localhost:5246` | WorkStack API base URL |
| `--identity-url` | `http://localhost:5201` | IdentityAccess base URL |
| `--openclaw-path` | `~/.openclaw` | OpenClaw workspace |

**Tenant ID is required** — use the same value your WorkStack data and agent credentials use (e.g. `acme`, `contoso`, `dev`). It is not hardcoded by the plugin.

If you are installing against the hosted WorkStack service, pass:

```bash
--workstack-url http://ipdash.intuitiveperception.com:5008
```

## Verify

```bash
bash ~/.openclaw/plugin-skills/workstack/workstack-plugin.sh status
bash ~/.openclaw/plugin-skills/workstack/workstack-plugin.sh auth-refresh
bash ~/.openclaw/plugin-skills/workstack/workstack-plugin.sh sync
bash ~/.openclaw/plugin-skills/workstack/workstack-plugin.sh summary
```

`sync` always refreshes the markdown summary. In default summary-first mode it skips full work-item cache refreshes; set `cache.syncWorkItems=true` if you need full JSON caching for local/offline workflows.

## Use in OpenClaw

1. Install copies `SKILL.md` into the plugin folder.
2. Point OpenClaw at `~/.openclaw/plugin-skills/workstack/SKILL.md`.
3. For shell operations, `source ~/.openclaw/plugin-skills/workstack/workstack-plugin.sh`.

## Configuration file

`~/.openclaw/plugin-skills/workstack/.workstack-config.json`

Edit `tenant.id`, `auth.agent.*`, or URLs when environments change. Run `ws-config-tenant` / `ws-config-backend` from a sourced session for quick updates.

## Migrate from GoalTaskManager

After GTM data exists for the tenant:

```bash
ws-migrate-gtm
ws-sync --force
```

Work item **IDs will change** — always re-sync after migration.

## Development

- Change behavior in **`workstack-plugin.sh`** only.
- User-facing docs: **`openclaw/skill/workstack/SKILL.md`** (copied on install).
- Architecture notes: **`openclaw/skill/workstack/INTEGRATION.md`**.