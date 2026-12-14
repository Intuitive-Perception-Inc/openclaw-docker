# Obsidian vault (headless)

This directory is a **markdown vault**. OpenClaw never talks to the Obsidian
desktop app. Builtin memory search indexes `**/*.md` here through
`memory.search.extraPaths`, and `memory_search` retrieves hits. The SQLite
index is derived. These Markdown files stay authoritative.

The `.obsidian/` folder is included so a human can later open this same
directory as an Obsidian vault (Dataview + Templater recommended). The
Electron app is **not** installed in the container.

## Folders

| Path | Purpose |
| --- | --- |
| `Operations/` | Runbooks and workspace structure |
| `Projects/` | Project docs, research, TASK-* files |
| `Clients/` | Client-specific notes |
| `Decisions/` | Optional extra decision notes |
| `Infrastructure/` | System notes |
| `Journal/` | Optional human journal |
| `Memory/` | Optional extra curated notes (workspace `MEMORY.md` is authoritative) |
| `Prompts/` | Prompt library |

## Opening on a desktop

1. Install Obsidian on a workstation (not in Docker).
2. Open vault folder → point it at this directory (or a synced copy).
3. Enable community plugins Dataview and Templater if desired.
