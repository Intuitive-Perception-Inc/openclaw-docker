# Per-tenant customization

Fill `.env` (never commit it). Templates are rendered into `data/` on first
start. After that, edit the files on the volume — a later master program
will do the same.

## Required for a working agent

| Variable | What it is | Where it is used |
| --- | --- | --- |
| `TENANT_ID` | IdentityAccess / WorkStack tenant | broker-proxy, WorkStack |
| `AGENT_ID` | IdentityAccess agent id | broker-proxy (JWT mint) |
| `AGENT_SECRET` | Agent secret (one-time / stored) | broker-proxy |
| `IDENTITY_ACCESS_URL` | Auth base URL | broker-proxy, WorkStack |
| `BROKER_URL` | Real IntuitiveAIBroker base URL | broker-proxy upstream |
| `OPENCLAW_GATEWAY_TOKEN` | Token for Control UI + CLI | `openclaw.json` gateway.auth |
| `DISCORD_BOT_TOKEN` | Discord bot token | OpenClaw channel (env) |
| `DISCORD_ALLOW_FROM` | Owner Discord user snowflake | DM allowlist |
| `DISCORD_GUILD_ID` | Server id the bot should join | `channels.discord.guilds` |
| `DISCORD_OWNER` | e.g. `discord:123…` | owner commands |

Generate a gateway token with `./scripts/new-env.sh`.

## Strongly recommended

| Variable | Default | Notes |
| --- | --- | --- |
| `ASSISTANT_NAME` | Darling | `IDENTITY.md`, `ui.assistant` |
| `USER_NAME` | Sean | `USER.md`, `AGENTS.md` |
| `USER_TIMEZONE` | America/Chicago | container `TZ`, heartbeat |
| `COMPANY_NAME` | Intuitive Perception Inc. | `USER.md` |
| `PRIMARY_MODEL` | `local-broker/DO-DeepSeek-V4-Flash` | must exist on the broker |
| `FALLBACK_MODEL` | `local-broker/AzureGPT5.4-mini` | |
| `WORKSTACK_ENABLED` | true | set false to skip the plugin |
| `WORKSTACK_API_URL` | hosted WorkStack | |
| `WORKSTACK_AGENT_ID` | falls back to `AGENT_ID` | |
| `WORKSTACK_AGENT_SECRET` | falls back to `AGENT_SECRET` | |

## Optional

| Variable | Effect if set |
| --- | --- |
| `FAL_KEY` | Enables the `fal` image-generation plugin |
| `GITHUB_COPILOT_ENABLED=true` | Enables Copilot models (needs extra auth on the volume) |
| `WEATHER_LOCATION` | Heartbeat weather hint |
| `FORCE_SEED=1` | Re-copy templates (overwrites tenant markdown) |

## Files a master program should treat as tenant data

```
data/openclaw/workspace/AGENTS.md
data/openclaw/workspace/IDENTITY.md
data/openclaw/workspace/SOUL.md
data/openclaw/workspace/USER.md
data/openclaw/workspace/MEMORY.md
data/openclaw/workspace/HEARTBEAT.md
data/openclaw/workspace/TOOLS.md
data/openclaw/workspace/TEAM.md
data/openclaw/workspace/TEAM-SUMMARY.md
data/openclaw/workspace/DECISIONS.md
data/openclaw/workspace/ARCHIVE.md
data/openclaw/workspace/memory/*.md
data/obsidian/**/*.md
data/openclaw/openclaw.json          # advanced / last-resort
```

Restart the `openclaw` service after changing `openclaw.json`. Markdown
workspace files are re-read on the next session / heartbeat; no rebuild.

## Discord bot checklist (per tenant)

1. Create a Discord application + bot at https://discord.com/developers/applications
2. Enable Message Content Intent and Server Members Intent
3. Copy the bot token into `DISCORD_BOT_TOKEN`
4. Invite the bot to the tenant guild with bot + applications.commands scopes
5. Put the guild id in `DISCORD_GUILD_ID` and the owner's user id in `DISCORD_ALLOW_FROM`

## What must not be baked into the image

- Discord tokens
- Gateway tokens
- Agent secrets / `launch.sh`
- FAL keys
- Teams credentials
- A tenant's MEMORY.md / daily notes / vault content
