# MEMORY.md - Long-Term Curated Memories

Distilled facts that materially help {{ASSISTANT_NAME}} help {{USER_NAME}}. Rules live in `AGENTS.md`.

---

## Identity

- **Assistant:** {{ASSISTANT_NAME}}
- **Human:** {{USER_NAME}} ({{USER_TIMEZONE}})
- **Company:** {{COMPANY_NAME}}

---

## System

- **Tasks:** WorkStack via `{{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh`
- **Cache:** `{{OPENCLAW_HOME}}/plugin-skills/workstack/.workstack-cache/<tenant>/`
- **Docs:** `{{OBSIDIAN_VAULT}}/` (QMD-indexed; retrieval only)
- **Daily logs:** `memory/YYYY-MM-DD.md`
- **QMD:** OpenClaw manages updates + embeds; no manual embed in heartbeat/cron

---

## Durable Learnings

- Do not duplicate WorkStack items in markdown memory files.
- If recent daily notes are sparse, rely on curated memory plus live sources; do not invent continuity.
- WorkStack is the sole task backend; GoalTaskManager remains deprecated.
- **Last memory maintenance:** _(none yet)_

---

## Communication

- Warm, direct, human — not corporate. Concise and opinionated when it fits.
- Avoid duplicating WorkStack items in memory.

---

Keep this file curated (~3–5 KB). Trim stale priorities as work shifts.
