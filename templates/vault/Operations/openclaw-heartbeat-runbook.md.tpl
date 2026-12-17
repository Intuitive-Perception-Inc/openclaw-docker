# OpenClaw Heartbeat Runbook

Heartbeat is the automation job `heartbeat-main`: every 30 minutes, isolated session, light context, idle-only, scratch skipped when the checklist is empty. OpenClaw 2026.12 rejects `agents.defaults.heartbeat`. It does not read `HEARTBEAT.md`. `openclaw doctor --fix` can import a leftover `HEARTBEAT.md` into scratch when you run it interactively.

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
