# Heartbeat scratch

Loaded into the `heartbeat-main` automation scratch with:

```bash
openclaw automations scratch <jobId> --file {{OBSIDIAN_VAULT}}/Operations/heartbeat-scratch.md
```

Find `<jobId>` with `openclaw automations list --all`. OpenClaw does not read `HEARTBEAT.md`.

## Every wake

1. Ensure today's daily note exists: `memory/YYYY-MM-DD.md`.
2. Sync WorkStack: `bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh sync`
3. Urgent items: `bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh list high-priority`. Flag OVERDUE, DUE TODAY, and DUE TOMORROW.
4. If blocked or waiting items are stuck, ask {{USER_NAME}}.

## Weekday full brief

5. Optional local weather: `curl -s "wttr.in/{{WEATHER_LOCATION}}?format=%l:+%c+%t+(feels+like+%f),+%w+wind,+%p+precipitation"`
6. Post a brief Discord update if something is urgent. Otherwise reply `NO_REPLY`.

## Weekly (Monday)

7. Review the last seven daily notes.
8. Fold stable directives into `USER.md` and durable non-profile facts into `MEMORY.md`. Dreaming also promotes qualified signals. Do not run a manual reindex unless `openclaw memory status` says the index is stale.

## Monthly (1st)

9. Summarize completed WorkStack items into `ARCHIVE.md`.

## Rules

- Read the WorkStack cache (`summary.md`). Do not call the WorkStack API directly during heartbeat.
- WorkStack is the only task source.
- Reply `NO_REPLY` when nothing needs {{USER_NAME}}'s attention.
