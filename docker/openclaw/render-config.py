#!/usr/bin/env python3
"""Seed templates and inject tenant/runtime values into OpenClaw state.

Existing tenant files are never overwritten unless FORCE_SEED=1.
openclaw.json and WorkStack config are created if missing, then patched
every start so the broker URL, vault path, gateway token, and memory
search settings stay correct after a volume is reused.

OpenClaw 2026.9 removed the QMD memory backend. Builtin memory indexes
Markdown into a per-agent SQLite database. OpenClaw 2026.12 also removed
agents.defaults.heartbeat and compaction.mode / compaction.model. This
renderer writes the 2026.12 shape and strips those retired keys from
older volumes. Heartbeat cadence is an automation job, created by the
entrypoint after the gateway is listening.
"""

from __future__ import annotations

import json
import os
import shutil
import stat
from datetime import date
from pathlib import Path

SEED_ROOT = Path(os.environ.get("OPENCLAW_SEED_ROOT", "/opt/openclaw"))
TEMPLATE_ROOT = SEED_ROOT / "templates"
PLUGIN_ROOT = SEED_ROOT / "plugins"

HOME = Path(os.environ.get("HOME", "/home/openclaw"))
# OPENCLAW_STATE_DIR is the state directory. OPENCLAW_HOME is accepted only
# as a legacy alias from this repo's earlier templates, where it meant the
# state directory rather than the account home.
OPENCLAW_HOME = Path(
    os.environ.get("OPENCLAW_STATE_DIR")
    or os.environ.get("OPENCLAW_HOME")
    or (HOME / ".openclaw")
)
WORKSPACE_DIR = Path(os.environ.get("WORKSPACE_DIR", OPENCLAW_HOME / "workspace"))
OBSIDIAN_VAULT = Path(os.environ.get("OBSIDIAN_VAULT", "/data/obsidian"))
FORCE_SEED = os.environ.get("FORCE_SEED", "0") == "1"
OPENCLAW_VERSION = os.environ.get("OPENCLAW_VERSION", "2026.12.10")


def env(name: str, default: str = "") -> str:
    return os.environ.get(name, default)


def truthy(name: str, default: str = "false") -> bool:
    return env(name, default).strip().lower() in {"1", "true", "yes", "on"}


def substitutions() -> dict[str, str]:
    tenant = env("TENANT_ID", "dev")
    agent_id = env("AGENT_ID", "")
    agent_secret = env("AGENT_SECRET", "")
    return {
        "TENANT_ID": tenant,
        "ASSISTANT_NAME": env("ASSISTANT_NAME", "Darling"),
        "ASSISTANT_EMOJI": env("ASSISTANT_EMOJI", "💙"),
        "USER_NAME": env("USER_NAME", "Sean"),
        "USER_TIMEZONE": env("USER_TIMEZONE", "America/Chicago"),
        "COMPANY_NAME": env("COMPANY_NAME", "Intuitive Perception Inc."),
        "WEATHER_LOCATION": env("WEATHER_LOCATION", "72460"),
        "OBSERVED_DATE": date.today().isoformat(),
        "OPENCLAW_HOME": str(OPENCLAW_HOME),
        "WORKSPACE_DIR": str(WORKSPACE_DIR),
        "OBSIDIAN_VAULT": str(OBSIDIAN_VAULT),
        "PRIMARY_MODEL": env("PRIMARY_MODEL", "local-broker/DO-gpt6-luna"),
        "FALLBACK_MODEL": env("FALLBACK_MODEL", "local-broker/AzureGPT5.4-mini"),
        "WORKSTACK_ENABLED": env("WORKSTACK_ENABLED", "true"),
        "WORKSTACK_API_URL": env("WORKSTACK_API_URL", ""),
        "WORKSTACK_AGENT_ID": env("WORKSTACK_AGENT_ID", "") or agent_id,
        "WORKSTACK_AGENT_SECRET": env("WORKSTACK_AGENT_SECRET", "") or agent_secret,
        "IDENTITY_ACCESS_URL": env("IDENTITY_ACCESS_URL", ""),
    }


