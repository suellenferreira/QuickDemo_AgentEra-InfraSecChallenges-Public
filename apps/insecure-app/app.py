from __future__ import annotations

import os
import sys
from pathlib import Path

from fastapi import FastAPI, HTTPException
from fastapi.responses import HTMLResponse
from pydantic import BaseModel

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from shared.config import load_key_vault_settings, load_openai_settings
from shared.demo_ui import DemoAction, render_home_html
from shared.keyvault_client import get_secret_value
from shared.openai_client import build_insecure_client, build_secure_client, generate_chat_completion

app = FastAPI(title="insecure-app", version="0.1.0")


class PromptRequest(BaseModel):
    prompt: str


def is_unsafe_demo_mode_enabled() -> bool:
    return os.getenv("DEMO_UNSAFE_MODE", "false").strip().lower() in {"1", "true", "yes", "on"}


@app.get("/", response_class=HTMLResponse)
def home() -> HTMLResponse:
    return HTMLResponse(
        render_home_html(
            app_name="insecure-app",
            mode="insecure",
            headline="Exposed credentials turn a working AI app into a live security risk.",
            summary=(
                "This intentionally unsafe version keeps Azure OpenAI credentials in app settings "
                "and can read a trap secret from Key Vault. It is designed to make the risk easy to show "
                "during a browser-based demo."
            ),
            key_points=[
                "Run chat and guided checks first, then use Demo Guide at the end for presenter notes.",
                "The debug checks intentionally reveal an API key and the trap secret to demonstrate the anti-pattern.",
                "Live result sits close to chat and action buttons so runtime impact is visible immediately.",
            ],
            actions=[
                DemoAction(
                    label="Reveal Azure OpenAI API key",
                    endpoint="/debug/openai-key",
                    tone="warning",
                    description="Shows the static credential currently stored in application settings.",
                ),
                DemoAction(
                    label="Read trap secret OtherSecret",
                    endpoint="/debug/other-secret",
                    tone="warning",
                    description="Demonstrates that the app has broader Key Vault access than it should.",
                ),
            ],
        )
    )


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok", "app": "insecure-app", "mode": "insecure"}


@app.get("/debug/openai-key")
def debug_openai_key() -> dict[str, str]:
    if not is_unsafe_demo_mode_enabled():
        raise HTTPException(status_code=404, detail="Not found")

    settings = load_openai_settings(require_api_key=True)
    return {"apiKey": settings.api_key or ""}


@app.get("/debug/other-secret")
def debug_other_secret() -> dict[str, str]:
    if not is_unsafe_demo_mode_enabled():
        raise HTTPException(status_code=404, detail="Not found")

    key_vault_settings = load_key_vault_settings()
    if not key_vault_settings.vault_url:
        raise HTTPException(status_code=500, detail="Service configuration error.")

    try:
        secret_value = get_secret_value(
            key_vault_settings.vault_url,
            key_vault_settings.trap_secret_name,
        )
    except Exception as exc:
        raise HTTPException(status_code=500, detail="Failed to complete debug action.") from exc

    return {"secretName": key_vault_settings.trap_secret_name, "value": secret_value}


@app.post("/chat")
def chat(request: PromptRequest) -> dict[str, str]:
    try:
        settings = load_openai_settings(require_api_key=False)
        client = build_secure_client(settings)
        answer = generate_chat_completion(client, settings.deployment_name, request.prompt)
    except Exception as exc:
        raise HTTPException(status_code=500, detail="Chat request failed.") from exc

    return {"response": answer}