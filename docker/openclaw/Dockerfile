# Ubuntu 24.04 OpenClaw gateway image.
# Pins match the reference Mac install (2026-08):
#   OpenClaw 2026.7.1-2, qmd 2.5.1, mcporter 0.11.3, Node 24.
FROM ubuntu:24.04

ARG OPENCLAW_VERSION=2026.7.1-2
ARG QMD_VERSION=2.5.1
ARG MCPORTER_VERSION=0.11.3
ARG DISCORD_PLUGIN_VERSION=2026.7.1

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    NPM_CONFIG_UPDATE_NOTIFIER=false \
    NPM_CONFIG_IGNORE_SCRIPTS=false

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
        python3-pip \
        build-essential \
        python3-dev \
        libgomp1 \
        tzdata \
    && rm -rf /var/lib/apt/lists/*

# Node.js 24.x (OpenClaw engines: >=24.15.0 <25)
RUN curl -fsSL https://deb.nodesource.com/setup_24.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/* \
    && node --version \
    && npm --version

# npm 11+ blocks native install scripts. --allow-scripts takes a package
# list (a bare flag would swallow the next argument as its value).
RUN npm config set --location=global ignore-scripts false \
    && npm install -g \
        --allow-scripts=openclaw,better-sqlite3,node-llama-cpp,tree-sitter-go,tree-sitter-python,tree-sitter-rust,tree-sitter-typescript,tree-sitter-javascript,tree-sitter-bash,@google/genai,protobufjs,@tobilu/qmd \
        "openclaw@${OPENCLAW_VERSION}" \
        "@tobilu/qmd@${QMD_VERSION}" \
        "mcporter@${MCPORTER_VERSION}" \
        "@openclaw/discord@${DISCORD_PLUGIN_VERSION}" \
    && npm cache clean --force \
    && command -v openclaw \
    && command -v qmd \
    && command -v mcporter \
    && openclaw --version \
    && qmd --version

# Ubuntu 24.04 already ships uid 1000 as `ubuntu`. Rename so bind mounts
# stay uid 1000 and paths match /home/openclaw.
RUN usermod -l openclaw ubuntu \
    && groupmod -n openclaw ubuntu \
    && mkdir -p /home/ubuntu \
    && usermod -d /home/openclaw -m openclaw \
    && mkdir -p \
        /home/openclaw/.openclaw \
        /home/openclaw/.mcporter \
        /data/obsidian \
        /opt/openclaw \
    && chown -R openclaw:openclaw /home/openclaw /data/obsidian /opt/openclaw

ENV HOME=/home/openclaw \
    OPENCLAW_HOME=/home/openclaw/.openclaw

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
