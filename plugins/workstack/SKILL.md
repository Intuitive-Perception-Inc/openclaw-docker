---
name: workstack
description: Manage flexible work items (goals, projects, tasks, todos) via WorkStack with Personal/Business scopes and local caching
version: 1.0.0
tags:
  - productivity
  - work-management
  - work-items
  - tasks
author: OpenClaw
backend: "http://localhost:5246"
cacheLocation: "~/.openclaw/plugin-skills/workstack/.workstack-cache"
---

# WorkStack Skill

**Architecture:** OpenClaw → `workstack-plugin.sh` (cache + CLI) → IdentityAccess (agent JWT) → WorkStack API

**Tenant:** Always taken from `.workstack-config.json` (`tenant.id`). Each client/environment uses its own tenant id — never assume `dev` or `public`.

## Quick start (operator)

```bash
# One-time install (set YOUR tenant and agent credentials)
bash openclaw/install-workstack.sh --tenant-id YOUR_TENANT --agent-id AGENT --agent-secret SECRET

source ~/.openclaw/plugin-skills/workstack/workstack-plugin.sh
ws-auth-refresh
ws-sync
ws-summary
```

## Quick start (OpenClaw behavior)

| User says | You do |
|-----------|--------|
| "What am I working on?" | `ws-summary` (cache only) |
| "Show incomplete business tasks" | `ws-list business` then filter `isCompleted == false` |
| "Mark work item 5 complete" | `ws-update 5 --complete` |
| "Update work item 21 description to ..." | `ws-update 21 --description "..."` |
| "Make item 42 blocked by item 18" | `ws-add-link 42 18 --type BlockedBy` |
| "Add a personal todo: buy milk" | `ws-create "buy milk" --kind Todo --scope Personal` |

---

## Mental model (read this first)

WorkStack replaces separate Goal / Project / Task APIs with a single **work item** row:

| Field | Meaning |
|-------|---------|
| **ItemKind** | What it is: `Goal`, `Project`, `Task`, `Todo`, `Epic`, `Bug`, … |
| **VisibilityScope** | Who it applies to: `Personal` vs `Business` (team scopes later) |
| **ParentId** | Optional hierarchy (e.g. Task under Project under Goal) |
| **Status / Priority / DueDate / AssignedTo** | Workflow fields (strings, tenant-flexible) |

**Personal** items are owned by a user/agent principal. **Business** items are shared team work.

Do **not** call legacy GTM routes (`/goals`, `/tasks`). Use work item ids from WorkStack.

---

## GTM vocabulary bridge

Users may still say "goal", "project", or "task". Map as follows:

| User language | Create / interpret as |
|---------------|------------------------|
| goal | `itemKind=Goal`, no parent |
| project | `itemKind=Project`, `--parent-id <goalId>` |
| task (team) | `itemKind=Task`, `--scope Business`, parent = project when known |
| personal todo / my todo | `itemKind=Todo`, `--scope Personal` |
| assign to … | `--assigned-to` (prefer `user:id` or `agent:id` format) |

After **GTM migration**, ids change. Run `ws-migrate-gtm` then `ws-sync --force` and use new ids only.

---

## Data access rules

1. **Summary / overview / standup** → `ws-summary` (markdown cache).
2. **Lists** (priority, due, scope) → `ws-list <filter>` (targeted API calls).
3. **Single item detail** → `ws-get <id>` (on-demand API; optional local hit when full cache enabled).
4. **Create / update / delete / notes** → plugin write commands → API → summary cache refresh if configured.
5. **Stale cache** (> TTL, default 1h) → plugin auto-runs `ws-sync` on next read.

If `tenant.id` or agent secret is wrong, writes fail with HTTP errors — check `ws-status`.

---

## Plugin commands (shell)

### Read

```bash
ws-summary
ws-list                    # all visible items (compact)
ws-list high-priority
ws-list incomplete
ws-list personal
ws-list business
ws-list due-this-week
ws-list task               # filter by item kind
ws-get 42
```

### Write

```bash
ws-create "Q2 planning" --kind Goal --scope Business
ws-create "Draft spec" --kind Task --scope Business --parent-id 3 --priority high --due 2026-06-15
ws-create "Call dentist" --kind Todo --scope Personal
ws-update 42 --complete
ws-update 42 --priority critical --due-date 2026-06-20
ws-update 42 --parent-id 3 --parent-kind Project
ws-update 42 --description "Updated goal statement"
ws-delete 42
```

### Links (dependencies)

```bash
ws-add-link 42 18 --type BlockedBy
ws-list-links --from 42
ws-delete-link 15
```

### Notes

```bash
ws-add-note 42 "Blocked waiting on API keys"
ws-list-notes 42
```

### Migration & maintenance

```bash
ws-migrate-gtm
ws-sync
ws-sync --force
ws-status
ws-auth-refresh
ws-config-tenant acme
ws-config-backend http://workstack.example:5246
ws-help
```

---

## Natural language examples

**"Show me a summary"** → `ws-summary`

**"What's high priority this week?"** → `ws-list high-priority` (narrow to due week in prose if needed)

**"Create a business task under project 8: Review contracts (high, due Friday)"** →  
`ws-create "Review contracts" --kind Task --scope Business --parent-id 8 --priority high --due 2026-06-07`

**"I'm done with item 12"** → `ws-update 12 --complete` → confirm briefly

**"Update item 21 description to clarify success criteria"** → `ws-update 21 --description "clarify success criteria"`

**"Set item 42 under project 8"** → `ws-update 42 --parent-id 8 --parent-kind Project`

**"Task 42 is blocked by task 18"** → `ws-add-link 42 18 --type BlockedBy`

**"Add a note on 12: waiting for legal"** → `ws-add-note 12 "waiting for legal"`

---

## Clarification policy

Ask before creating when unclear:

- Personal or business scope?
- Parent work item id (which goal/project)?
- Item kind (Task vs Todo vs Project)?
- Priority and due date?

---

## Configuration (not hardcoded)

File: `~/.openclaw/plugin-skills/workstack/.workstack-config.json`

| Key | Purpose |
|-----|---------|
| `tenant.id` | **Required** — all API `tenantId` query/body values |
| `auth.agent.*` | IdentityAccess agent JWT |
| `services.workStack.baseUrl` | API root |
| `defaults.itemKind` / `visibilityScope` | Create defaults when flags omitted |
| `cache.syncWorkItems` | Optional full work-item JSON cache (`false` = summary-first default) |

---

## API reference (for debugging)

| Operation | HTTP |
|-----------|------|
| Summary | `GET /workstack/summary?tenantId=&format=markdown` |
| List | `GET /workstack/work-items?tenantId=` |
| Get | `GET /workstack/work-items/{id}?tenantId=` |
| Create | `POST /workstack/work-items` |
| Update | `PUT /workstack/work-items/{id}?tenantId=` (full body) |
| Delete | `DELETE /workstack/work-items/{id}?tenantId=` |
| Notes | `POST/GET /workstack/notes` |
| Migrate GTM | `POST /workstack/work-items/migrate/gtm` |

Headers: `Authorization: Bearer <token>`, `X-Tenant-Id: <tenant.id>`

---

## Iteration guide

| Change | Edit |
|--------|------|
| Cache / CLI / API | `workstack-plugin.sh` |
| User-facing behavior | This `SKILL.md` |
| Install / config template | `install-workstack.sh` |
| Summary format on server | WorkStack `WorkStackSummaryEndpoints.cs` |

**Version:** 1.0.0  
**Plugin path:** `~/.openclaw/plugin-skills/workstack/workstack-plugin.sh`