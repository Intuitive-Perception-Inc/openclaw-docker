# OpenClaw Heartbeat Runbook

**Workspace checklist:** `{{WORKSPACE_DIR}}/HEARTBEAT.md` (injected on heartbeat runs only)

## Architecture

Work item data comes from the **WorkStack plugin cache**.

- **Summary cache:** `{{OPENCLAW_HOME}}/plugin-skills/workstack/.workstack-cache/<tenant>/summary.md`
- **Updated on:** create/update/delete + heartbeat syncs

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

Cache reads replace parsing markdown task lists. Always sync before read; never query the API directly during heartbeat.
