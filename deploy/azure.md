# Azure (later)

Target: one Ubuntu 24.04 VM running this Compose file for one tenant.
Official OpenClaw Azure docs install the gateway with the installer
script; this project uses Docker Compose instead so the broker proxy and
templated workspace travel with it.

## VM size

- **Minimum:** `Standard_B2s` (2 vCPU / 4 GB)
- **Comfortable:** `Standard_B2ms` or D-series with 8 GB
- Image: Ubuntu 24.04 LTS
- Disk: 40 GB+ Premium SSD (sessions, the memory index, and the vault)
- NIC: private IP; public IP only if you skip Azure Bastion / App Gateway

## Network

NSG suggestions:

| Port | Source | Purpose |
| --- | --- | --- |
| 22 | Bastion / your IP | SSH |
| 80 / 443 | Internet | reverse proxy → gateway |
| 18789 | none (or your IP for debug) | prefer via 443 |
| 18790 | none | broker proxy stays on loopback |

## Host bootstrap

Same Docker install as [digitalocean.md](digitalocean.md):

```bash
curl -fsSL https://get.docker.com | sh
systemctl enable --now docker
```

Clone this repo, fill `.env`, `make up`.

## Persistent disk

Mount a data disk at `/var/lib/openclaw` and point Compose at it:

```bash
export OPENCLAW_DATA_DIR=/var/lib/openclaw/data
./scripts/prepare-data-dir.sh
```

Then change `docker-compose.yml` volume sources (or add a
`docker-compose.override.yml`) to use `/var/lib/openclaw/data/...`.

That disk is what you snapshot for backup.

## Azure-specific later work (not in this cut)

- Azure Files / disk snapshots for `data/`
- Key Vault → `.env` injection instead of a file on disk
- Container Apps / ACA only after long-lived Discord WebSocket behaviour
  is proven on a VM (the Mac install is a long-running process, not a
  request-scoped function)
