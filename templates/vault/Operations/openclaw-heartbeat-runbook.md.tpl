# OpenClaw Heartbeat Runbook

Heartbeat config lives in `agents.defaults.heartbeat` (`every: 30m`, `isolatedSession: true`, `lightContext: true`).

The checklist is the heartbeat monitor scratch, not a workspace file. OpenClaw 2026.9 does not read `HEARTBEAT.md`. `openclaw doctor --fix` archives a leftover `HEARTBEAT.md` into monitor scratch.

Scratch seed: `{{OBSIDIAN_VAULT}}/Operations/heartbeat-scratch.md`

```bash
openclaw automations list --all
openclaw automations scratch <jobId> --file {{OBSIDIAN_VAULT}}/Operations/heartbeat-scratch.md
```

## Architecture

Work item data comes from the **WorkStack plugin cache**.

- **Summary cache:** `{{OPENCLAW_HOME}}/plugin-skills/workstack/.workstack-cache/<tenant>/summary.md`
- **Updated on:** create, update, delete, and heartbeat syncs

## Manual Commands

```bash
bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh status
bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh sync
bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh summary
bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh list high-priority
```

## Example Briefing Format

```
Heartbeat Status (YYYY-MM-DD HH:MM)

Cache synced: N work items

HIGH PRIORITY DUE TODAY/TOMORROW:
  - [Task] — due [date]

MONITORED: [blocked/waiting items or "none"]
```

## Token Notes

Cache reads replace parsing markdown task lists. Sync before read. Do not query the API directly during heartbeat.

Quiet hours and `NO_REPLY` when nothing is urgent. Dreaming maintains long-term memory. The heartbeat does not re-embed a search index.
