# TOOLS.md - Local Quick Reference

## WorkStack

```bash
bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh sync
bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh summary
bash {{OPENCLAW_HOME}}/plugin-skills/workstack/workstack-plugin.sh list high-priority
```

Skill: `workstack` | Config: `{{OPENCLAW_HOME}}/plugin-skills/workstack/.workstack-config.json`

## Memory & Search

- **Curated:** `MEMORY.md`
- **Daily logs:** `memory/YYYY-MM-DD.md`
- **Obsidian vault:** `{{OBSIDIAN_VAULT}}/`
- **QMD:** managed by OpenClaw (`memory.qmd` in `openclaw.json`; 30m update / 60m embed)
- **`memory_search` corpus:** default / `corpus=all` searches workspace memory **and** Obsidian. `corpus=memory` is workspace-only (`MEMORY.md` + `memory/*.md`).

## Image Generation

Use `image_generate` when the `fal` plugin is enabled (`FAL_KEY` set). Config: `openclaw.json` → `agents.defaults.imageGenerationModel`.

## Workspace Validation

```bash
bash {{WORKSPACE_DIR}}/scripts/workspace-validation.sh
```

## Broker

OpenClaw talks to the in-compose proxy at `http://broker-proxy:18790`. The proxy mints IdentityAccess JWTs and forwards to the remote IntuitiveAIBroker. Do not put a JWT in `openclaw.json`.
