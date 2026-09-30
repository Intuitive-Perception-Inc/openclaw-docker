# DigitalOcean (later)

Target: one Ubuntu 24.04 Droplet running this Compose file for one tenant.
Official OpenClaw docs also recommend Ubuntu 24.04 on DO.

This is a runbook, not automation. Terraform / a master control plane come later.

## Droplet size

- **Minimum:** 2 vCPU / 4 GB / 40 GB SSD (session SQLite and the vault grow; there is no QMD model download)
- **Build note:** `docker compose build` is tight on a 2 GB host. Prefer 4 GB.
- Region: closest to the tenant
- Image: **Ubuntu 24.04 LTS** (clean, not a Marketplace 1-click)
- Auth: SSH key

Do not use the official OpenClaw installer on the host if you are running
this Compose stack — pick one or the other.

## Host bootstrap

```bash
ssh root@DROPLET_IP
apt-get update && apt-get upgrade -y
apt-get install -y ca-certificates curl git ufw

# Docker Engine
curl -fsSL https://get.docker.com | sh
systemctl enable --now docker

# Swap if the droplet is 4 GB or less
fallocate -l 4G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab

ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
# Do NOT ufw allow 18790. Optionally allow 18789 only if skipping a reverse proxy.
ufw --force enable

adduser --disabled-password --gecos '' deploy
usermod -aG docker deploy
mkdir -p /home/deploy/.ssh
cp /root/.ssh/authorized_keys /home/deploy/.ssh/
chown -R deploy:deploy /home/deploy/.ssh
```

## App checkout

```bash
su - deploy
git clone <this-repo-url> ~/openclaw-docker
cd ~/openclaw-docker
./scripts/new-env.sh
# scp a filled .env, or edit on the box
nano .env
make up
make verify
```

## Reverse proxy (recommended)

Put Caddy or nginx in front of `127.0.0.1:18789`. Keep `18790` bound to
loopback (Compose already publishes `127.0.0.1:18790`).

Example Caddy:

```
assistant.example.com {
    reverse_proxy 127.0.0.1:18789
}
```

Then point the tenant at `https://assistant.example.com/` and paste the
gateway token.

## Updates

```bash
cd ~/openclaw-docker
git pull
docker compose build
docker compose up -d
```

Volumes under `./data` survive rebuilds.

## Multi-tenant on one droplet (future)

```
/var/lib/openclaw/tenants/<id>/.env
/var/lib/openclaw/tenants/<id>/data/
docker compose -p openclaw-<id> --env-file ... -f /opt/openclaw-docker/docker-compose.yml up -d
```

Give each tenant its own project name and data directory. Do not share
`data/openclaw` across tenants.
