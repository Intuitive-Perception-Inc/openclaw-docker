# HEARTBEAT.md - Checklist

Run on heartbeat/cron wakes. Full runbook: `{{OBSIDIAN_VAULT}}/Operations/openclaw-heartbeat-runbook.md`

## Every wake

1. Ensure daily note: `mkdir -p memory && touch "memory/$(date +%F).md"`
2. Sync WorkStack: `bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh sync`
3. Urgent items: `bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh list high-priority` — flag OVERDUE / DUE TODAY / DUE TOMORROW
4. Blocked/waiting tags in cache — ask {{USER_NAME}} if anything is stuck

## Weekday full brief

5. Optional local weather: `curl -s "wttr.in/{{WEATHER_LOCATION}}?format=%l:+%c+%t+(feels+like+%f),+%w+wind,+%p+precipitation"`
6. Post a brief Discord update if urgent items or notable blockers; otherwise `HEARTBEAT_OK`

## Weekly (Monday)

7. Review recent daily notes: `ls -1 memory/*.md | tail -7`
8. Distill into `MEMORY.md` (curated, ~3–5 KB). QMD re-embed is handled by OpenClaw — do not run manual `qmd embed`.

## Monthly (1st)

9. Summarize completed WorkStack items from cache → `ARCHIVE.md`

## Rules

- Read cache only (`summary.md`); never hit API directly during heartbeat.
- WorkStack is sole task source. Reply `HEARTBEAT_OK` when nothing needs {{USER_NAME}}'s attention.
