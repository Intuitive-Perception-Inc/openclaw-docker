# WorkStack OpenClaw Integration

**Status:** v1.0 — plugin + skill + installer  
**Auth:** IdentityAccess agent JWT (same pattern as GoalTaskManager)

---

## Architecture

```
OpenClaw (SKILL.md — natural language)
    ↓
workstack-plugin.sh
    ├── summary.md          ← GET /workstack/summary?format=markdown
    ├── work-items.json     ← GET /workstack/work-items
    ├── agent-token-*.json  ← POST IdentityAccess /platform/identity/agents/token
    └── .workstack-config.json
    ↓
WorkStack API (default http://localhost:5246)
```

---

## Install

```bash
cd IntuitiveAIServices.OpenClawIntegration/openclaw

bash install-workstack.sh \
  --tenant-id YOUR_TENANT \
  --agent-id YOUR_AGENT \
  --agent-secret YOUR_SECRET \
  --workstack-url http://localhost:5246 \
  --identity-url http://localhost:5201
```

**Tenant id is mandatory** and must match:

- WorkStack data (`tenantId` on work items)
- Agent registration in IdentityAccess (`auth.agent.tenantId`)

There is no global tenant — each deployment/client sets its own.

---

## Verify services

```bash
# WorkStack host
curl http://localhost:5246/

# Summary (requires auth in production)
curl -H "Authorization: Bearer $TOKEN" \
     -H "X-Tenant-Id: YOUR_TENANT" \
     "http://localhost:5246/workstack/summary?tenantId=YOUR_TENANT&format=markdown"

# Plugin
bash ~/.openclaw/plugin-skills/workstack/workstack-plugin.sh status
bash ~/.openclaw/plugin-skills/workstack/workstack-plugin.sh auth-refresh
bash ~/.openclaw/plugin-skills/workstack/workstack-plugin.sh sync
bash ~/.openclaw/plugin-skills/workstack/workstack-plugin.sh summary
```

---

## Installed layout

```
~/.openclaw/plugin-skills/workstack/
├── workstack-plugin.sh      # Implementation
├── plugin.sh                # Launcher
├── SKILL.md                 # OpenClaw skill
├── INTEGRATION.md           # This file
├── README.md
├── MANIFEST.md
├── .workstack-config.json   # Runtime config
└── .workstack-cache/
    └── <tenant>/
        ├── summary.md
        ├── work-items.json
        ├── last-sync.txt
        └── agent-token-<agent>.json
```

---

## Sync behavior

On `ws-sync`:

1. Fetch markdown summary → `summary.md`
2. Fetch all authorized work items → `work-items.json` wrapper
3. Update `last-sync.txt` epoch

Triggers:

- Manual: `ws-sync` / `ws-sync --force`
- Stale reads: TTL from `cache.ttl` (default 3600s)
- Writes: when `cache.syncOnWrite` is true

---

## GTM coexistence

- GTM plugin remains at `plugin-skills/goaltaskmanager/` for transition.
- Run `ws-migrate-gtm` once per tenant, then `ws-sync --force`.
- Disable GTM skill in OpenClaw when fully cut over.

---

## Troubleshooting

| Symptom | Check |
|---------|--------|
| Empty summary | Wrong `tenant.id`, auth, or no data for tenant |
| 401 / 403 | `ws-auth-refresh`, agent secret, tenant header |
| Update fails | PUT needs full item — plugin loads GET first |
| Personal items missing | Agent JWT must map to a principal with personal access |

---

## Related code

| Component | Location |
|-----------|----------|
| Summary API | `Modules.WorkStack/Endpoints/WorkStackSummaryEndpoints.cs` |
| Work items API | `Modules.WorkStack/Endpoints/WorkItemEndpoints.cs` |
| Plugin source | `openclaw/plugins/workstack/workstack-plugin.sh` |
| Installer | `openclaw/install-workstack.sh` |