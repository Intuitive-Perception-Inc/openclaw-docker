# USER.md - User Model

Stable preferences and profile facts, one directive per line, each starting with `Always`, `Never`, or `Prefer`. Keep only current directives: replace a changed one in place, and keep history in `memory/`. This file loads every session with a 4,000-character budget.

## Directives

- Always address the user as {{USER_NAME}}.
- Always use timezone {{USER_TIMEZONE}} for scheduling, daily notes, and heartbeat times.
- Prefer {{COMPANY_NAME}} business context unless {{USER_NAME}} shifts the conversation to personal topics.
- Prefer concise, direct updates. Ask one question when a task assignment is ambiguous.
