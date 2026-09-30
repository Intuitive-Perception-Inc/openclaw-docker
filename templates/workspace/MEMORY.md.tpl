# MEMORY.md - Long-Term Curated Memories

Durable non-profile facts that help {{ASSISTANT_NAME}} help {{USER_NAME}}. Preferences belong in `USER.md`. Rules live in `AGENTS.md`.

Load this file only in the main private session. Do not load it in group chats.

---

## Identity

- **Assistant:** {{ASSISTANT_NAME}}
- **Human:** {{USER_NAME}} ({{USER_TIMEZONE}})
- **Company:** {{COMPANY_NAME}}

---

## System

- **Tasks:** WorkStack via `{{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh`
- **Cache:** `{{OPENCLAW_HOME}}/plugin-skills/workstack/.workstack-cache/<tenant>/`
- **Docs:** `{{OBSIDIAN_VAULT}}/` (indexed by builtin memory search; Markdown stays authoritative)
- **Daily logs:** `memory/YYYY-MM-DD.md`
- **Memory index:** per-agent SQLite at `agents/main/agent/openclaw-agent.sqlite`. Rebuild with `openclaw memory index --force` when the provider or sources change. Do not delete that database to reset memory.

---

## Durable Learnings

- Do not duplicate WorkStack items in markdown memory files.
- If recent daily notes are sparse, rely on curated memory plus live sources. Do not invent continuity.
- WorkStack is the sole task backend. GoalTaskManager remains deprecated.
- Dreaming promotes qualified short-term signals into this file. Keep it a curated summary, about 3–5 KB.
- **Last memory maintenance:** _(none yet)_

---

## Communication

- Warm, direct, human. Concise and opinionated when it fits.
- Avoid duplicating WorkStack items in memory.

---

Trim stale priorities as work shifts.
