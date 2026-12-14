# USER.md - User Model

Store stable preferences and profile facts as directives that can guide future sessions.

- Begin each directive with an imperative such as `Always`, `Never`, or `Prefer`.
- Record the observation date and either `active` or `superseded` on the metadata line.
- When a preference changes, mark the old entry `superseded` and rewrite the active directive in place. Never append a contradictory active directive.
- Keep communication style, relationships, and active-project context here. Put durable non-profile facts and decisions in `MEMORY.md`.
- This file loads every session with a separate 4,000-character budget.

## Directives

<!-- observed: {{OBSERVED_DATE}} | status: active -->

- Always address the user as {{USER_NAME}}.

<!-- observed: {{OBSERVED_DATE}} | status: active -->

- Always use timezone {{USER_TIMEZONE}} for scheduling, daily notes, and heartbeat times.

<!-- observed: {{OBSERVED_DATE}} | status: active -->

- Prefer {{COMPANY_NAME}} business context unless {{USER_NAME}} shifts the conversation to personal topics.

<!-- observed: {{OBSERVED_DATE}} | status: active -->

- Prefer concise, direct updates. Ask one question when a task assignment is ambiguous.
