# WorkStack Plugin Manifest

- **Plugin:** `workstack`
- **Service:** `IntuitiveAIServices.WorkStack.Service`
- **Scope:** Work items, notes, tenant summary, GTM migration
- **Auth:** Agent JWT (`auth.mode=agentJwt`)
- **Headers:** `Authorization: Bearer <token>` + `X-Tenant-Id`
- **Entrypoint:** `workstack-plugin.sh`
- **Launcher:** `plugin.sh` (delegates to `workstack-plugin.sh`)

## Managed files

| File | Purpose |
|------|---------|
| `workstack-plugin.sh` | Cache, auth, API, CLI — primary iteration target |
| `.workstack-config.json` | Tenant, URLs, agent credentials, defaults |
| `plugin.sh` | Thin compatibility launcher |
| `README.md` | Install and operator guide |
| `.plugin-config.json` | Tooling / discovery metadata |

## API surfaces used

- `GET /workstack/summary?tenantId=&format=markdown|json`
- `GET /workstack/work-items?tenantId=`
- `POST/PUT/DELETE /workstack/work-items`
- `POST/GET /workstack/notes`
- `POST /workstack/work-items/migrate/gtm`

## Install target

`~/.openclaw/plugin-skills/workstack/` (via `openclaw/install-workstack.sh`)