# OpenClaw Workspace Structure

Lean workspace for injected context. Everything else lives in `{{OBSIDIAN_VAULT}}/`.

OpenClaw reads `AGENTS.md`, `SOUL.md`, `IDENTITY.md`, `USER.md`, and `MEMORY.md`. It does not read `HEARTBEAT.md` or `TOOLS.md`. Local tool notes belong in the `## Tools` section of `AGENTS.md`. Heartbeat instructions belong in the `heartbeat-main` automation scratch. `USER.md` keeps only current directives.

## Workspace Root

| File | Purpose |
| --- | --- |
| AGENTS.md | Contract, source-of-truth rules, local tool notes |
| SOUL.md | Persona and tone |
| POLICIES.md | Pointer to AGENTS.md |
| IDENTITY.md | Assistant name, vibe, emoji, portrait notes |
| USER.md | Directive user model (dated active / superseded) |
| MEMORY.md | Curated long-term memory (main session only) |
| ARCHIVE.md | Completed work summary |
| DECISIONS.md | Active decisions (3-month lifecycle) |
| TEAM.md | Team profiles |
| TEAM-SUMMARY.md | Quick team reference |

`DREAMS.md` appears when dreaming writes a diary entry. It is not required at seed time.

## Approved Folders

```
workspace/
├── memory/       # daily logs YYYY-MM-DD.md
├── skills/       # workspace-local skills
├── scripts/      # validation automation
└── _archived/    # superseded workspace files
```

## External Markdown Vault

**Location:** `{{OBSIDIAN_VAULT}}/`

```
obsidian/
├── Projects/[ProjectName]/
├── Operations/
└── Research/
```

The Obsidian desktop app is optional and is not installed in the container. Builtin memory search indexes this tree through `memory.search.extraPaths`.

## Placement Decision Tree

1. Core contract or persona file? → workspace root
2. Stable user preference? → `USER.md` directive
3. Durable non-profile fact? → `MEMORY.md`
4. Daily log? → `memory/YYYY-MM-DD.md`
5. Task doc? → `obsidian/Projects/[Project]/TASK-*.md`
6. Project doc? → `obsidian/Projects/[Project]/`
7. Ops, audit, or runbook? → `obsidian/Operations/`
8. Old or superseded? → `workspace/_archived/`

## Tasks

**WorkStack only.** No markdown task duplicates.

## Memory index

Builtin SQLite memory indexes `MEMORY.md`, `USER.md`, `memory/*.md`, and this vault. Keyword search is the default (`memory.search.provider` = `none`). The index is derived. Markdown files remain the source of truth.