def render_text(text: str, mapping: dict[str, str]) -> str:
    for key, value in mapping.items():
        text = text.replace("{{" + key + "}}", value)
    return text


def write_if_missing(dest: Path, content: str, mode: int | None = None) -> bool:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and not FORCE_SEED:
        return False
    dest.write_text(content, encoding="utf-8")
    if mode is not None:
        dest.chmod(mode)
    return True


def copy_tree_if_missing(src: Path, dest: Path) -> None:
    if not src.exists():
        return
    dest.mkdir(parents=True, exist_ok=True)
    for item in src.iterdir():
        target = dest / item.name
        if item.is_dir():
            copy_tree_if_missing(item, target)
            continue
        if target.exists() and not FORCE_SEED:
            continue
        shutil.copy2(item, target)


def seed_workspace(mapping: dict[str, str]) -> None:
    src = TEMPLATE_ROOT / "workspace"
    if not src.exists():
        return
    for path in src.rglob("*"):
        if path.is_dir():
            continue
        rel = path.relative_to(src)
        dest_name = path.name[: -len(".tpl")] if path.name.endswith(".tpl") else path.name
        dest = WORKSPACE_DIR / rel.parent / dest_name
        text = render_text(path.read_text(encoding="utf-8"), mapping)
        mode = None
        if dest.suffix == ".sh" or dest_name.endswith(".sh"):
            mode = stat.S_IRWXU | stat.S_IRGRP | stat.S_IXGRP | stat.S_IROTH | stat.S_IXOTH
        wrote = write_if_missing(dest, text, mode=mode)
        if wrote:
            print(f"seeded workspace {dest}")


def seed_vault(mapping: dict[str, str]) -> None:
    src = TEMPLATE_ROOT / "vault"
    if not src.exists():
        return
    for path in src.rglob("*"):
        if path.is_dir():
            continue
        rel = path.relative_to(src)
        dest_name = path.name[: -len(".tpl")] if path.name.endswith(".tpl") else path.name
        dest = OBSIDIAN_VAULT / rel.parent / dest_name
        text = render_text(path.read_text(encoding="utf-8"), mapping)
        if write_if_missing(dest, text):
            print(f"seeded vault {dest}")


