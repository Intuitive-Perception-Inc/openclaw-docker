# Ubuntu 24.04 OpenClaw gateway image.
# Pins match the reference Mac install (evaluated 2026-12-14):
#   OpenClaw 2026.12.10, Node 24.24.0,
#   @openclaw/discord 2026.12.10, @openclaw/duckduckgo-plugin 2026.12.10.
#
# Engines remain `>=24.16.0 <25 || >=26.1.0`. Node 24.15.0 is refused
# because node:sqlite truncates TEXT at embedded NUL. 24.22.1 and 26.12.1
# are the security-patch floors for the October 2026 eMudhra certificate
# incident. This image pins 24.24.0, the Node the reference CLI runs on.
FROM ubuntu:24.04

ARG OPENCLAW_VERSION=2026.12.10
ARG DISCORD_PLUGIN_VERSION=2026.12.10
ARG DUCKDUCKGO_PLUGIN_VERSION=2026.12.10
ARG NODE_VERSION=24.24.0

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    NPM_CONFIG_UPDATE_NOTIFIER=false \
    NPM_CONFIG_IGNORE_SCRIPTS=false \
    OPENCLAW_VERSION=${OPENCLAW_VERSION} \
    DISCORD_PLUGIN_VERSION=${DISCORD_PLUGIN_VERSION} \
    DUCKDUCKGO_PLUGIN_VERSION=${DUCKDUCKGO_PLUGIN_VERSION}

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        jq \
        bash \
        tini \
        gosu \
        python3 \
        xz-utils \
        build-essential \
        python3-dev \
        tzdata \
    && rm -rf /var/lib/apt/lists/*

# Official Node tarball so the patch level is pinned. NodeSource setup_24.x
# only tracks the current 24 line and can install a build this package rejects.
RUN set -eux; \
    arch="$(dpkg --print-architecture)"; \
    case "$arch" in \
        amd64) node_arch=x64 ;; \
        arm64) node_arch=arm64 ;; \
        *) echo "unsupported architecture: $arch" >&2; exit 1 ;; \
    esac; \
    curl -fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${node_arch}.tar.xz" \
        | tar -xJ -C /usr/local --strip-components=1; \
    node --version; \
    npm --version; \
    node -e 'const [major, minor, patch] = process.versions.node.split(".").map(Number); const engines = (major === 24 && minor >= 16) || (major === 26 && minor >= 1) || major > 26; if (!engines) { console.error("Node does not satisfy OpenClaw engines"); process.exit(1); } const secure = (major === 24 && (minor > 22 || (minor === 22 && patch >= 1))) || (major === 26 && (minor > 12 || (minor === 12 && patch >= 1))) || major > 26; if (!secure) { console.error("Node is below the 24.22.1 / 26.12.1 security patch"); process.exit(1); }'

# npm 11+ blocks native install scripts unless the package is listed.
# sqlite-vec is an optional OpenClaw accelerator. Builtin memory uses
# node:sqlite and still runs when the native module is absent.
RUN npm config set --location=global ignore-scripts false \
    && npm install -g \
        --allow-scripts=openclaw,sqlite-vec \
        "openclaw@${OPENCLAW_VERSION}" \
    && mkdir -p /opt/openclaw/vendor \
    && npm pack "@openclaw/discord@${DISCORD_PLUGIN_VERSION}" --pack-destination /opt/openclaw/vendor \
    && npm pack "@openclaw/duckduckgo-plugin@${DUCKDUCKGO_PLUGIN_VERSION}" --pack-destination /opt/openclaw/vendor \
    && npm cache clean --force \
    && command -v openclaw \
    && openclaw --version \
    && find /opt/openclaw/vendor -name 'openclaw-discord-*.tgz' | grep -q . \
    && find /opt/openclaw/vendor -name 'openclaw-duckduckgo-plugin-*.tgz' | grep -q .

# Ubuntu 24.04 already ships uid 1000 as `ubuntu`. Rename so bind mounts
# stay uid 1000 and paths match /home/openclaw.
RUN usermod -l openclaw ubuntu \
    && groupmod -n openclaw ubuntu \
    && mkdir -p /home/ubuntu \
    && usermod -d /home/openclaw -m openclaw \
    && mkdir -p \
        /home/openclaw/.openclaw \
        /data/obsidian \
        /opt/openclaw \
    && chown -R openclaw:openclaw /home/openclaw /data/obsidian /opt/openclaw

ENV HOME=/home/openclaw \
    OPENCLAW_STATE_DIR=/home/openclaw/.openclaw

# Seed files (templates, WorkStack plugin). Copied into volumes at first start.
COPY --chown=openclaw:openclaw templates /opt/openclaw/templates
COPY --chown=openclaw:openclaw plugins /opt/openclaw/plugins
COPY --chown=openclaw:openclaw docker/openclaw/render-config.py /opt/openclaw/render-config.py
COPY docker/openclaw/entrypoint.sh /opt/openclaw/entrypoint.sh
RUN chmod +x /opt/openclaw/entrypoint.sh /opt/openclaw/render-config.py

WORKDIR /home/openclaw
EXPOSE 18789

ENTRYPOINT ["/usr/bin/tini", "--", "/opt/openclaw/entrypoint.sh"]
CMD ["gateway"]
