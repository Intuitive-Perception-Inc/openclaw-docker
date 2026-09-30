# Image generation

Optional. Requires `FAL_KEY` in the tenant `.env` so the `fal` plugin is enabled.

Config: `openclaw.json` → `agents.defaults.mediaModels.image`.

| Request | Model |
| --- | --- |
| Image of the assistant | tenant-specific portrait model (see IDENTITY.md) |
| Generic objects / scenes | default primary (`fal-ai/imagen4/fast`) |

Do not put API keys in this file.
