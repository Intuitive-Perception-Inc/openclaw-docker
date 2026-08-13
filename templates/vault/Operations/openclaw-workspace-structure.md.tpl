# OpenClaw Workspace Structure

Lean workspace for injected context. Everything else lives in `{{OBSIDIAN_VAULT}}/`.

## Workspace Root (12 core files)

| File | Purpose |
| --- | --- |
| AGENTS.md | Contract, policies, source-of-truth rules |
| SOUL.md | Persona and tone |
| POLICIES.md | Pointer to AGENTS.md |
| IDENTITY.md | Assistant metadata |
| USER.md | Human profile |
| MEMORY.md | Curated long-term memory |
| HEARTBEAT.md | Heartbeat checklist |
| TOOLS.md | Local paths and commands |
| ARCHIVE.md | Completed work summary |
| DECISIONS.md | Active decisions (3-month lifecycle) |
| TEAM.md | Team profiles |
| TEAM-SUMMARY.md | Quick team reference |

## Approved Folders

```
workspace/
├── memory/       # daily logs YYYY-MM-DD.md
├── skills/       # workspace-local skills
├── scripts/      # validation automation
└── _archived/    # superseded workspace files
```

## External Obsidian Vault

**Location:** `{{OBSIDIAN_VAULT}}/`

```
obsidian/
├── Projects/[ProjectName]/
├── Operations/
└── Research/
```

## Placement Decision Tree

1. Core contract/persona file? → workspace root
2. Daily log? → `memory/YYYY-MM-DD.md`
3. Task doc? → `obsidian/Projects/[Project]/TASK-*.md`
4. Project doc? → `obsidian/Projects/[Project]/`
5. Ops/audit/runbook? → `obsidian/Operations/`
6. Old/superseded? → `workspace/_archived/`

## Tasks

**WorkStack only.** No markdown task duplicates.

## QMD

Vault is indexed via OpenClaw `memory.qmd`. Retrieval layer only.