def seed_workstack(mapping: dict[str, str]) -> None:
    dest = OPENCLAW_HOME / "plugin-skills" / "workstack"
    src = PLUGIN_ROOT / "workstack"
    if src.exists():
        copy_tree_if_missing(src, dest)
        plugin = dest / "workstack-plugin.sh"
        if plugin.exists():
            plugin.chmod(plugin.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)

    if not truthy("WORKSTACK_ENABLED", "true"):
        return

    config_path = dest / ".workstack-config.json"
    agent_id = mapping["WORKSTACK_AGENT_ID"]
    agent_secret = mapping["WORKSTACK_AGENT_SECRET"]
    api_url = mapping["WORKSTACK_API_URL"]
    identity_url = mapping["IDENTITY_ACCESS_URL"]
    tenant = mapping["TENANT_ID"]

    config = {
        "services": {
            "workStack": {"baseUrl": api_url, "timeout": 10, "retries": 3},
            "identityAccess": {"baseUrl": identity_url, "timeout": 10, "retries": 3},
        },
        "tenant": {
            "id": tenant,
            "headerName": "X-Tenant-Id",
            "cacheByTenant": True,
        },
        "auth": {
            "mode": "agentJwt",
            "tokenSkewSeconds": 30,
            "agent": {
                "tenantId": tenant,
                "agentId": agent_id,
                "secret": agent_secret,
            },
        },
        "defaults": {
            "itemKind": "Task",
            "visibilityScope": "Business",
            "status": "Active",
            "priority": "medium",
        },
        "cache": {
            "location": str(dest / ".workstack-cache"),
            "ttl": 3600,
            "syncOnWrite": True,
            "syncOnHeartbeat": True,
            "syncWorkItems": False,
            "syncLockStaleSeconds": 120,
        },
        "legacy": {"goalTaskManager": {"enabled": False}},
    }

    if config_path.exists() and not FORCE_SEED:
        try:
            existing = json.loads(config_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            existing = {}
        existing.setdefault("services", {})
        existing["services"].setdefault("workStack", {})["baseUrl"] = api_url
        existing["services"].setdefault("identityAccess", {})["baseUrl"] = identity_url
        existing.setdefault("tenant", {})["id"] = tenant
        existing.setdefault("auth", {}).setdefault("agent", {})
        existing["auth"]["agent"]["tenantId"] = tenant
        if agent_id:
            existing["auth"]["agent"]["agentId"] = agent_id
        if agent_secret:
            existing["auth"]["agent"]["secret"] = agent_secret
        existing.setdefault("cache", {})["location"] = str(dest / ".workstack-cache")
        config_path.write_text(json.dumps(existing, indent=2) + "\n", encoding="utf-8")
        print(f"patched {config_path}")
        return

    config_path.parent.mkdir(parents=True, exist_ok=True)
    config_path.write_text(json.dumps(config, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {config_path}")


def disabled_skills() -> dict:
    names = [
        "1password",
        "apple-notes",
        "apple-reminders",
        "bear-notes",
        "blogwatcher",
        "blucli",
        "camsnap",
        "clawhub",
        "coding-agent",
        "eightctl",
        "gemini",
        "gh-issues",
        "gifgrep",
        "github",
        "gog",
        "goplaces",
        "himalaya",
        "imsg",
        "mcporter",
        "model-usage",
        "nano-pdf",
        "notion",
        "obsidian",
        "openai-whisper",
        "openai-whisper-api",
        "openhue",
        "oracle",
        "ordercli",
        "peekaboo",
        "sag",
        "session-logs",
        "sherpa-onnx-tts",
        "slack",
        "songsee",
        "sonoscli",
        "spotify-player",
        "summarize",
        "things-mac",
        "tmux",
        "trello",
        "video-frames",
        "voice-call",
        "wacli",
        "xurl",
        "browser-automation",
        "diagram-maker",
        "healthcheck",
        "meme-maker",
        "node-connect",
        "node-inspect-debugger",
        "python-debugpy",
        "skill-creator",
        "spike",
        "taskflow",
        "taskflow-inbox-triage",
        "yahoo-finance",
        "obsidian-openclaw-memory",
        "goaltaskmanager",
    ]
    return {name: {"enabled": False} for name in names}


def broker_model_defs() -> list[dict]:
    return [
        {
            "id": "AzureGPT5.4-mini",
            "name": "Azure GPT 5.4 Mini (Local Broker)",
            "reasoning": False,
            "input": ["text"],
            "cost": {"input": 0, "output": 0, "cacheRead": 0, "cacheWrite": 0},
            "contextWindow": 128000,
            "contextTokens": 100000,
            "maxTokens": 4096,
        },
        {
            "id": "DO-gpt5.4-mini",
            "name": "GPT 5.4 Mini (Digital Ocean)",
            "reasoning": True,
            "input": ["text"],
            "cost": {"input": 0.75, "output": 4.5, "cacheRead": 0, "cacheWrite": 0},
            "contextWindow": 256000,
            "contextTokens": 200000,
            "maxTokens": 8192,
        },
        {
            "id": "DO-gpt6-luna",
            "name": "GPT 6 luna (Digital Ocean)",
            "reasoning": True,
            "input": ["text"],
            "cost": {"input": 0.1, "output": 0.5, "cacheRead": 0, "cacheWrite": 0},
            "contextWindow": 1000000,
            "contextTokens": 200000,
            "maxTokens": 8192,
        },
        {
            "id": "DO-Gemma4",
            "name": "Gemma 4 (Local Broker)",
            "reasoning": True,
            "input": ["text"],
            "cost": {"input": 0.18, "output": 0.5, "cacheRead": 0, "cacheWrite": 0},
            "contextWindow": 256000,
            "contextTokens": 256000,
            "maxTokens": 8192,
        },
        {
            "id": "DO-gpt-oss-120b",
            "name": "GPT OSS 120B (Digital Ocean)",
            "reasoning": True,
            "input": ["text"],
            "cost": {"input": 0.75, "output": 4.5, "cacheRead": 0, "cacheWrite": 0},
            "contextWindow": 256000,
            "contextTokens": 200000,
            "maxTokens": 8192,
        },
        {
            "id": "DO-DeepSeek-V4-Flash",
            "name": "DeepSeek V4 Flash (Digital Ocean)",
            "reasoning": True,
            "input": ["text"],
            "cost": {"input": 0.08, "output": 0.25, "cacheRead": 0, "cacheWrite": 0},
            "contextWindow": 1000000,
            "contextTokens": 1000000,
            "maxTokens": 8192,
        },
    ]


def selected_models(primary: str, fallback: str, compaction: str) -> list[str]:
    refs = [f"local-broker/{model['id']}" for model in broker_model_defs()]
    if truthy("GITHUB_COPILOT_ENABLED", "false"):
        refs = [
            "github-copilot/claude-opus-4.7",
            "github-copilot/claude-haiku-4.5",
            *refs,
        ]
    for extra in (primary, fallback, compaction):
        if extra and extra not in refs:
            refs.append(extra)
    return refs


def extra_path_value(entry: object) -> str:
    if isinstance(entry, str):
        return entry
    if isinstance(entry, dict):
        path = entry.get("path")
        return path if isinstance(path, str) else ""
    return ""


def memory_config(existing: dict | None = None) -> dict:
    """Builtin memory. Provider `none` is keyword search, matching the reference install."""
    vault = str(OBSIDIAN_VAULT)
    memory: dict = {"citations": "auto", "search": {"provider": "none", "extraPaths": [vault]}}
    if isinstance(existing, dict):
        previous = existing.get("memory")
        if isinstance(previous, dict):
            citations = previous.get("citations")
            if isinstance(citations, str) and citations:
                memory["citations"] = citations
            search = previous.get("search")
            if isinstance(search, dict):
                kept = {
                    key: value
                    for key, value in search.items()
                    if key not in {"qmd"}
                }
                memory["search"].update(kept)
                paths = memory["search"].get("extraPaths")
                if not isinstance(paths, list):
                    paths = []
                memory["search"]["extraPaths"] = paths

        legacy_search = existing.get("agents", {}).get("defaults", {}).get("memorySearch")
        if isinstance(legacy_search, dict):
            legacy_paths = legacy_search.get("extraPaths")
            if isinstance(legacy_paths, list):
                memory["search"].setdefault("extraPaths", [])
                memory["search"]["extraPaths"].extend(legacy_paths)

    search = memory["search"]
    requested = env("MEMORY_SEARCH_PROVIDER", "")
    provider = search.get("provider")
    if requested:
        search["provider"] = requested
    elif provider in (None, "", "qmd", "auto"):
        search["provider"] = "none"

    paths = [entry for entry in search.get("extraPaths", []) if extra_path_value(entry)]
    if not any(extra_path_value(entry) == vault for entry in paths):
        paths.append(vault)
    search["extraPaths"] = paths
    return memory


def media_models(existing_agents: dict | None = None) -> dict:
    image = {
        "primary": env("IMAGE_GEN_PRIMARY", "fal-ai/imagen4/fast"),
        "fallbacks": [
            "fal/fal-ai/nano-banana-2",
            "fal/fal-ai/recraft/v4.1/utility/text-to-image",
            "fal/fal-ai/flux/dev",
        ],
    }
    if isinstance(existing_agents, dict):
        current = existing_agents.get("mediaModels")
        if isinstance(current, dict) and current.get("image"):
            return current
        legacy = existing_agents.get("imageGenerationModel")
        if isinstance(legacy, dict) and legacy.get("primary"):
            return {"image": legacy}
    return {"image": image}


def strip_retired_agent_fields(block: dict) -> None:
    """Remove keys the 2026.12 schema rejects."""
    if not isinstance(block, dict):
        return
    block.pop("heartbeat", None)
    block.pop("memorySearch", None)
    block.pop("imageGenerationModel", None)
    compaction = block.get("compaction")
    if isinstance(compaction, dict):
        for key in ("mode", "model", "truncateAfterCompaction", "reserveTokensFloor"):
            compaction.pop(key, None)
        flush = compaction.get("memoryFlush")
        if isinstance(flush, dict):
            flush.pop("model", None)
    pruning = block.get("contextPruning")
    if isinstance(pruning, dict):
        pruning.pop("keepLastAssistants", None)
        pruning.pop("minPrunableToolChars", None)


def apply_runtime_patches(existing: dict) -> dict:
    """Drop retired keys and re-apply fields that must follow the container."""
    primary = env("PRIMARY_MODEL", "local-broker/DO-gpt6-luna")
    fallback = env("FALLBACK_MODEL", "local-broker/AzureGPT5.4-mini")
    compaction_model = env("COMPACTION_MODEL", "")

    memory = memory_config(existing)
    agents_root = existing.setdefault("agents", {})
    agents = agents_root.setdefault("defaults", {})
    legacy_image = agents.get("imageGenerationModel")
    agents["workspace"] = str(WORKSPACE_DIR)
    image_source = dict(agents)
    if legacy_image is not None:
        image_source["imageGenerationModel"] = legacy_image
    agents["mediaModels"] = media_models(image_source)
    strip_retired_agent_fields(agents)
    entries = agents_root.get("entries")
    if isinstance(entries, dict):
        for entry in entries.values():
            strip_retired_agent_fields(entry)

    agents.setdefault("model", {})
    if primary:
        agents["model"]["primary"] = primary
    if fallback:
        agents["model"]["fallbacks"] = [fallback]

    refs = selected_models(primary, fallback, compaction_model)
    models_map = agents.setdefault("models", {})
    if isinstance(models_map, dict):
        for ref in refs:
            models_map.setdefault(ref, {})
    allow = agents.setdefault("modelPolicy", {}).setdefault("allow", [])
    if isinstance(allow, list):
        for ref in refs:
            if ref not in allow:
                allow.append(ref)

    providers = (
        existing.setdefault("models", {})
        .setdefault("providers", {})
        .setdefault("local-broker", {})
    )
    providers["baseUrl"] = env("LOCAL_BROKER_URL", "http://broker-proxy:18790")
    providers["apiKey"] = env("LOCAL_BROKER_API_KEY", "local-dev-broker-key")
    providers.setdefault("api", "openai-completions")
    providers["authHeader"] = True
    catalog = providers.setdefault("models", [])
    if isinstance(catalog, list):
        have = {item.get("id") for item in catalog if isinstance(item, dict)}
        for model in broker_model_defs():
            if model["id"] not in have:
                catalog.append(model)

    gateway = existing.setdefault("gateway", {})
    if env("OPENCLAW_GATEWAY_TOKEN"):
        gateway.setdefault("auth", {})["token"] = env("OPENCLAW_GATEWAY_TOKEN")
        gateway.setdefault("auth", {})["mode"] = "token"
    gateway["bind"] = env("OPENCLAW_GATEWAY_BIND", "lan")
    gateway["port"] = int(env("OPENCLAW_GATEWAY_PORT", "18789"))
    gateway.setdefault("mode", "local")
    tailscale = gateway.get("tailscale")
    if isinstance(tailscale, dict):
        tailscale.pop("resetOnExit", None)

    existing["memory"] = memory

    # plugins install --no-enable must not leave the providers we configured off.
    entries = existing.setdefault("plugins", {}).setdefault("entries", {})
    if isinstance(entries, dict):
        entries.setdefault("github-copilot", {})["enabled"] = truthy(
            "GITHUB_COPILOT_ENABLED", "false"
        )
        entries.setdefault("duckduckgo", {})["enabled"] = truthy(
            "DUCKDUCKGO_ENABLED", "true"
        )
        entries.setdefault("discord", {})["enabled"] = truthy("DISCORD_ENABLED", "true")
        entries.setdefault("fal", {})["enabled"] = bool(env("FAL_KEY"))
        entries.setdefault("msteams", {})["enabled"] = False
        entries.setdefault("canvas", {})["enabled"] = False

    meta = existing.setdefault("meta", {})
    meta["lastTouchedVersion"] = OPENCLAW_VERSION
    migrations = meta.setdefault("migrations", {})
    if isinstance(migrations, dict):
        migrations["modelPolicyAllowlist"] = True
        migrations["utilityModelSeparation"] = True
        migrations["skillWorkshopPlugin"] = True
        migrations["skillLibraryToolSplit"] = True

    # ui.assistant is not in the schema. A leftover key rejects the file.
    ui = existing.get("ui")
    if isinstance(ui, dict):
        ui.pop("assistant", None)
        if not ui:
            existing.pop("ui", None)

    return existing


def build_openclaw_config() -> dict:
    workspace = str(WORKSPACE_DIR)
    broker_url = env("LOCAL_BROKER_URL", "http://broker-proxy:18790")
    primary = env("PRIMARY_MODEL", "local-broker/DO-gpt6-luna")
    fallback = env("FALLBACK_MODEL", "local-broker/AzureGPT5.4-mini")
    compaction = env("COMPACTION_MODEL", "")
    discord_enabled = truthy("DISCORD_ENABLED", "true")
    workstack_enabled = truthy("WORKSTACK_ENABLED", "true")
    copilot_enabled = truthy("GITHUB_COPILOT_ENABLED", "false")
    guild_id = env("DISCORD_GUILD_ID", "")
    allow_from = [x for x in env("DISCORD_ALLOW_FROM", "").split(",") if x]
    owner = env("DISCORD_OWNER", "")
    if owner and not owner.startswith("discord:") and allow_from:
        owner = f"discord:{allow_from[0]}"

    skills = disabled_skills()
    skills["workstack"] = {"enabled": workstack_enabled}
    extra_dirs = []
    if workstack_enabled:
        extra_dirs.append(str(OPENCLAW_HOME / "plugin-skills/workstack"))

    channels = {}
    if discord_enabled:
        guilds = {}
        if guild_id and not guild_id.startswith("change-me"):
            guilds[guild_id] = {"requireMention": True}
        channels["discord"] = {
            "enabled": True,
            "token": {
                "source": "env",
                "provider": "default",
                "id": "DISCORD_BOT_TOKEN",
            },
            "dmPolicy": "allowlist",
            "allowFrom": [x for x in allow_from if not x.startswith("change-me")],
            "guilds": guilds,
            "streaming": {
                "mode": "progress",
                "progress": {
                    "labels": ["Thinking...", "Processing...", "Kind of pondering..."]
                },
            },
        }

    commands = {}
    if owner and "change-me" not in owner:
        commands["ownerAllowFrom"] = [owner]

    refs = selected_models(primary, fallback, compaction)
    generated = {
        "meta": {
            "lastTouchedVersion": OPENCLAW_VERSION,
            "migrations": {
                "modelPolicyAllowlist": True,
                "utilityModelSeparation": True,
                "skillWorkshopPlugin": True,
                "skillLibraryToolSplit": True,
            },
        },
        "agents": {
            "defaults": {
                "workspace": workspace,
                "models": {ref: {} for ref in refs},
                "model": {
                    "primary": primary,
                    "fallbacks": [fallback],
                },
                "modelPolicy": {"allow": refs},
                "mediaModels": media_models(None),
                "contextInjection": "continuation-skip",
                "bootstrapTotalMaxChars": 30000,
                "compaction": {
                    "maxActiveTranscriptBytes": "3mb",
                    "keepRecentTokens": 40000,
                    "notifyUser": True,
                    "memoryFlush": {"enabled": True, "softThresholdTokens": 6000},
                },
                "contextPruning": {
                    "mode": "cache-ttl",
                    "ttl": "5m",
                },
            }
        },
        "models": {
            "mode": "merge",
            "providers": {
                "local-broker": {
                    "baseUrl": broker_url,
                    "api": "openai-completions",
                    "apiKey": env("LOCAL_BROKER_API_KEY", "local-dev-broker-key"),
                    "authHeader": True,
                    "models": broker_model_defs(),
                }
            },
        },
        "gateway": {
            "mode": "local",
            "auth": {
                "mode": "token",
                "token": env("OPENCLAW_GATEWAY_TOKEN", ""),
            },
            "port": int(env("OPENCLAW_GATEWAY_PORT", "18789")),
            "bind": env("OPENCLAW_GATEWAY_BIND", "lan"),
            "tailscale": {"mode": "off"},
            "nodes": {
                "commands": {
                    "deny": [
                        "camera.snap",
                        "camera.clip",
                        "screen.record",
                        "contacts.add",
                        "calendar.add",
                        "reminders.add",
                        "sms.send",
                        "sms.search",
                    ]
                }
            },
        },
        "session": {"dmScope": "per-channel-peer"},
        "tools": {
            "profile": "coding",
            "web": {"search": {"provider": "duckduckgo", "enabled": True}},
        },
        "plugins": {
            "entries": {
                "github-copilot": {"enabled": copilot_enabled},
                "duckduckgo": {"enabled": True},
                "discord": {"enabled": discord_enabled},
                "fal": {"enabled": bool(env("FAL_KEY"))},
                "msteams": {"enabled": False},
                "canvas": {"enabled": False},
            }
        },
        "memory": memory_config(None),
        "skills": {
            "install": {"nodeManager": "npm"},
            "entries": skills,
            "load": {"extraDirs": extra_dirs},
        },
        "channels": channels,
        "messages": {"groupChat": {"visibleReplies": "message_tool"}},
        "commands": commands,
    }
    return generated


def write_openclaw_config() -> None:
    dest = OPENCLAW_HOME / "openclaw.json"
    generated = build_openclaw_config()
    dest.parent.mkdir(parents=True, exist_ok=True)

    if dest.exists() and not FORCE_SEED:
        try:
            existing = json.loads(dest.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            print(f"WARNING: {dest} is not valid JSON; rewriting from template")
            dest.write_text(json.dumps(generated, indent=2) + "\n", encoding="utf-8")
            return
        if not isinstance(existing, dict):
            print(f"WARNING: {dest} is not a JSON object; rewriting from template")
            dest.write_text(json.dumps(generated, indent=2) + "\n", encoding="utf-8")
            return
        patched = apply_runtime_patches(existing)
        dest.write_text(json.dumps(patched, indent=2) + "\n", encoding="utf-8")
        print(f"patched {dest}")
        return

    dest.write_text(json.dumps(generated, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {dest}")


def main() -> None:
    mapping = substitutions()
    for path in (
        OPENCLAW_HOME,
        WORKSPACE_DIR / "memory" / "templates",
        WORKSPACE_DIR / "scripts",
        WORKSPACE_DIR / "skills",
        OPENCLAW_HOME / "plugin-skills",
        OPENCLAW_HOME / "extensions",
        OPENCLAW_HOME / "agents" / "main" / "agent",
        OPENCLAW_HOME / "tmp",
        OBSIDIAN_VAULT,
    ):
        path.mkdir(parents=True, exist_ok=True)

    seed_workspace(mapping)
    seed_vault(mapping)
    seed_workstack(mapping)
    write_openclaw_config()
    print("render-config complete")


if __name__ == "__main__":
    main()
