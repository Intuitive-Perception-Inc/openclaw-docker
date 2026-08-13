#!/usr/bin/env python3
"""
Local Broker Auth Proxy v2 (Docker)

Sits between OpenClaw and IntuitiveAIBroker. Fetches/refreshes agent JWTs
from IdentityAccess so OpenClaw can keep using a static local apiKey.

Vendored from IntuitiveAIBroker/tools/local-broker-proxy/proxy2.py with:
  - no hardcoded agent credentials
  - bind host/port from the environment (0.0.0.0 inside Docker)
  - /health and /debug/token registered before the catch-all proxy route
"""

from __future__ import annotations

import asyncio
import base64
import json
import os
from contextlib import asynccontextmanager
from datetime import datetime, timedelta, timezone
from typing import Optional

import httpx
import uvicorn
from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import StreamingResponse

IDENTITY_ACCESS_URL = os.environ["IDENTITY_ACCESS_URL"].rstrip("/")
TENANT_ID = os.environ["TENANT_ID"]
AGENT_ID = os.environ["AGENT_ID"]
AGENT_SECRET = os.environ["AGENT_SECRET"]
BROKER_URL = os.environ["BROKER_URL"].rstrip("/")
REFRESH_BUFFER_SECONDS = int(os.getenv("REFRESH_BUFFER_SECONDS", "600"))
HOST = os.getenv("BROKER_PROXY_HOST", "0.0.0.0")
PORT = int(os.getenv("BROKER_PROXY_PORT", "18790"))

_upstream_client = httpx.AsyncClient(timeout=None)


@asynccontextmanager
async def lifespan(app: FastAPI):
    try:
        yield
    finally:
        await _upstream_client.aclose()


app = FastAPI(title="Local Broker Auth Proxy v2", lifespan=lifespan)

_current_token: Optional[str] = None
_token_expiry: Optional[datetime] = None
_token_lock = asyncio.Lock()
_last_error: Optional[str] = None


def _decode_jwt_expiry(token: str) -> Optional[datetime]:
    try:
        parts = token.split(".")
        if len(parts) != 3:
            return None
        payload = parts[1]
        padding = 4 - (len(payload) % 4)
        if padding != 4:
            payload += "=" * padding
        claims = json.loads(base64.urlsafe_b64decode(payload))
        exp = claims.get("exp")
        if exp:
            return datetime.fromtimestamp(exp, tz=timezone.utc)
    except Exception:
        return None
    return None


async def _fetch_agent_token() -> tuple[str, datetime]:
    global _last_error
    url = f"{IDENTITY_ACCESS_URL}/platform/identity/agents/token"
    payload = {
        "tenantId": TENANT_ID,
        "agentId": AGENT_ID,
        "secret": AGENT_SECRET,
    }
    try:
        async with httpx.AsyncClient(timeout=20.0) as client:
            response = await client.post(url, json=payload)
            response.raise_for_status()
            data = response.json()
        token = data.get("accessToken")
        if not token:
            raise ValueError("Response did not contain 'accessToken'")
        expires_at = _decode_jwt_expiry(token)
        if not expires_at:
            expires_at = datetime.now(timezone.utc) + timedelta(minutes=50)
        _last_error = None
        return token, expires_at
    except Exception as exc:
        _last_error = str(exc)
        print(f"[{datetime.now()}] Failed to fetch agent token: {exc}")
        raise


async def get_valid_token() -> str:
    global _current_token, _token_expiry
    async with _token_lock:
        now = datetime.now(timezone.utc)
        needs_refresh = (
            _current_token is None
            or _token_expiry is None
            or (_token_expiry - now).total_seconds() < REFRESH_BUFFER_SECONDS
        )
        if needs_refresh:
            print(f"[{datetime.now()}] Refreshing agent token...")
            _current_token, _token_expiry = await _fetch_agent_token()
            print(f"[{datetime.now()}] New token expires at {_token_expiry}")
        return _current_token


@app.get("/health")
async def health():
    return {
        "status": "ok",
        "has_valid_token": _current_token is not None,
        "token_expires_at": _token_expiry.isoformat() if _token_expiry else None,
        "tenant": TENANT_ID,
        "broker_url": BROKER_URL,
    }


@app.get("/debug/token")
async def debug_token():
    try:
        token = await get_valid_token()
        claims = {}
        try:
            parts = token.split(".")
            if len(parts) >= 2:
                payload = parts[1]
                padding = 4 - (len(payload) % 4)
                if padding != 4:
                    payload += "=" * padding
                claims = json.loads(base64.urlsafe_b64decode(payload))
        except Exception:
            claims = {"error": "Failed to decode token payload"}
        return {
            "status": "success",
            "expires_at": _token_expiry.isoformat() if _token_expiry else None,
            "claims": claims,
            "token_preview": token[:50] + "...",
        }
    except Exception as exc:
        return {
            "status": "error",
            "error": str(exc),
            "last_error": _last_error,
        }


@app.api_route("/{path:path}", methods=["GET", "POST", "PUT", "DELETE", "PATCH", "OPTIONS"])
async def proxy(request: Request, path: str):
    try:
        token = await get_valid_token()
    except Exception as exc:
        raise HTTPException(
            status_code=503,
            detail=f"Unable to obtain valid agent token: {exc}",
        )

    target_url = f"{BROKER_URL}/{path}"
    if request.url.query:
        target_url += f"?{request.url.query}"

    headers = {
        k: v
        for k, v in request.headers.items()
        if k.lower()
        not in {"host", "connection", "content-length", "transfer-encoding", "authorization"}
    }
    headers["authorization"] = f"Bearer {token}"
    print(
        f"[{datetime.now()}] Forwarding {request.method} /{path} -> {target_url} "
        f"(token length {len(token)})"
    )

    req = _upstream_client.build_request(
        method=request.method,
        url=target_url,
        headers=headers,
        content=await request.body(),
    )
    resp = await _upstream_client.send(req, stream=True)

    async def stream_with_error_handling():
        try:
            async for chunk in resp.aiter_raw():
                yield chunk
        except Exception as exc:
            print(f"[{datetime.now()}] Error while streaming response from broker: {exc}")
        finally:
            await resp.aclose()

    return StreamingResponse(
        stream_with_error_handling(),
        status_code=resp.status_code,
        headers=dict(resp.headers),
        media_type=resp.headers.get("content-type"),
    )


if __name__ == "__main__":
    print("=== Local Broker Auth Proxy v2 (Docker) ===")
    print(f"IdentityAccess: {IDENTITY_ACCESS_URL}")
    print(f"Tenant:         {TENANT_ID}")
    print(f"Agent ID:       {AGENT_ID}")
    print(f"Forwarding to:  {BROKER_URL}")
    print(f"Listen:         {HOST}:{PORT}")
    print()
    uvicorn.run(app, host=HOST, port=PORT, log_level="info")
