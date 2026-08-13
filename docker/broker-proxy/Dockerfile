# Ubuntu 24.04 local-broker-proxy (proxy2.py).
# Holds the tenant agent secret and mints JWTs for the remote IntuitiveAIBroker.
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        python3 \
        python3-pip \
        python3-venv \
        tini \
    && rm -rf /var/lib/apt/lists/*

# Ubuntu 24.04 already ships uid 1000 as `ubuntu`.
RUN usermod -l broker ubuntu \
    && groupmod -n broker ubuntu \
    && usermod -d /home/broker -m broker \
    && mkdir -p /app \
    && chown broker:broker /app

WORKDIR /app

COPY requirements.txt /app/requirements.txt
RUN python3 -m pip install --break-system-packages --no-cache-dir -r /app/requirements.txt

COPY proxy2.py entrypoint.sh /app/
RUN chmod +x /app/entrypoint.sh /app/proxy2.py \
    && chown -R broker:broker /app

USER broker
EXPOSE 18790

ENTRYPOINT ["/usr/bin/tini", "--", "/app/entrypoint.sh"]
